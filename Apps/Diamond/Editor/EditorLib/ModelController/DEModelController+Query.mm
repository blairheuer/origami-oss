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

#import "DEModelController+Query.h"

#import <Model/DECanvasStateModel.h>
#import <Model/DEComponentAndValues+Utils.h>
#import <Model/DEComposition.h>
#import <Model/DEPatchModel+Utils.h>

@implementation DEModelController (Query)

- (CGPoint)suggestedPositionOfNewArtboard
{
  CGRect allStatesRect = CGRectNull;

  DEComposition *const composition = self.composition;
  for (DECanvasStateModel *state in composition.canvasStates) {
    CGSize stateSize = [state canvasArtboardSizeWithDevice:self.device];
    if (state.isComponent && !state.hasSizeOverride) {
      NSString *const prototype = [composition findContainer:state.patchID].prototype;
      if (prototype.length > 0) {
        DEComponent *const component = [composition documentComponentWithPrototype:prototype];
        stateSize = [component estimatedComponentSizeWithStaticValues:_portValuesManager.staticPortValues];
      }
    }
    const CGRect stateRect = {
      .origin = state.absolutePosition,
      .size = stateSize,
    };
    allStatesRect = CGRectUnion(allStatesRect, stateRect);
  }

  if (CGRectIsNull(allStatesRect)) {
    return CGPointZero;
  }

  const CGSize offset = [DEModelController offsetForNewArtboard];
  return CGPointMake(CGRectGetMaxX(allStatesRect) + offset.width, CGRectGetMinY(allStatesRect) + offset.height);
}

+ (CGSize)offsetForNewArtboard
{
  return CGSizeMake(120, 0);
}

@end
