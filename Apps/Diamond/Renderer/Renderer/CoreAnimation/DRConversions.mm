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

#import "DRConversions.h"

#import <EngineTypeAdapter/objc_interop.h>

CGPoint DRConvertPositionToCA(const diamond::engine::FloatVec3 &position,
                              const diamond::engine::FloatVec2 &anchor,
                              const CGSize &size,
                              const diamond::engine::FloatVec2 &parentSize,
                              const diamond::engine::FloatVec3 &pivot)
{
  const CGPoint alignOffset = {
    static_cast<CGFloat>(-size.width * (anchor.x - pivot.x)),
    static_cast<CGFloat>(-size.height * (anchor.y - pivot.y)),
  };
  const CGPoint finalPosition = {
    diamond::toCGFloat(parentSize.x * anchor.x + position.x + alignOffset.x),
    diamond::toCGFloat(parentSize.y * anchor.y + position.y + alignOffset.y),
  };
  return finalPosition;
};

CGPoint DRConvertPositionFromCA(
  const CGPoint &caPosition, const CGPoint &anchor, const CGSize &size, const CGSize &parentSize, const CGPoint &pivot)
{
  const CGPoint alignOffset = {
    -size.width * (anchor.x - pivot.x),
    -size.height * (anchor.y - pivot.y),
  };
  const CGPoint position = {
    caPosition.x - parentSize.width * anchor.x - alignOffset.x,
    caPosition.y - parentSize.height * anchor.y - alignOffset.y,
  };
  return position;
};
