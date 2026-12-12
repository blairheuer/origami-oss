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

#import "DEJavascriptDirectLLMRequestOperation.h"

#import <Copilot/DECopilotUtils.h>
#import <Utils/DESafeAccess.h>

NS_ASSUME_NONNULL_BEGIN

static NSString *const kDEJavascriptDirectLLMRequestOperationErrorDomain =
  @"DEJavascriptDirectLLMRequestOperationErrorDomain";

static NSError *DEJavascriptDirectLLMRequestOperationError(NSInteger code, NSString *description)
{
  return [NSError errorWithDomain:kDEJavascriptDirectLLMRequestOperationErrorDomain
                             code:code
                         userInfo:@ {
                           NSLocalizedDescriptionKey : description,
                         }];
}

static NSString *_Nullable DESanitizedDirectLLMHTTPErrorDetail(NSData *_Nullable data)
{
  if (data.length == 0) {
    return nil;
  }

  id const jsonObject = [NSJSONSerialization JSONObjectWithData:data options:0 error:nil];
  JSONObj *const json = DESafeDictionary(jsonObject);
  if (!json) {
    return nil;
  }

  NSString *message = DESafeString(DESafeDictionary(json[@"error"])[@"message"]);
  if (message.length == 0) {
    message = DESafeString(json[@"message"]);
  }
  if (message.length == 0) {
    return nil;
  }

  message = [[message componentsSeparatedByCharactersInSet:NSCharacterSet.whitespaceAndNewlineCharacterSet]
    componentsJoinedByString:@" "];
  while ([message containsString:@"  "]) {
    message = [message stringByReplacingOccurrencesOfString:@"  " withString:@" "];
  }

  if (message.length > 200) {
    message = [[message substringToIndex:200] stringByAppendingString:@"..."];
  }
  return message;
}

@implementation DEJavascriptDirectLLMRequestOperation {
  BOOL _executing;
  BOOL _finished;
  NSURLRequest *_request;
  DEJavascriptDirectLLMResponseParser _parseResponse;
  DECopilotRequestCallback _callback;
  NSURLSessionDataTask *_task;
}

- (instancetype)initWithRequest:(NSURLRequest *)request
                  parseResponse:(DEJavascriptDirectLLMResponseParser)parseResponse
                       callback:(DECopilotRequestCallback)callback
{
  self = [super init];
  if (!self) {
    return nil;
  }
  _request = [request copy];
  _parseResponse = [parseResponse copy];
  _callback = [callback copy];
  return self;
}

- (void)start
{
  if (self.isCancelled) {
    [self _finish];
    return;
  }

  self.executing = YES;

  NSURLSession *const session = [NSURLSession sharedSession];
  auto __weak weakSelf = self;
  NSURLSessionDataTask *const task = [session
    dataTaskWithRequest:_request
      completionHandler:^(NSData *_Nullable data, NSURLResponse *_Nullable response, NSError *_Nullable error) {
        DEJavascriptDirectLLMRequestOperation *const strongSelf = weakSelf;
        if (!strongSelf) {
          return;
        }
        if (strongSelf.isCancelled) {
          [strongSelf _finish];
          return;
        }

        if (error) {
          [strongSelf _callbackWithError:error];
          return;
        }

        NSHTTPURLResponse *const httpResponse = DESafeCastToClass(response, NSHTTPURLResponse);
        NSData *const responseData = data ?: [NSData data];
        if (![httpResponse isKindOfClass:[NSHTTPURLResponse class]]) {
          [strongSelf _callbackWithError:DEJavascriptDirectLLMRequestOperationError(
                                           -1,
                                           NSLocalizedString(@"The AI provider returned an invalid response.",
                                                             @"AI provider invalid response error"))];
          return;
        }

        if (httpResponse.statusCode < 200 || httpResponse.statusCode >= 300) {
          NSString *const responseBody = DESanitizedDirectLLMHTTPErrorDetail(responseData);
          NSString *const description = responseBody.length > 0
            ? [NSString stringWithFormat:NSLocalizedString(@"The AI provider request failed (%1$ld): %2$@",
                                                           @"AI provider HTTP error with body"),
                                         (long)httpResponse.statusCode,
                                         responseBody]
            : [NSString stringWithFormat:NSLocalizedString(@"The AI provider request failed with status %ld.",
                                                           @"AI provider HTTP error"),
                                         (long)httpResponse.statusCode];
          [strongSelf
            _callbackWithError:DEJavascriptDirectLLMRequestOperationError(httpResponse.statusCode, description)];
          return;
        }

        NSError *parseError = nil;
        NSString *const rawResponse = strongSelf->_parseResponse(responseData, httpResponse, &parseError);
        if (parseError) {
          [strongSelf _callbackWithError:parseError];
          return;
        }

        NSString *const trimmedRawResponse =
          [rawResponse stringByTrimmingCharactersInSet:NSCharacterSet.whitespaceAndNewlineCharacterSet];
        if (trimmedRawResponse.length == 0) {
          [strongSelf _callbackWithError:DEJavascriptDirectLLMRequestOperationError(
                                           -1,
                                           NSLocalizedString(@"The AI provider returned an empty response.",
                                                             @"AI provider empty response error"))];
          return;
        }

        NSString *const resultJS = DECopilotParseOrigamiJSFromResponse(trimmedRawResponse) ?: trimmedRawResponse;
        NSString *const trimmedResultJS =
          [resultJS stringByTrimmingCharactersInSet:NSCharacterSet.whitespaceAndNewlineCharacterSet];
        if (trimmedResultJS.length == 0) {
          [strongSelf _callbackWithError:DEJavascriptDirectLLMRequestOperationError(
                                           -1,
                                           NSLocalizedString(
                                             @"The AI provider response did not contain valid Origami JavaScript.",
                                             @"AI provider invalid JS response error"))];
          return;
        }

        NSString *const title = DECopilotParseTitleFromOrigamiJSResponse(trimmedRawResponse);
        [strongSelf _callbackWithResult:trimmedResultJS title:title];
      }];
  @synchronized(self) {
    _task = task;
  }
  if (self.isCancelled) {
    [task cancel];
    [self _finish];
    return;
  }
  [task resume];
}

- (void)_callbackWithResult:(NSString *)resultJS title:(nullable NSString *)title
{
  DECopilotRequestCallback callback = nil;
  @synchronized(self) {
    if (_finished || self.isCancelled) {
      [self _finish];
      return;
    }
    callback = [_callback copy];
  }
  if (callback) {
    callback(resultJS, title, nil);
  }
  [self _finish];
}

- (void)_callbackWithError:(NSError *)error
{
  DECopilotRequestCallback callback = nil;
  @synchronized(self) {
    if (_finished || self.isCancelled) {
      [self _finish];
      return;
    }
    callback = [_callback copy];
  }
  if (callback) {
    callback(nil, nil, error);
  }
  [self _finish];
}

- (void)_finish
{
  @synchronized(self) {
    if (_finished) {
      return;
    }
    _task = nil;
  }
  [self setExecuting:NO];
  [self setFinished:YES];
}

#pragma mark - NSOperation

- (void)cancel
{
  [super cancel];
  NSURLSessionDataTask *task = nil;
  @synchronized(self) {
    task = _task;
  }
  [task cancel];
  [self _finish];
}

- (BOOL)isAsynchronous
{
  return YES;
}

- (void)setFinished:(BOOL)finished
{
  @synchronized(self) {
    if (_finished == finished) {
      return;
    }

    [self willChangeValueForKey:@"isFinished"];
    _finished = finished;
    [self didChangeValueForKey:@"isFinished"];
  }
}

- (BOOL)isFinished
{
  return _finished;
}

- (void)setExecuting:(BOOL)executing
{
  @synchronized(self) {
    if (_executing == executing) {
      return;
    }

    [self willChangeValueForKey:@"isExecuting"];
    _executing = executing;
    [self didChangeValueForKey:@"isExecuting"];
  }
}

- (BOOL)isExecuting
{
  return _executing;
}

@end

NS_ASSUME_NONNULL_END
