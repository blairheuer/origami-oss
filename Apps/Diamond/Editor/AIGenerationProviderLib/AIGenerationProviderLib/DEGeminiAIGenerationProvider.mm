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

#import "DEGeminiAIGenerationProvider.h"

#import <DEReportObjC/DEReportObjC.h>
#import <Utils/DESafeAccess.h>

NS_ASSUME_NONNULL_BEGIN

static NSString *const kDEGeminiBaseURL = @"https://generativelanguage.googleapis.com/v1beta/models";
static NSString *const kDEGeminiAPIKeyHeader = @"x-goog-api-key";
static NSTimeInterval const kDEGeminiRequestTimeoutInterval = 300.;

static NSURL *DEGeminiURLFromStaticString(NSString *urlString)
{
  NSURL *const url = [NSURL URLWithString:urlString];
  DECReportMustFixIfNil(url, @"Invalid static Gemini URL: %@", urlString);
  return url;
}

static NSURL *DEGeminiGenerateContentURL(NSString *model)
{
  NSCharacterSet *const allowedCharacters = [NSCharacterSet URLPathAllowedCharacterSet];
  NSString *const encodedModel = [model stringByAddingPercentEncodingWithAllowedCharacters:allowedCharacters] ?: model;
  NSString *const urlString = [NSString stringWithFormat:@"%@/%@:generateContent", kDEGeminiBaseURL, encodedModel];
  NSURL *const url = [NSURL URLWithString:urlString];
  DECReportMustFixIfNil(url, @"Invalid Gemini generation URL for model: %@", model);
  return url;
}

static NSError *DEGeminiAIGenerationProviderError(NSString *description)
{
  return [NSError errorWithDomain:@"DEGeminiAIGenerationProvider"
                             code:-1
                         userInfo:@ {
                           NSLocalizedDescriptionKey : description,
                         }];
}

@implementation DEGeminiAIGenerationProvider {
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
  NSMutableURLRequest *request = [NSMutableURLRequest requestWithURL:DEGeminiGenerateContentURL(model)];
  request.timeoutInterval = kDEGeminiRequestTimeoutInterval;
  request.HTTPMethod = @"POST";
  [request setValue:@"application/json" forHTTPHeaderField:@"Content-Type"];
  [request setValue:_apiKey forHTTPHeaderField:kDEGeminiAPIKeyHeader];

  NSMutableDictionary<NSString *, id> *body = [@{
    @"contents" : @[
      @{
        @"parts" : @[
          @{
            @"text" : message,
          },
        ],
      },
    ],
  } mutableCopy];
  if (systemPrompt.length > 0) {
    NSString *const safeSystemPrompt = systemPrompt ?: @"";
    body[@"systemInstruction"] = @{
      @"parts" : @[
        @{
          @"text" : safeSystemPrompt,
        },
      ],
    };
  }

  request.HTTPBody = [NSJSONSerialization dataWithJSONObject:body options:0 error:nil];
  return request;
}

- (nullable NSURLRequest *)modelsRequest
{
  NSMutableURLRequest *request = [NSMutableURLRequest requestWithURL:DEGeminiURLFromStaticString(kDEGeminiBaseURL)];
  request.HTTPMethod = @"GET";
  [request setValue:_apiKey forHTTPHeaderField:kDEGeminiAPIKeyHeader];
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
        *error = DEGeminiAIGenerationProviderError(
          NSLocalizedString(@"Unexpected response format from the Gemini API.", @"Gemini generation parse error"));
      }
      return nil;
    }

    JSONArr *const candidates = DESafeArray(json[@"candidates"]);
    if (candidates.count == 0) {
      if (error != NULL) {
        *error = DEGeminiAIGenerationProviderError(
          NSLocalizedString(@"Empty response from the Gemini API.", @"Gemini generation empty response error"));
      }
      return nil;
    }

    JSONObj *const firstCandidate = DESafeDictionary(candidates.firstObject);
    JSONObj *const contentDictionary = DESafeDictionary(firstCandidate[@"content"]);
    JSONArr *const parts = DESafeArray(contentDictionary[@"parts"]);
    if (parts.count == 0) {
      if (error != NULL) {
        *error = DEGeminiAIGenerationProviderError(
          NSLocalizedString(@"Unexpected response format from the Gemini API.", @"Gemini generation parse error"));
      }
      return nil;
    }

    NSMutableArray<NSString *> *textParts = [NSMutableArray new];
    for (id part in parts) {
      JSONObj *const partDictionary = DESafeDictionary(part);
      if (!partDictionary) {
        continue;
      }
      NSString *const text = DESafeString(partDictionary[@"text"]);
      if (text.length > 0) {
        [textParts addObject:text];
      }
    }

    if (textParts.count == 0) {
      if (error != NULL) {
        *error = DEGeminiAIGenerationProviderError(
          NSLocalizedString(@"Unexpected response format from the Gemini API.", @"Gemini generation parse error"));
      }
      return nil;
    }

    return [textParts componentsJoinedByString:@"\n\n"];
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
        *error = DEGeminiAIGenerationProviderError(
          NSLocalizedString(@"Unexpected Gemini model list response.", @"AI model discovery gemini parse error"));
      }
      return nil;
    }

    JSONArr *const items = DESafeArray(json[@"models"]);
    if (items.count == 0) {
      if (error != NULL) {
        *error = DEGeminiAIGenerationProviderError(
          NSLocalizedString(@"Unexpected Gemini model list response.", @"AI model discovery gemini parse error"));
      }
      return nil;
    }

    NSMutableArray<NSString *> *models = [NSMutableArray new];
    for (id item in items) {
      JSONObj *const itemDictionary = DESafeDictionary(item);
      if (!itemDictionary) {
        continue;
      }

      JSONArr *const methods = DESafeArray(itemDictionary[@"supportedGenerationMethods"]);
      if (methods.count > 0 && ![methods containsObject:@"generateContent"]) {
        continue;
      }

      NSString *name = DESafeString(itemDictionary[@"name"]);
      if (name.length == 0) {
        continue;
      }

      if ([name hasPrefix:@"models/"]) {
        name = [name substringFromIndex:@"models/".length];
      }
      if (name.length > 0) {
        [models addObject:name];
      }
    }
    return models;
  };
}

@end

NS_ASSUME_NONNULL_END
