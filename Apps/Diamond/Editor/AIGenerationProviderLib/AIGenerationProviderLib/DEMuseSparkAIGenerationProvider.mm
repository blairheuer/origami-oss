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

#import "DEMuseSparkAIGenerationProvider.h"

#import <DEReportObjC/DEReportObjC.h>
#import <Utils/DESafeAccess.h>

NS_ASSUME_NONNULL_BEGIN

static NSString *const kDEMuseSparkResponsesURL = @"https://api.meta.ai/v1/responses";
static NSString *const kDEMuseSparkModelsURL = @"https://api.meta.ai/v1/models";
static NSTimeInterval const kDEMuseSparkRequestTimeoutInterval = 300.;

static NSURL *DEMuseSparkURLFromStaticString(NSString *urlString)
{
  NSURL *const url = [NSURL URLWithString:urlString];
  DECReportMustFixIfNil(url, @"Invalid static Muse Spark URL: %@", urlString);
  return url;
}

static NSError *DEMuseSparkAIGenerationProviderError(NSString *description)
{
  return [NSError errorWithDomain:@"DEMuseSparkAIGenerationProvider"
                             code:-1
                         userInfo:@ {
                           NSLocalizedDescriptionKey : description,
                         }];
}

@implementation DEMuseSparkAIGenerationProvider {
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
    [NSMutableURLRequest requestWithURL:DEMuseSparkURLFromStaticString(kDEMuseSparkResponsesURL)];
  request.timeoutInterval = kDEMuseSparkRequestTimeoutInterval;
  request.HTTPMethod = @"POST";
  [request setValue:@"application/json" forHTTPHeaderField:@"Content-Type"];
  [request setValue:[NSString stringWithFormat:@"Bearer %@", _apiKey] forHTTPHeaderField:@"Authorization"];

  NSMutableDictionary<NSString *, id> *body = [@{
    @"model" : model,
    @"input" : message,
    @"store" : @NO,
    @"reasoning" : @ {
      @"effort" : @"low",
    },
    @"max_output_tokens" : @16000,
  } mutableCopy];
  if (systemPrompt.length > 0) {
    body[@"instructions"] = systemPrompt;
  }

  request.HTTPBody = [NSJSONSerialization dataWithJSONObject:body options:0 error:nil];
  return request;
}

- (nullable NSURLRequest *)modelsRequest
{
  NSMutableURLRequest *request =
    [NSMutableURLRequest requestWithURL:DEMuseSparkURLFromStaticString(kDEMuseSparkModelsURL)];
  request.HTTPMethod = @"GET";
  [request setValue:[NSString stringWithFormat:@"Bearer %@", _apiKey] forHTTPHeaderField:@"Authorization"];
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
        *error = DEMuseSparkAIGenerationProviderError(
          NSLocalizedString(@"Unexpected response format from Muse Spark.", @"Muse Spark generation parse error"));
      }
      return nil;
    }

    NSString *const outputText = DESafeString(json[@"output_text"]);
    if (outputText.length > 0) {
      return outputText;
    }

    NSMutableArray<NSString *> *textParts = [NSMutableArray new];
    for (id outputItem in DESafeArray(json[@"output"])) {
      JSONObj *const output = DESafeDictionary(outputItem);
      NSString *const outputType = DESafeString(output[@"type"]);
      if (outputType.length > 0 && ![outputType isEqualToString:@"message"]) {
        continue;
      }

      for (id contentItem in DESafeArray(output[@"content"])) {
        JSONObj *const content = DESafeDictionary(contentItem);
        NSString *const contentType = DESafeString(content[@"type"]);
        if (contentType.length > 0 && ![contentType isEqualToString:@"output_text"]) {
          continue;
        }

        NSString *const text = DESafeString(content[@"text"]);
        if (text.length > 0) {
          [textParts addObject:text];
        }
      }
    }

    if (textParts.count > 0) {
      return [textParts componentsJoinedByString:@"\n\n"];
    }

    if (error != NULL) {
      *error = DEMuseSparkAIGenerationProviderError(
        NSLocalizedString(@"Muse Spark returned no text.", @"Muse Spark generation empty response error"));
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
        *error = DEMuseSparkAIGenerationProviderError(
          NSLocalizedString(@"Unexpected Muse Spark model list response.", @"Muse Spark model list parse error"));
      }
      return nil;
    }

    JSONArr *const items = DESafeArray(json[@"data"]);
    if (!items) {
      if (error != NULL) {
        *error = DEMuseSparkAIGenerationProviderError(
          NSLocalizedString(@"Unexpected Muse Spark model list response.", @"Muse Spark model list parse error"));
      }
      return nil;
    }

    NSMutableArray<NSString *> *models = [NSMutableArray new];
    for (id item in items) {
      NSString *const modelID = DESafeString(DESafeDictionary(item)[@"id"]);
      if ([modelID hasPrefix:@"muse-spark-"]) {
        [models addObject:modelID];
      }
    }
    return models;
  };
}

@end

NS_ASSUME_NONNULL_END
