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

#import "DEAIGenerationRequestTargetProviderRegistry.h"

#import <AIGenerationProviderLib/DEAIGenerationRequestTarget.h>

NS_ASSUME_NONNULL_BEGIN

static NSString *const kDEAIGenerationRequestTargetProviderRegistryErrorDomain =
  @"DEAIGenerationRequestTargetProviderRegistryErrorDomain";

@implementation DEAIGenerationRequestTargetProviderRegistry {
  NSMutableArray<id<DEAIGenerationRequestTargetProvider>> *_providers;
}

+ (instancetype)sharedRegistry
{
  static DEAIGenerationRequestTargetProviderRegistry *sharedRegistry;
  static dispatch_once_t onceToken;
  dispatch_once(&onceToken, ^{
    sharedRegistry = [[self alloc] _init];
  });
  return sharedRegistry;
}

- (instancetype)_init
{
  self = [super init];
  if (!self) {
    return nil;
  }
  _providers = [NSMutableArray new];
  return self;
}

- (void)addRequestTargetProvider:(id<DEAIGenerationRequestTargetProvider>)provider
{
  @synchronized(self) {
    [_providers addObject:provider];
  }
}

- (NSArray<id<DEAIGenerationRequestTargetProvider>> *)_providersCopy
{
  @synchronized(self) {
    return [_providers copy];
  }
}

- (NSArray<DEAIGenerationRequestTarget *> *)standaloneRequestTargets
{
  NSMutableArray<DEAIGenerationRequestTarget *> *targets = [NSMutableArray new];
  for (id<DEAIGenerationRequestTargetProvider> provider in [self _providersCopy]) {
    [targets addObjectsFromArray:[provider standaloneRequestTargets]];
  }
  return [targets copy];
}

- (nullable id<DECopilotRequestProvider>)requestProviderForTarget:(DEAIGenerationRequestTarget *)target
                                                            error:(NSError *_Nullable *_Nullable)error
{
  for (id<DEAIGenerationRequestTargetProvider> provider in [self _providersCopy]) {
    if ([provider canHandleRequestTarget:target]) {
      return [provider requestProviderForTarget:target error:error];
    }
  }

  if (error != NULL) {
    *error =
      [NSError errorWithDomain:kDEAIGenerationRequestTargetProviderRegistryErrorDomain
                          code:-1
                      userInfo:@{
                        NSLocalizedDescriptionKey : NSLocalizedString(@"The selected AI provider is not available.",
                                                                      @"AI request target provider unavailable error"),
                      }];
  }
  return nil;
}

@end

NS_ASSUME_NONNULL_END
