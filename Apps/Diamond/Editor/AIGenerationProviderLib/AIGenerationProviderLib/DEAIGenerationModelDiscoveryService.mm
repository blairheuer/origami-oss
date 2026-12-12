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

#import "DEAIGenerationModelDiscoveryService.h"

#import <AIGenerationProviderLib/DEAIGenerationCredentialStore.h>
#import <AIGenerationProviderLib/DEAIGenerationPaletteEntry.h>
#import <AIGenerationProviderLib/DEAIGenerationProvider.h>
#import <AIGenerationProviderLib/DEAIGenerationProviderDescriptor.h>
#import <AIGenerationProviderLib/DEAnthropicAIGenerationProvider.h>
#import <AIGenerationProviderLib/DEGeminiAIGenerationProvider.h>
#import <AIGenerationProviderLib/DEMuseSparkAIGenerationProvider.h>
#import <AIGenerationProviderLib/DEOpenAICompatibleAIGenerationProvider.h>
#import <Utils/DESafeAccess.h>

NS_ASSUME_NONNULL_BEGIN

static NSString *const kDEAIGenerationModelDiscoveryServiceErrorDomain =
  @"DEAIGenerationModelDiscoveryServiceErrorDomain";

static NSError *DEAIGenerationModelDiscoveryServiceError(NSInteger code, NSString *description)
{
  return [NSError errorWithDomain:kDEAIGenerationModelDiscoveryServiceErrorDomain
                             code:code
                         userInfo:@ {
                           NSLocalizedDescriptionKey : description,
                         }];
}

static void DECompleteModelDiscovery(DEAIGenerationModelDiscoveryCompletion completion,
                                     NSArray<NSString *> *_Nullable models,
                                     NSError *_Nullable error)
{
  dispatch_async(dispatch_get_main_queue(), ^{
    completion(models, error);
  });
}

static NSArray<NSString *> *DESortedUniqueStrings(NSArray<NSString *> *strings)
{
  NSMutableOrderedSet<NSString *> *uniqueStrings = [NSMutableOrderedSet orderedSet];
  for (NSString *string in strings) {
    if (string.length > 0) {
      [uniqueStrings addObject:string];
    }
  }

  return [[uniqueStrings array] sortedArrayUsingSelector:@selector(localizedCaseInsensitiveCompare:)];
}

static NSString *_Nullable DESanitizedHTTPErrorDetailFromData(NSData *_Nullable data)
{
  if (data.length == 0) {
    return nil;
  }

  NSData *const responseData = data ?: [NSData data];
  id const jsonObject = [NSJSONSerialization JSONObjectWithData:responseData options:0 error:nil];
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

static NSError *_Nullable DEHTTPErrorFromResponse(NSHTTPURLResponse *_Nullable response, NSData *_Nullable data)
{
  if (![response isKindOfClass:[NSHTTPURLResponse class]]) {
    return DEAIGenerationModelDiscoveryServiceError(
      -1,
      NSLocalizedString(@"The AI provider returned an invalid response while loading models.",
                        @"AI model discovery invalid response error"));
  }

  if (response.statusCode >= 200 && response.statusCode < 300) {
    return nil;
  }

  NSString *const responseBody = DESanitizedHTTPErrorDetailFromData(data);
  NSString *const description = responseBody.length > 0
    ? [NSString stringWithFormat:NSLocalizedString(@"Loading models failed (%1$ld): %2$@",
                                                   @"AI model discovery HTTP error with body"),
                                 (long)response.statusCode,
                                 responseBody]
    : [NSString
        stringWithFormat:NSLocalizedString(@"Loading models failed with status %ld.", @"AI model discovery HTTP error"),
                         (long)response.statusCode];
  return DEAIGenerationModelDiscoveryServiceError(response.statusCode, description);
}

@implementation DEAIGenerationModelDiscoveryService

- (instancetype)init
{
  self = [super init];
  if (!self) {
    return nil;
  }
  return self;
}

- (void)discoverModelsForEntry:(DEAIGenerationPaletteEntry *)entry
                    completion:(DEAIGenerationModelDiscoveryCompletion)completion
{
  DEAIGenerationProviderDescriptor *const descriptor =
    [DEAIGenerationProviderDescriptor descriptorWithIdentifier:entry.providerID];
  if (!descriptor || !descriptor.supportsModelDiscovery) {
    DECompleteModelDiscovery(completion,
                             nil,
                             DEAIGenerationModelDiscoveryServiceError(
                               -1,
                               NSLocalizedString(@"This provider does not support automatic model loading yet.",
                                                 @"AI model discovery unsupported provider error")));
    return;
  }

  if ([entry.providerID isEqualToString:DEAIGenerationProviderIdentifierOpenAI]) {
    NSString *const apiKey = [self _credentialForEntry:entry completion:completion];
    if (apiKey.length == 0) {
      return;
    }

    DEOpenAICompatibleAIGenerationProvider *const provider =
      [[DEOpenAICompatibleAIGenerationProvider alloc] initWithAPIKey:apiKey];
    [self _discoverModelsWithProvider:provider completion:completion];
    return;
  }

  if ([entry.providerID isEqualToString:DEAIGenerationProviderIdentifierAnthropic]) {
    NSString *const apiKey = [self _credentialForEntry:entry completion:completion];
    if (apiKey.length == 0) {
      return;
    }
    DEAnthropicAIGenerationProvider *const provider = [[DEAnthropicAIGenerationProvider alloc] initWithAPIKey:apiKey];
    [self _discoverModelsWithProvider:provider completion:completion];
    return;
  }

  if ([entry.providerID isEqualToString:DEAIGenerationProviderIdentifierGoogle]) {
    NSString *const apiKey = [self _credentialForEntry:entry completion:completion];
    if (apiKey.length == 0) {
      return;
    }

    DEGeminiAIGenerationProvider *const provider = [[DEGeminiAIGenerationProvider alloc] initWithAPIKey:apiKey];
    [self _discoverModelsWithProvider:provider completion:completion];
    return;
  }

  if ([entry.providerID isEqualToString:DEAIGenerationProviderIdentifierMuseSpark]) {
    NSString *const apiKey = [self _credentialForEntry:entry completion:completion];
    if (apiKey.length == 0) {
      return;
    }

    DEMuseSparkAIGenerationProvider *const provider = [[DEMuseSparkAIGenerationProvider alloc] initWithAPIKey:apiKey];
    [self _discoverModelsWithProvider:provider completion:completion];
    return;
  }

  DECompleteModelDiscovery(
    completion,
    nil,
    DEAIGenerationModelDiscoveryServiceError(-1,
                                             NSLocalizedString(@"The selected provider is not supported yet.",
                                                               @"AI model discovery unsupported provider error")));
}

- (nullable NSString *)_credentialForEntry:(DEAIGenerationPaletteEntry *)entry
                                completion:(DEAIGenerationModelDiscoveryCompletion)completion
{
  NSError *credentialError = nil;
  NSString *const credentialIdentifier = entry.credentialIdentifier;
  if (credentialIdentifier.length == 0) {
    DECompleteModelDiscovery(completion,
                             nil,
                             DEAIGenerationModelDiscoveryServiceError(
                               -1,
                               NSLocalizedString(@"Save the API key for this provider before loading models.",
                                                 @"AI model discovery missing credential error")));
    return nil;
  }

  NSString *const credential = [[DEAIGenerationCredentialStore sharedStore] credentialForIdentifier:credentialIdentifier
                                                                                              error:&credentialError];
  if (credential.length > 0) {
    return credential;
  }

  DECompleteModelDiscovery(completion,
                           nil,
                           credentialError
                             ?: DEAIGenerationModelDiscoveryServiceError(
                                  -1,
                                  NSLocalizedString(@"Save the API key for this provider before loading models.",
                                                    @"AI model discovery missing credential error")));
  return nil;
}

- (void)_discoverModelsWithProvider:(id<DEAIGenerationProvider>)provider
                         completion:(DEAIGenerationModelDiscoveryCompletion)completion
{
  NSURLRequest *const request = provider.modelsRequest;
  if (!request) {
    DECompleteModelDiscovery(
      completion,
      nil,
      DEAIGenerationModelDiscoveryServiceError(
        -1, NSLocalizedString(@"Enter a valid URL before loading models.", @"AI model discovery invalid URL error")));
    return;
  }

  [self _performRequest:request parse:provider.modelListResponseParser completion:completion];
}

- (void)_performRequest:(NSURLRequest *)request
                  parse:(NSArray<NSString *> *_Nullable (^)(NSData *data, NSError *__autoreleasing *parseError))parse
             completion:(DEAIGenerationModelDiscoveryCompletion)completion
{
  NSURLSessionDataTask *task = [[NSURLSession sharedSession]
    dataTaskWithRequest:request
      completionHandler:^(NSData *_Nullable data, NSURLResponse *_Nullable response, NSError *_Nullable error) {
        if (error) {
          DECompleteModelDiscovery(completion, nil, error);
          return;
        }

        NSHTTPURLResponse *const httpResponse = DESafeCastToClass(response, NSHTTPURLResponse);
        NSError *httpError = DEHTTPErrorFromResponse(httpResponse, data);
        if (httpError) {
          DECompleteModelDiscovery(completion, nil, httpError);
          return;
        }

        NSError *parseError = nil;
        NSArray<NSString *> *models = parse(data ?: [NSData data], &parseError);
        if (parseError) {
          DECompleteModelDiscovery(completion, nil, parseError);
          return;
        }

        NSArray<NSString *> *modelsToSort = models;
        if (modelsToSort == nil) {
          modelsToSort = @[];
        }
        NSArray<NSString *> *sortedModels = DESortedUniqueStrings(modelsToSort);
        if (sortedModels.count == 0) {
          DECompleteModelDiscovery(
            completion,
            nil,
            DEAIGenerationModelDiscoveryServiceError(-1,
                                                     NSLocalizedString(@"No models were returned for this provider.",
                                                                       @"AI model discovery empty result error")));
          return;
        }

        DECompleteModelDiscovery(completion, sortedModels, nil);
      }];
  [task resume];
}

@end

NS_ASSUME_NONNULL_END
