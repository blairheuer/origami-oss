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

#import <AIGenerationCore/DECopilotRequestProvider.h>

@class DEAIGenerationRequestTarget;

NS_ASSUME_NONNULL_BEGIN

/**
 Injection seam for "standalone" AI generation request targets that are not
 user-configured palette entries. This build registers none.

 Conformers are registered with DEAIGenerationRequestTargetProviderRegistry by the
 DEAIGenerationProviderInstaller seam at app startup. When none are registered the
 feature simply has no standalone targets, so it degrades gracefully without any
 compile-time gating.

 All methods are required (Diamond protocol convention).
 */
@protocol DEAIGenerationRequestTargetProvider <NSObject>

/// Standalone request targets this provider contributes (shown above palette
/// targets in the model picker). Most builds inject none.
- (NSArray<DEAIGenerationRequestTarget *> *)standaloneRequestTargets;

/// Whether this provider can build an executor for the given target.
- (BOOL)canHandleRequestTarget:(DEAIGenerationRequestTarget *)target;

/// Build the executor for a target this provider handles, or nil + error.
- (nullable id<DECopilotRequestProvider>)requestProviderForTarget:(DEAIGenerationRequestTarget *)target
                                                            error:(NSError *_Nullable *_Nullable)error;

@end

NS_ASSUME_NONNULL_END
