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

#import <diamond/networkRequestService/URLSessionNetworkRequestService.h>

#import <Foundation/Foundation.h>

#include <diamond/networkRequestService/HttpTypes.h>
#include <memory>
#include <mutex>
#include <string>
#include <utility>

#include <folly/io/IOBuf.h>


#include <diamond/networkRequestService/NetworkRequestService.h>
#include <diamond/networkRequestService/NetworkRequestServiceProvider.h>

namespace diamond::network {
namespace {

NSString* _Nonnull toNSString(const std::string& value) {
  NSString* result = [NSString stringWithUTF8String:value.c_str()];
  return result != nil ? result : @"";
}

std::string toStdString(NSString* _Nullable value) {
  const char* utf8 = [value UTF8String];
  return utf8 != nullptr ? std::string(utf8) : std::string();
}

/// Collects a request body into a std::string. HttpBodyProvider writes all
/// bytes and EOM synchronously inside beginStream(), so the body is complete
/// once beginStream() returns.
class CollectingBodyStream final : public diamond::network::HttpBodyStream {
 public:
  diamond::network::HttpBodyStreamState writeBytes(
      const std::shared_ptr<const diamond::network::HttpBuffer>& bytes)
      override {
    append(bytes.get());
    return diamond::network::HttpBodyStreamState::Streaming;
  }

  diamond::network::HttpBodyStreamState transferBytes(
      std::unique_ptr<const diamond::network::HttpBuffer> bytes) override {
    append(bytes.get());
    return diamond::network::HttpBodyStreamState::Streaming;
  }

  void writeEOM() override {}
  void reportError(const diamond::network::HttpError& /*error*/) override {}
  void reportBodyLength(const uint64_t /*bodyLength*/) override {}

  const std::string& data() const {
    return data_;
  }

 private:
  void append(const diamond::network::HttpBuffer* buffer) {
    if (buffer != nullptr && buffer->size() > 0) {
      data_.append(
          reinterpret_cast<const char*>(buffer->data()), buffer->size());
    }
  }

  std::string data_;
};

/// Best-effort cancellation token wrapping the NSURLSessionTask (may be nil
/// when the request could not be started).
class URLSessionRequestToken final : public diamond::network::HttpRequestToken {
 public:
  explicit URLSessionRequestToken(NSURLSessionTask* task) : task_(task) {}

  void cancel() override {
    [task_ cancel];
  }

 private:
  NSURLSessionTask* task_;
};

diamond::network::HttpHeaderVec headersFromResponse(
    NSHTTPURLResponse* response) {
  diamond::network::HttpHeaderVec headers;
  NSDictionary* fields = response.allHeaderFields;
  for (id name in fields) {
    id value = fields[name];
    if ([name isKindOfClass:[NSString class]] &&
        [value isKindOfClass:[NSString class]]) {
      headers.emplace_back(
          toStdString((NSString*)name), toStdString((NSString*)value));
    }
  }
  return headers;
}

/// A NetworkRequestService that services requests with NSURLSession.
class URLSessionNetworkRequestService final : public NetworkRequestService {
 public:
  std::unique_ptr<diamond::network::HttpRequestToken> sendRequest(
      const diamond::network::HttpRequest& request,
      std::shared_ptr<diamond::network::HttpBodyProvider> requestBody,
      std::unique_ptr<diamond::network::HttpCallbacks> httpCallbacks,
      std::shared_ptr<folly::SequencedExecutor> executor) override {
    auto requestCopy = std::make_shared<diamond::network::HttpRequest>(request);

    NSURL* url = [NSURL URLWithString:toNSString(request.url())];
    if (url == nil) {
      std::shared_ptr<diamond::network::HttpCallbacks> callbacks =
          std::move(httpCallbacks);
      executor->add([callbacks, requestCopy]() {
        diamond::network::HttpError error(
            diamond::network::HttpErrorCode::TransientError,
            "NetworkRequestService",
            -1,
            "Invalid request URL");
        callbacks->onError(error, diamond::network::HttpSummary(*requestCopy));
      });
      return std::make_unique<URLSessionRequestToken>(nil);
    }

    NSMutableURLRequest* urlRequest = [NSMutableURLRequest requestWithURL:url];
    urlRequest.HTTPMethod = toNSString(request.method());
    for (const auto& [name, value] : request.headers()) {
      [urlRequest setValue:toNSString(value)
          forHTTPHeaderField:toNSString(name)];
    }

    if (requestBody != nullptr) {
      auto collector = std::make_shared<CollectingBodyStream>();
      requestBody->beginStream(collector);
      const std::string& body = collector->data();
      if (!body.empty()) {
        urlRequest.HTTPBody = [NSData dataWithBytes:body.data()
                                             length:body.size()];
      }
    }

    // The engine expects a serial executor to preserve onResponse -> onBody ->
    // onEOM ordering, so marshal every callback onto it (NSURLSession delivers
    // the completion on its own queue).
    std::shared_ptr<diamond::network::HttpCallbacks> callbacks =
        std::move(httpCallbacks);

    NSURLSessionDataTask* task = [[NSURLSession sharedSession]
        dataTaskWithRequest:urlRequest
          completionHandler:^(
              NSData* _Nullable data,
              NSURLResponse* _Nullable response,
              NSError* _Nullable error) {
            if (error != nil) {
              std::string domain = toStdString(error.domain);
              long code = static_cast<long>(error.code);
              executor->add([callbacks, requestCopy, domain, code]() {
                diamond::network::HttpError httpError(
                    diamond::network::HttpErrorCode::TransientError,
                    domain,
                    code,
                    "NSURLSession request failed");
                callbacks->onError(
                    httpError, diamond::network::HttpSummary(*requestCopy));
              });
              return;
            }

            NSHTTPURLResponse* http =
                [response isKindOfClass:[NSHTTPURLResponse class]]
                ? (NSHTTPURLResponse*)response
                : nil;
            uint16_t statusCode =
                http != nil ? static_cast<uint16_t>(http.statusCode) : 0;
            diamond::network::HttpHeaderVec headers = http != nil
                ? headersFromResponse(http)
                : diamond::network::HttpHeaderVec{};
            std::string bodyBytes;
            if (data.length > 0) {
              bodyBytes.assign(
                  reinterpret_cast<const char*>(data.bytes), data.length);
            }

            executor->add([callbacks,
                           requestCopy,
                           statusCode,
                           headers = std::move(headers),
                           bodyBytes = std::move(bodyBytes)]() mutable {
              callbacks->onResponse(
                  diamond::network::HttpResponse(statusCode, headers));
              if (!bodyBytes.empty()) {
                callbacks->onBody(
                    folly::IOBuf::copyBuffer(
                        bodyBytes.data(), bodyBytes.size()));
              }
              callbacks->onEOM(diamond::network::HttpSummary(*requestCopy));
            });
          }];
    [task resume];

    return std::make_unique<URLSessionRequestToken>(task);
  }
};

} // namespace

void installURLSessionNetworkRequestService() {
  static std::once_flag onceFlag;
  std::call_once(onceFlag, [] {
    NetworkRequestServiceProvider::setNetworkRequestService(
        NetworkRequestServiceType::Normal,
        std::make_shared<URLSessionNetworkRequestService>());
  });
}

} // namespace diamond::network
