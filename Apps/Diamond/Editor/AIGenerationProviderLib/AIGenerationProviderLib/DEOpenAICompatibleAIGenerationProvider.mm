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

#import "DEOpenAICompatibleAIGenerationProvider.h"

#import <DEReportObjC/DEReportObjC.h>
#import <Utils/DESafeAccess.h>

NS_ASSUME_NONNULL_BEGIN

static NSString *const kDEOpenAICompatibleDefaultBaseURL = @"https://api.openai.com";
static NSTimeInterval const kDEOpenAICompatibleRequestTimeoutInterval = 300.;

static NSURL *DEOpenAICompatibleURLByAppendingPathComponentOrFallback(NSURL *baseURL, NSString *pathComponent)
{
  NSURL *const appendedURL = [baseURL URLByAppendingPathComponent:pathComponent];
  return appendedURL ?: baseURL;
}

static NSError *DEOpenAICompatibleAIGenerationProviderError(NSString *description)
{
  return [NSError errorWithDomain:@"DEOpenAICompatibleAIGenerationProvider"
                             code:-1
                         userInfo:@ {
                           NSLocalizedDescriptionKey : description,
                         }];
}

@implementation DEOpenAICompatibleAIGenerationProvider {
  NSURL *_baseURL;
  NSString *_apiKey;
}

+ (NSURL *)defaultBaseURL
{
  NSURL *const url = [NSURL URLWithString:kDEOpenAICompatibleDefaultBaseURL];
  DECReportMustFixIfNil(url, @"Bad OpenAI-compatible default URL creation");
  return url;
}

- (instancetype)initWithAPIKey:(NSString *)apiKey
{
  return [self initWithBaseURL:[self.class defaultBaseURL] apiKey:apiKey];
}

- (instancetype)initWithBaseURL:(NSURL *)baseURL apiKey:(nullable NSString *)apiKey
{
  self = [super init];
  if (!self) {
    return nil;
  }
  _baseURL = [baseURL copy];
  _apiKey = [apiKey copy];
  return self;
}

- (NSURLRequest *)textGenerationRequestWithModel:(NSString *)model
                                         message:(NSString *)message
                                    systemPrompt:(nullable NSString *)systemPrompt
{
  NSMutableURLRequest *request =
    [NSMutableURLRequest requestWithURL:[self.class _chatCompletionsURLForBaseURL:_baseURL]];
  request.timeoutInterval = kDEOpenAICompatibleRequestTimeoutInterval;
  request.HTTPMethod = @"POST";
  [request setValue:@"application/json" forHTTPHeaderField:@"Content-Type"];
  if (_apiKey.length > 0) {
    [request setValue:[NSString stringWithFormat:@"Bearer %@", _apiKey] forHTTPHeaderField:@"Authorization"];
  }

  NSMutableArray<NSDictionary<NSString *, id> *> *messages = [NSMutableArray new];
  if (systemPrompt.length > 0) {
    NSString *const safeSystemPrompt = systemPrompt ?: @"";
    [messages addObject:@{
      @"role" : @"system",
      @"content" : safeSystemPrompt,
    }];
  }
  [messages addObject:@{
    @"role" : @"user",
    @"content" : message,
  }];

  NSDictionary *const body = @{
    @"model" : model,
    @"messages" : messages,
  };
  request.HTTPBody = [NSJSONSerialization dataWithJSONObject:body options:0 error:nil];
  return request;
}

- (nullable NSURLRequest *)modelsRequest
{
  NSURL *const modelsURL = [self.class _modelsURLForBaseURL:_baseURL];
  if (!modelsURL) {
    return nil;
  }

  NSMutableURLRequest *request = [NSMutableURLRequest requestWithURL:modelsURL];
  request.HTTPMethod = @"GET";
  if (_apiKey.length > 0) {
    [request setValue:[NSString stringWithFormat:@"Bearer %@", _apiKey] forHTTPHeaderField:@"Authorization"];
  }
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
        *error = DEOpenAICompatibleAIGenerationProviderError(NSLocalizedString(
          @"Unexpected response format from the OpenAI-compatible API.", @"OpenAI-compatible generation parse error"));
      }
      return nil;
    }

    JSONArr *const choices = DESafeArray(json[@"choices"]);
    if (choices.count == 0) {
      if (error != NULL) {
        *error = DEOpenAICompatibleAIGenerationProviderError(NSLocalizedString(
          @"Empty response from the OpenAI-compatible API.", @"OpenAI-compatible generation empty response error"));
      }
      return nil;
    }

    JSONObj *const firstChoice = DESafeDictionary(choices.firstObject);
    JSONObj *const messageDictionary = DESafeDictionary(firstChoice[@"message"]);
    id const content = messageDictionary[@"content"];
    NSString *const contentString = DESafeString(content);
    if (contentString.length > 0) {
      return contentString;
    }
    JSONArr *const contentArray = DESafeArray(content);
    if (contentArray != nil) {
      NSMutableArray<NSString *> *parts = [NSMutableArray new];
      for (id part in contentArray) {
        JSONObj *const partDictionary = DESafeDictionary(part);
        if (!partDictionary) {
          continue;
        }
        NSString *const text = DESafeString(partDictionary[@"text"]);
        if (text.length > 0) {
          [parts addObject:text];
        }
      }
      if (parts.count > 0) {
        return [parts componentsJoinedByString:@"\n\n"];
      }
    }

    if (error != NULL) {
      *error = DEOpenAICompatibleAIGenerationProviderError(NSLocalizedString(
        @"Unexpected response format from the OpenAI-compatible API.", @"OpenAI-compatible generation parse error"));
    }
    return nil;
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
        *error = DEOpenAICompatibleAIGenerationProviderError(NSLocalizedString(
          @"Unexpected OpenAI-compatible model list response.", @"AI model discovery OpenAI-compatible parse error"));
      }
      return nil;
    }

    JSONArr *const items = DESafeArray(json[@"data"]);
    if (items.count == 0) {
      if (error != NULL) {
        *error = DEOpenAICompatibleAIGenerationProviderError(NSLocalizedString(
          @"Unexpected OpenAI-compatible model list response.", @"AI model discovery OpenAI-compatible parse error"));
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

+ (NSURL *)_chatCompletionsURLForBaseURL:(NSURL *)baseURL
{
  NSString *const normalizedPath = baseURL.path.lowercaseString;
  if ([normalizedPath hasSuffix:@"/chat/completions"]) {
    return baseURL;
  }
  if ([normalizedPath hasSuffix:@"/v1"]) {
    return DEOpenAICompatibleURLByAppendingPathComponentOrFallback(baseURL, @"chat/completions");
  }
  return DEOpenAICompatibleURLByAppendingPathComponentOrFallback(baseURL, @"v1/chat/completions");
}

+ (nullable NSURL *)_modelsURLForBaseURL:(NSURL *)baseURL
{
  NSString *const normalizedPath = baseURL.path.lowercaseString;
  if ([normalizedPath hasSuffix:@"/models"]) {
    return baseURL;
  }
  if ([normalizedPath hasSuffix:@"/v1"]) {
    return [baseURL URLByAppendingPathComponent:@"models"];
  }
  return [baseURL URLByAppendingPathComponent:@"v1/models"];
}

@end

NS_ASSUME_NONNULL_END
