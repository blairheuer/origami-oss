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

@class DEAIGenerationRequestTargetProviderRegistry;

NS_ASSUME_NONNULL_BEGIN

/**
 Stable seam that populates the AI generation request-target registry.

 This is an interface only. This build links the no-op default implementation
 (AIGenerationInstallerDefault), which registers no providers; AI providers are
 configured by the user in Settings with their own API keys.

 The app calls `installIntoRegistry:` once at startup.
 */
@interface DEAIGenerationProviderInstaller : NSObject

+ (void)installIntoRegistry:(DEAIGenerationRequestTargetProviderRegistry *)registry;

@end

NS_ASSUME_NONNULL_END
