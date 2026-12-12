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

#import "DECanvasStatePositionManager.h"

#import <Model/DECanvasStateModel.h>
#import <Model/DEComposition.h>
#import <Model/DEPatchEditorData.h>
#import <Model/DEPatchModel.h>
#import <folly/container/F14Map.h>

using namespace diamond::editor::canvas;

@implementation DECanvasStatePositionManager {
  StatePositions _positionsByStateID;
}

- (void)readInitialStatePositionsFromComposition:(DEComposition *)composition
{
  for (DECanvasStateModel *model in composition.canvasStates) {
    DEIdentifier canvasStateID = model.stateID;
    auto it = _positionsByStateID.find(canvasStateID);
    if (it == _positionsByStateID.end()) {
      _positionsByStateID.emplace(canvasStateID, model.absolutePosition);
    }
  }
}

- (void)setPosition:(const CGPoint &)position forState:(DEIdentifier)identifier
{
  auto it = _positionsByStateID.find(identifier);
  if (it == _positionsByStateID.end()) {
    _positionsByStateID.emplace(identifier, position);
  } else {
    it->second = position;
  }
}

- (std::optional<CGPoint>)positionForState:(DEIdentifier)identifier
{
  auto it = _positionsByStateID.find(identifier);
  if (it != _positionsByStateID.end()) {
    return it->second.value;
  }
  return std::nullopt;
}

- (const StatePositions &)positions
{
  return _positionsByStateID;
}

- (void)removePositionForState:(DEIdentifier)identifier
{
  _positionsByStateID.erase(identifier);
}

- (void)reset
{
  _positionsByStateID.clear();
}

@end
