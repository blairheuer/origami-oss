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

#import "DEWebNavigationDelegateProxy.h"

#import <DEReportObjC/DEReportObjC.h>

@implementation DEWebNavigationDelegateProxy {
  NSObject<WKNavigationDelegate> *_delegate;
}

+ (instancetype)newWithDelegate:(nullable NSObject<WKNavigationDelegate> *)delegate
{
  DEWebNavigationDelegateProxy *delegateProxy = [DEWebNavigationDelegateProxy new];
  if (!delegateProxy) {
    return nil;
  }

  DEReportMustFixIf(
    [delegate respondsToSelector:@selector(webView:didReceiveAuthenticationChallenge:completionHandler:)],
    @"WARNING: WKNavigationDelegate %@ responds to -webView:didReceiveAuthenticationChallenge:completionHandler: and will prevent automatically responding to certificate challenges.",
    delegate);

  delegateProxy->_delegate = delegate;

  return delegateProxy;
}

#pragma mark - Proxy Method Calls

- (BOOL)conformsToProtocol:(Protocol *)protocol
{
  // Session delegates have multiple potential protocols, so we need to proxy conforming to any protocol.
  return [super conformsToProtocol:protocol] || [_delegate conformsToProtocol:protocol];
}

- (BOOL)respondsToSelector:(SEL)aSelector
{
  // We respond to a selector if we or our delegate responds to it.
  return [super respondsToSelector:aSelector] || [_delegate respondsToSelector:aSelector];
}

- (NSMethodSignature *)methodSignatureForSelector:(SEL)aSelector
{
  // Defer first to delegate and then to ourself.
  NSMethodSignature *signature = [_delegate methodSignatureForSelector:aSelector];
  if (!signature) {
    signature = [super methodSignatureForSelector:aSelector];
  }
  return signature;
}

- (void)forwardInvocation:(NSInvocation *)anInvocation
{
  // Defer first to delegate and then to ourself.
  if ([_delegate respondsToSelector:[anInvocation selector]]) {
    [anInvocation invokeWithTarget:_delegate];
  } else {
    [super forwardInvocation:anInvocation];
  }
}

#pragma mark - WKNavigationDelegate

- (void)webView:(WKWebView *)webView
  didReceiveAuthenticationChallenge:(NSURLAuthenticationChallenge *)challenge
                  completionHandler:(void (^)(NSURLSessionAuthChallengeDisposition disposition,
                                              NSURLCredential *_Nullable credential))completionHandler
{
  completionHandler(NSURLSessionAuthChallengePerformDefaultHandling, nil);
}

@end
