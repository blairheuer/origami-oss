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

#import <CoreGraphics/CoreGraphics.h>

#import <Common/DPlatformDefines.h>
#import <Utils/DDefines.h>
#import <diamond/foundation/types.h>

D_EXTERN CGPoint DRConvertPositionToCA(const diamond::engine::FloatVec3 &position,
                                       const diamond::engine::FloatVec2 &anchor,
                                       const CGSize &size,
                                       const diamond::engine::FloatVec2 &parentSize,
                                       const diamond::engine::FloatVec3 &pivot);

D_EXTERN CGPoint DRConvertPositionFromCA(
  const CGPoint &caPosition, const CGPoint &anchor, const CGSize &size, const CGSize &parentSize, const CGPoint &pivot);
