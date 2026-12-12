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

#include <memory>

#import <Foundation/Foundation.h>

#import <Utils/DDefines.h>
#import <diamond/foundation/render_state.h>

NS_ASSUME_NONNULL_BEGIN

/// A copy of the layers an evaluator renders at one engine frame: what the Viewer draws, with every layout, loop and
/// component already resolved. Immutable.
D_FINAL_CLASS
@interface DERenderStateSnapshot : NSObject

D_INIT_AND_NEW_UNAVAILABLE

- (instancetype)initWithRenderState:(std::shared_ptr<const diamond::engine::RenderState>)renderState
                        frameNumber:(int64_t)frameNumber NS_DESIGNATED_INITIALIZER;

- (const diamond::engine::RenderState &)renderState;

@property (nonatomic, readonly, assign) int64_t frameNumber;

@end

NS_ASSUME_NONNULL_END
