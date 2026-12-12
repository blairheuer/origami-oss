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

#import "DEJavascriptAIGenerationRequestProviderFactory.h"

#import <AIGenerationCore/DEAIGenerationRequestTargetProviderRegistry.h>
#import <AIGenerationProviderLib/DEAIGenerationCredentialStore.h>
#import <AIGenerationProviderLib/DEAIGenerationPaletteEntry.h>
#import <AIGenerationProviderLib/DEAIGenerationProviderDescriptor.h>
#import <AIGenerationProviderLib/DEAIGenerationRequestTarget.h>
#import <EditorLib/DEAIGenerationSettings.h>
#import <Utils/NSURL+DEString.h>

#import "DEAnthropicRequestProvider.h"
#import "DEGeminiRequestProvider.h"
#import "DEMuseSparkRequestProvider.h"
#import "DEOpenAICompatibleRequestProvider.h"

NS_ASSUME_NONNULL_BEGIN

static NSString *const kDEJavascriptAIGenerationRequestProviderFactoryErrorDomain =
  @"DEJavascriptAIGenerationRequestProviderFactoryErrorDomain";

static NSError *DEJavascriptAIGenerationRequestProviderFactoryError(NSInteger code, NSString *description)
{
  return [NSError errorWithDomain:kDEJavascriptAIGenerationRequestProviderFactoryErrorDomain
                             code:code
                         userInfo:@ {
                           NSLocalizedDescriptionKey : description,
                         }];
}

static BOOL DEHostLooksLocal(NSString *host)
{
  NSString *const normalizedHost = host.lowercaseString;
  if (normalizedHost.length == 0) {
    return NO;
  }

  if ([normalizedHost isEqualToString:@"localhost"] || [normalizedHost isEqualToString:@"127.0.0.1"] ||
      [normalizedHost isEqualToString:@"::1"] || [normalizedHost hasSuffix:@".local"] ||
      [normalizedHost isEqualToString:@"host.docker.internal"]) {
    return YES;
  }

  if (![normalizedHost containsString:@"."]) {
    return YES;
  }

  NSArray<NSString *> *const components = [normalizedHost componentsSeparatedByString:@"."];
  if (components.count != 4) {
    return NO;
  }

  NSMutableArray<NSNumber *> *octets = [NSMutableArray new];
  for (NSString *component in components) {
    if (component.length == 0 || component.length > 3) {
      return NO;
    }
    NSScanner *scanner = [NSScanner scannerWithString:component];
    NSInteger value = 0;
    if (![scanner scanInteger:&value] || !scanner.isAtEnd || value < 0 || value > 255) {
      return NO;
    }
    [octets addObject:@(value)];
  }

  NSInteger const first = octets[0].integerValue;
  NSInteger const second = octets[1].integerValue;
  return first == 10 || first == 127 || (first == 172 && second >= 16 && second <= 31) ||
    (first == 192 && second == 168);
}

static NSURL *_Nullable DENormalizedAIGenerationURL(NSString *baseURLString)
{
  if (baseURLString.length == 0) {
    return nil;
  }

  NSURL *baseURL = nil;
  if ([baseURLString containsString:@"://"]) {
    baseURL = DEURLFromStringRejectingInvalidCharacters(baseURLString);
  } else {
    NSURL *candidateURL = DEURLFromStringRejectingInvalidCharacters([@"http://" stringByAppendingString:baseURLString]);
    if (candidateURL == nil) {
      return nil;
    }
    NSString *const candidateHost = candidateURL.host;
    BOOL const candidateHostLooksLocal = candidateHost.length > 0 && DEHostLooksLocal(candidateHost);
    NSString *const scheme = candidateHostLooksLocal ? @"http://" : @"https://";
    baseURL = DEURLFromStringRejectingInvalidCharacters([scheme stringByAppendingString:baseURLString]);
  }

  if (!baseURL) {
    return nil;
  }

  if ([baseURL.host isEqualToString:@"localhost"]) {
    NSURLComponents *components = [NSURLComponents componentsWithURL:baseURL resolvingAgainstBaseURL:NO];
    components.host = @"127.0.0.1";
    baseURL = components.URL ?: baseURL;
  }

  if ([baseURL.scheme.lowercaseString isEqualToString:@"http"]) {
    NSString *const host = baseURL.host;
    if (host.length == 0 || !DEHostLooksLocal(host)) {
      return nil;
    }
  }

  return baseURL;
}

static NSString *_Nullable DECredentialForPaletteEntry(DEAIGenerationPaletteEntry *entry,
                                                       NSError *_Nullable *_Nullable error)
{
  NSString *const credentialIdentifier = entry.credentialIdentifier;
  if (credentialIdentifier.length == 0) {
    if (error != NULL) {
      *error = DEJavascriptAIGenerationRequestProviderFactoryError(
        -1,
        NSLocalizedString(@"Re-enter the API key for this provider in Settings > AI.",
                          @"AI request provider missing credential error"));
    }
    return nil;
  }

  NSString *const credential = [[DEAIGenerationCredentialStore sharedStore] credentialForIdentifier:credentialIdentifier
                                                                                              error:error];
  if (credential.length > 0) {
    return credential;
  }
  if (error != NULL && *error == nil) {
    *error = DEJavascriptAIGenerationRequestProviderFactoryError(
      -1,
      NSLocalizedString(@"Re-enter the API key for this provider in Settings > AI.",
                        @"AI request provider missing credential error"));
  }
  return nil;
}

@implementation DEJavascriptAIGenerationRequestProviderFactory

+ (nullable id<DECopilotRequestProvider>)requestProviderForTarget:(nullable DEAIGenerationRequestTarget *)target
                                                            error:(NSError *_Nullable *_Nullable)error
{
  if (!target) {
    if (error != NULL) {
      *error = DEJavascriptAIGenerationRequestProviderFactoryError(
        -1,
        NSLocalizedString(@"Set up AI in Settings and enable at least one model before generating JavaScript.",
                          @"AI request provider configuration error"));
    }
    return nil;
  }

  if (target.kind == DEAIGenerationRequestTargetKindStandalone) {
    // Standalone targets are served by injected providers. When none is
    // registered the registry returns nil + an error, and the target never
    // appears in the first place.
    return [[DEAIGenerationRequestTargetProviderRegistry sharedRegistry] requestProviderForTarget:target error:error];
  }

  DEAIGenerationSettings *const settings = [DEAIGenerationSettings sharedSettings];
  NSString *const entryID = target.entryID;
  if (entryID.length == 0) {
    if (error != NULL) {
      *error = DEJavascriptAIGenerationRequestProviderFactoryError(
        -1,
        NSLocalizedString(
          @"The selected AI model is no longer available. Choose another model from the JavaScript patch menu.",
          @"AI request provider missing entry error"));
    }
    return nil;
  }

  DEAIGenerationPaletteEntry *const entry = [settings paletteEntryWithID:entryID];
  if (!entry) {
    if (error != NULL) {
      *error = DEJavascriptAIGenerationRequestProviderFactoryError(
        -1,
        NSLocalizedString(
          @"The selected AI model is no longer available. Choose another model from the JavaScript patch menu.",
          @"AI request provider missing entry error"));
    }
    return nil;
  }

  if (target.model.length == 0) {
    if (error != NULL) {
      *error = DEJavascriptAIGenerationRequestProviderFactoryError(
        -1,
        NSLocalizedString(@"The selected AI target does not have a model yet. Enable a model in Settings > AI.",
                          @"AI request provider missing model error"));
    }
    return nil;
  }

  if ([target.providerID isEqualToString:DEAIGenerationProviderIdentifierOpenAI]) {
    NSString *const apiKey = DECredentialForPaletteEntry(entry, error);
    return apiKey.length > 0 ? [[DEOpenAICompatibleRequestProvider alloc] initWithAPIKey:apiKey model:target.model]
                             : nil;
  }

  if ([target.providerID isEqualToString:DEAIGenerationProviderIdentifierAnthropic]) {
    NSString *const apiKey = DECredentialForPaletteEntry(entry, error);
    return apiKey.length > 0 ? [[DEAnthropicRequestProvider alloc] initWithAPIKey:apiKey model:target.model] : nil;
  }

  if ([target.providerID isEqualToString:DEAIGenerationProviderIdentifierGoogle]) {
    NSString *const apiKey = DECredentialForPaletteEntry(entry, error);
    return apiKey.length > 0 ? [[DEGeminiRequestProvider alloc] initWithAPIKey:apiKey model:target.model] : nil;
  }

  if ([target.providerID isEqualToString:DEAIGenerationProviderIdentifierMuseSpark]) {
    NSString *const apiKey = DECredentialForPaletteEntry(entry, error);
    return apiKey.length > 0 ? [[DEMuseSparkRequestProvider alloc] initWithAPIKey:apiKey model:target.model] : nil;
  }

  if ([target.providerID isEqualToString:DEAIGenerationProviderIdentifierOpenAICompatibleLocal]) {
    NSURL *const baseURL = DENormalizedAIGenerationURL(entry.connectionOptions[DEAIGenerationConnectionOptionBaseURL]);
    if (baseURL) {
      return [[DEOpenAICompatibleRequestProvider alloc] initWithBaseURL:baseURL model:target.model];
    }
    if (error != NULL) {
      *error = DEJavascriptAIGenerationRequestProviderFactoryError(
        -1,
        NSLocalizedString(
          @"Enter a valid local model URL in Settings > AI before generating JavaScript. HTTP URLs are only supported for local hosts.",
          @"AI request provider missing local URL error"));
    }
    return nil;
  }

  if (error != NULL) {
    *error = DEJavascriptAIGenerationRequestProviderFactoryError(
      -1,
      NSLocalizedString(@"The selected AI provider is not supported yet.",
                        @"AI request provider unsupported provider error"));
  }
  return nil;
}

@end

NS_ASSUME_NONNULL_END
