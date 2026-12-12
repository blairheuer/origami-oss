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

#import <Foundation/Foundation.h>

#import <AIGenerationCore/DEAIGenerationRequestTargetProvider.h>
#import <AIGenerationCore/DECopilotRequestProvider.h>
#import <Utils/DDefines.h>

@class DEAIGenerationRequestTarget;

NS_ASSUME_NONNULL_BEGIN

/**
 A list of DEAIGenerationRequestTargetProvider instances.

 The registry is a plain container: it references no concrete provider and does no
 discovery of its own. Providers are added by the app at startup through the
 DEAIGenerationProviderInstaller seam. When none are added the registry stays
 empty and the feature degrades gracefully (no standalone targets, no provider for
 them).
 */
@interface DEAIGenerationRequestTargetProviderRegistry : NSObject

D_INIT_AND_NEW_UNAVAILABLE;

+ (instancetype)sharedRegistry;

/// Add a provider. Do no heavy work in the provider's `-init`; build expensive
/// resources on first request instead.
- (void)addRequestTargetProvider:(id<DEAIGenerationRequestTargetProvider>)provider;

/// Aggregated standalone targets contributed by all registered providers.
- (NSArray<DEAIGenerationRequestTarget *> *)standaloneRequestTargets;

/// First registered provider that can handle the target builds the executor.
/// Returns nil (and sets error if non-NULL) when no provider can handle it.
- (nullable id<DECopilotRequestProvider>)requestProviderForTarget:(DEAIGenerationRequestTarget *)target
                                                            error:(NSError *_Nullable *_Nullable)error;

@end

NS_ASSUME_NONNULL_END
