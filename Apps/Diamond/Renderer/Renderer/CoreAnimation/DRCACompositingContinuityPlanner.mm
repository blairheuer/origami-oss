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

#import "DRCACompositingContinuityPlanner.h"

NS_ASSUME_NONNULL_BEGIN

/// Groups are composited without blend-mode pass-through in the open-source build.
@implementation DRCACompositingContinuityPlanner

+ (BOOL)shouldUseContinuityForHierarchy:(const diamond::engine::RenderLayerHierarchy &)hierarchy
                            renderState:(const diamond::engine::IRenderLayerGetter &)renderState
                         isRenderedRoot:(BOOL)isRenderedRoot
{
  return NO;
}

@end

NS_ASSUME_NONNULL_END
