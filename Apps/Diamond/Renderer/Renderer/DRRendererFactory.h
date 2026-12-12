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

#import <Utils/DDefines.h>

NS_ASSUME_NONNULL_BEGIN

@class DREvaluator;
@class DRRenderer;

D_FINAL_CLASS
@interface DRRendererFactory : NSObject

D_INIT_AND_NEW_UNAVAILABLE

/// Creates a DRRenderer of the given class and calls completion block with it when finished.
+ (void)createRendererOfClass:(Class)c
                withEvaluator:(DREvaluator *)evaluator
                   completion:(void (^)(DRRenderer *_Nullable renderer))completionBlock;

/// The renderer backend to use for newly created renderers. Centralizes selection so all
/// call sites stay consistent. Pass the result to createRendererOfClass:withEvaluator:completion:.
+ (Class)preferredRendererClass;

@end

NS_ASSUME_NONNULL_END
