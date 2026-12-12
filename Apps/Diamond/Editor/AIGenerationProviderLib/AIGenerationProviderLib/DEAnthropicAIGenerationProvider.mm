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

#import "DEAnthropicAIGenerationProvider.h"

#import <DEReportObjC/DEReportObjC.h>
#import <Utils/DESafeAccess.h>

NS_ASSUME_NONNULL_BEGIN

static NSString *const kDEAnthropicMessagesURL = @"https://api.anthropic.com/v1/messages";
static NSString *const kDEAnthropicModelsURL = @"https://api.anthropic.com/v1/models";
static NSString *const kDEAnthropicVersion = @"2023-06-01";
static NSTimeInterval const kDEAnthropicRequestTimeoutInterval = 300.;

static NSURL *DEAnthropicURLFromStaticString(NSString *urlString)
{
  NSURL *const url = [NSURL URLWithString:urlString];
  DECReportMustFixIfNil(url, @"Invalid static Anthropic URL: %@", urlString);
  return url;
}

static NSError *DEAnthropicAIGenerationProviderError(NSString *description)
{
  return [NSError errorWithDomain:@"DEAnthropicAIGenerationProvider"
                             code:-1
                         userInfo:@ {
                           NSLocalizedDescriptionKey : description,
                         }];
}

@implementation DEAnthropicAIGenerationProvider {
  NSString *_apiKey;
}

- (instancetype)initWithAPIKey:(NSString *)apiKey
{
  self = [super init];
  if (!self) {
    return nil;
  }
  _apiKey = [apiKey copy];
  return self;
}

- (NSURLRequest *)textGenerationRequestWithModel:(NSString *)model
                                         message:(NSString *)message
                                    systemPrompt:(nullable NSString *)systemPrompt
{
  NSMutableURLRequest *request =
    [NSMutableURLRequest requestWithURL:DEAnthropicURLFromStaticString(kDEAnthropicMessagesURL)];
  request.timeoutInterval = kDEAnthropicRequestTimeoutInterval;
  request.HTTPMethod = @"POST";
  [request setValue:@"application/json" forHTTPHeaderField:@"Content-Type"];
  [request setValue:_apiKey forHTTPHeaderField:@"x-api-key"];
  [request setValue:kDEAnthropicVersion forHTTPHeaderField:@"anthropic-version"];

  NSMutableDictionary<NSString *, id> *body = [@{
    @"model" : model,
    @"max_tokens" : @16000,
    @"messages" : @[
      @{
        @"role" : @"user",
        @"content" : @[
          @{
            @"type" : @"text",
            @"text" : message,
          },
        ],
      },
    ],
  } mutableCopy];
  if (systemPrompt.length > 0) {
    body[@"system"] = systemPrompt;
  }

  request.HTTPBody = [NSJSONSerialization dataWithJSONObject:body options:0 error:nil];
  return request;
}

- (nullable NSURLRequest *)modelsRequest
{
  NSMutableURLRequest *request =
    [NSMutableURLRequest requestWithURL:DEAnthropicURLFromStaticString(kDEAnthropicModelsURL)];
  request.HTTPMethod = @"GET";
  [request setValue:_apiKey forHTTPHeaderField:@"x-api-key"];
  [request setValue:kDEAnthropicVersion forHTTPHeaderField:@"anthropic-version"];
  return request;
}

- (DEAIGenerationProviderTextResponseParser)textResponseParser
{
  return ^NSString *_Nullable(NSData *data, NSHTTPURLResponse *_Nullable response, NSError *_Nullable *_Nullable error)
  {
    id const jsonObject = [NSJSONSerialization JSONObjectWithData:data options:0 error:error];
    JSONObj *const json = DESafeDictionary(jsonObject);
    if (!json) {
      if (error != NULL && *error == nil) {
        *error = DEAnthropicAIGenerationProviderError(NSLocalizedString(
          @"Unexpected response format from the Anthropic API.", @"Anthropic generation parse error"));
      }
      return nil;
    }

    JSONArr *const content = DESafeArray(json[@"content"]);
    if (content.count == 0) {
      if (error != NULL) {
        *error = DEAnthropicAIGenerationProviderError(
          NSLocalizedString(@"Empty response from the Anthropic API.", @"Anthropic generation empty response error"));
      }
      return nil;
    }

    NSMutableArray<NSString *> *parts = [NSMutableArray new];
    for (id item in content) {
      JSONObj *const itemDictionary = DESafeDictionary(item);
      if (!itemDictionary) {
        continue;
      }
      NSString *const text = DESafeString(itemDictionary[@"text"]);
      if (text.length > 0) {
        [parts addObject:text];
      }
    }

    if (parts.count == 0) {
      if (error != NULL) {
        *error = DEAnthropicAIGenerationProviderError(NSLocalizedString(
          @"Unexpected response format from the Anthropic API.", @"Anthropic generation parse error"));
      }
      return nil;
    }

    return [parts componentsJoinedByString:@"\n\n"];
  };
}

- (DEAIGenerationProviderModelListResponseParser)modelListResponseParser
{
  return ^NSArray<NSString *> *_Nullable(NSData *data, NSError *_Nullable *_Nullable error)
  {
    id const jsonObject = [NSJSONSerialization JSONObjectWithData:data options:0 error:error];
    JSONObj *const json = DESafeDictionary(jsonObject);
    if (!json) {
      if (error != NULL && *error == nil) {
        *error = DEAnthropicAIGenerationProviderError(
          NSLocalizedString(@"Unexpected Anthropic model list response.", @"AI model discovery anthropic parse error"));
      }
      return nil;
    }

    JSONArr *const items = DESafeArray(json[@"data"]);
    if (items.count == 0) {
      if (error != NULL) {
        *error = DEAnthropicAIGenerationProviderError(
          NSLocalizedString(@"Unexpected Anthropic model list response.", @"AI model discovery anthropic parse error"));
      }
      return nil;
    }

    NSMutableArray<NSString *> *models = [NSMutableArray new];
    for (id item in items) {
      JSONObj *const itemDictionary = DESafeDictionary(item);
      if (!itemDictionary) {
        continue;
      }
      NSString *const modelID = DESafeString(itemDictionary[@"id"]);
      if (modelID.length > 0) {
        [models addObject:modelID];
      }
    }
    return models;
  };
}

@end

NS_ASSUME_NONNULL_END
