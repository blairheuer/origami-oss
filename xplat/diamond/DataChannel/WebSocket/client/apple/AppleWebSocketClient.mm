/*
 * Copyright (c) Meta Platforms, Inc. and affiliates.
 *
 * Licensed under the Apache License, Version 2.0 (the "License");
 * you may not use this file except in compliance with the License.
 * You may obtain a copy of the License at
 *
 *     http://www.apache.org/licenses/LICENSE-2.0
 *
 * Unless required by applicable law or agreed to in writing, software
 * distributed under the License is distributed on an "AS IS" BASIS,
 * WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
 * See the License for the specific language governing permissions and
 * limitations under the License.
 */

#import <Foundation/Foundation.h>

#include <memory>
#include <mutex>
#include <string>

#include "../IWebSocketClient.h"

NS_ASSUME_NONNULL_BEGIN

namespace {

NSString *toNSString(const std::string &value)
{
  NSString *result = [[NSString alloc] initWithBytes:value.data() length:value.size() encoding:NSUTF8StringEncoding];
  return result ?: @"";
}

std::string toStdString(NSString *_Nullable value)
{
  const char *utf8 = value.UTF8String;
  return utf8 != nullptr ? std::string(utf8) : std::string();
}

} // namespace

/// Forwards NSURLSessionWebSocketTask events to an IWebSocketClientDelegate
/// until -detach is called.
@interface DWebSocketTaskDelegate : NSObject <NSURLSessionWebSocketDelegate>

- (instancetype)initWithDelegate:(diamond::dataChannel::IWebSocketClientDelegate *)delegate NS_DESIGNATED_INITIALIZER;
- (instancetype)init NS_UNAVAILABLE;
+ (instancetype)new NS_UNAVAILABLE;

- (void)detach;

@end

@implementation DWebSocketTaskDelegate {
  std::recursive_mutex _lock;
  diamond::dataChannel::IWebSocketClientDelegate *_Nullable _delegate;
  BOOL _opened;
  BOOL _finished;
}

- (instancetype)initWithDelegate:(diamond::dataChannel::IWebSocketClientDelegate *)delegate
{
  self = [super init];
  if (self) {
    _delegate = delegate;
  }
  return self;
}

- (void)detach
{
  std::lock_guard<std::recursive_mutex> guard(_lock);
  _delegate = nullptr;
}

- (void)_receiveOnTask:(NSURLSessionWebSocketTask *)task
{
  auto __weak weakSelf = self;
  [task
    receiveMessageWithCompletionHandler:^(NSURLSessionWebSocketMessage *_Nullable message, NSError *_Nullable error) {
      [weakSelf _didReceiveMessage:message error:error onTask:task];
    }];
}

- (void)_didReceiveMessage:(nullable NSURLSessionWebSocketMessage *)message
                     error:(nullable NSError *)error
                    onTask:(NSURLSessionWebSocketTask *)task
{
  if (error != nil || message == nil) {
    // Connection errors are reported by -URLSession:task:didCompleteWithError:.
    return;
  }
  {
    std::lock_guard<std::recursive_mutex> guard(_lock);
    if (_delegate == nullptr || _finished) {
      return;
    }
    if (message.type == NSURLSessionWebSocketMessageTypeString) {
      _delegate->connectionMessageHandler(diamond::dataChannel::WebSocketMessageType::Text,
                                          toStdString(message.string));
    } else {
      NSData *data = message.data;
      _delegate->connectionMessageHandler(diamond::dataChannel::WebSocketMessageType::Binary,
                                          std::string(static_cast<const char *>(data.bytes), data.length));
    }
  }
  [self _receiveOnTask:task];
}

#pragma mark - NSURLSessionWebSocketDelegate

- (void)URLSession:(NSURLSession *)session
        webSocketTask:(NSURLSessionWebSocketTask *)webSocketTask
  didOpenWithProtocol:(nullable NSString *)protocol
{
  {
    std::lock_guard<std::recursive_mutex> guard(_lock);
    if (_delegate == nullptr || _finished) {
      return;
    }
    _opened = YES;
    _delegate->connectionOpenHandler();
  }
  [self _receiveOnTask:webSocketTask];
}

- (void)URLSession:(NSURLSession *)session
     webSocketTask:(NSURLSessionWebSocketTask *)webSocketTask
  didCloseWithCode:(NSURLSessionWebSocketCloseCode)closeCode
            reason:(nullable NSData *)reason
{
  std::lock_guard<std::recursive_mutex> guard(_lock);
  if (_finished) {
    return;
  }
  _finished = YES;
  if (_delegate == nullptr) {
    return;
  }
  std::string closeReason;
  if (reason.length > 0) {
    closeReason = std::string(static_cast<const char *>(reason.bytes), reason.length);
  } else if (closeCode != NSURLSessionWebSocketCloseCodeNormalClosure) {
    closeReason = "Closed with code " + std::to_string(static_cast<long>(closeCode));
  }
  _delegate->connectionCloseHandler(closeReason);
}

- (void)URLSession:(NSURLSession *)session task:(NSURLSessionTask *)task didCompleteWithError:(nullable NSError *)error
{
  std::lock_guard<std::recursive_mutex> guard(_lock);
  if (_finished) {
    return;
  }
  _finished = YES;
  if (_delegate == nullptr) {
    return;
  }
  const std::string description = toStdString(error.localizedDescription);
  if (_opened) {
    _delegate->connectionCloseHandler(description);
  } else {
    _delegate->connectionFailHandler(description);
  }
}

@end

namespace diamond::dataChannel {
namespace {

/// IWebSocketClient over NSURLSessionWebSocketTask (ws:// and wss://).
class AppleWebSocketClient final : public IWebSocketClient {
public:
  ~AppleWebSocketClient() override
  {
    disconnect();
  }

  bool connect(IWebSocketClientDelegate *const delegate,
               const std::string &url,
               const diamond::engine::Unstructured::Map &headers) override
  {
    NSURL *nsURL = [NSURL URLWithString:toNSString(url)];
    if (nsURL == nil) {
      return false;
    }
    NSMutableURLRequest *request = [NSMutableURLRequest requestWithURL:nsURL];
    for (const auto &[key, value] : headers) {
      [request setValue:toNSString(value.asString()) forHTTPHeaderField:toNSString(key)];
    }
    taskDelegate_ = [[DWebSocketTaskDelegate alloc] initWithDelegate:delegate];
    session_ = [NSURLSession sessionWithConfiguration:NSURLSessionConfiguration.defaultSessionConfiguration
                                             delegate:taskDelegate_
                                        delegateQueue:nil];
    task_ = [session_ webSocketTaskWithRequest:request];
    [task_ resume];
    return true;
  }

  void disconnect(void) override
  {
    [taskDelegate_ detach];
    [task_ cancelWithCloseCode:NSURLSessionWebSocketCloseCodeGoingAway reason:nil];
    [session_ invalidateAndCancel];
    task_ = nil;
    session_ = nil;
    taskDelegate_ = nil;
  }

  bool send(void const *payload, const size_t len, const WebSocketMessageType type) override
  {
    if (task_ == nil) {
      return false;
    }
    NSURLSessionWebSocketMessage *message = nil;
    switch (type) {
      case WebSocketMessageType::Text:
        message = [[NSURLSessionWebSocketMessage alloc]
          initWithString:toNSString(std::string(static_cast<const char *>(payload), len))];
        break;
      case WebSocketMessageType::Binary:
        message = [[NSURLSessionWebSocketMessage alloc] initWithData:[NSData dataWithBytes:payload length:len]];
        break;
    }
    [task_ sendMessage:message
      completionHandler:^(NSError *_Nullable error) {
      }];
    return true;
  }

private:
  NSURLSession *_Nullable session_ = nil;
  NSURLSessionWebSocketTask *_Nullable task_ = nil;
  DWebSocketTaskDelegate *_Nullable taskDelegate_ = nil;
};

} // namespace

std::unique_ptr<IWebSocketClient> makeWebSocketClient(void)
{
  return std::make_unique<AppleWebSocketClient>();
}

} // namespace diamond::dataChannel

NS_ASSUME_NONNULL_END
