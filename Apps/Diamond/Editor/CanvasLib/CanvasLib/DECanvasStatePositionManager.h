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

#ifndef DE_DECanvasStatePositionManager_h
#define DE_DECanvasStatePositionManager_h

#import <optional>

#import <CoreGraphics/CoreGraphics.h>
#import <Foundation/Foundation.h>

#import <Model/DEIdentifier.h>
#import <Utils/DDefines.h>
#import <folly/container/F14Map.h>

@class DEComposition;

namespace diamond::editor::canvas {
/**
   We need to wrap CGPoint so we can use the "==" operator
   on StatePositions.
   */
struct StatePosition {
  StatePosition(const CGPoint &v)
    : value(v)
  {
  }

  StatePosition(CGPoint &&v)
    : value(std::move(v))
  {
  }

  CGPoint value;
  bool operator==(const StatePosition &other) const
  {
    return CGPointEqualToPoint(value, other.value);
  }
};
using StatePositions = folly::F14FastMap<DEIdentifier, StatePosition>;
} // namespace diamond::editor::canvas

/**
 Artboards have a position, we store those values here in memory.
 The values are persisted by writing to -[DEPatch editorData].

 The goal is to read-write to DECanvasStatePositionManager instead
 of always updating -[DEPatch editorData] (and therefore taking tons of
 time serializing and passing patches to the engine) during
 user-interaction like moving an artboard.
 */
D_FINAL_CLASS
@interface DECanvasStatePositionManager : NSObject

/**
 The positions of artboards live in the composition. So we read the
 initial values from there.
 */
- (void)readInitialStatePositionsFromComposition:(DEComposition *)composition;

- (void)setPosition:(const CGPoint &)position forState:(DEIdentifier)identifier;

- (std::optional<CGPoint>)positionForState:(DEIdentifier)identifier;

- (const diamond::editor::canvas::StatePositions &)positions;

- (void)removePositionForState:(DEIdentifier)identifier;

- (void)reset;

@end

#endif // DE_DECanvasStatePositionManager_h
