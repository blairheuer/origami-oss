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

#import "DECanvasLayerState.h"

#import <Model/DEValue.h>

@interface DECanvasLayerUpdatedState ()
+ (instancetype)updatedStateWithInitialState:(DECanvasLayerInitialState *)initial
                                boundingRect:(CGRect)boundingRectj
                                   transform:(CATransform3D)transform;
@end

@implementation DECanvasLayerInitialState

+ (instancetype)stateWithLayerModel:(DECanvasLayerModel *)model
                       boundingRect:(CGRect)boundingRect
                          transform:(CATransform3D)transform
                           position:(DEFloatVec3)position
                               size:(DEValue *)size
                           rotation:(DEFloatVec3)rotation
                             anchor:(DEFloatVec2)anchor
                              pivot:(DEFloatVec3)pivot
                              scale:(DEFloatVec3)scale
{
  DECanvasLayerInitialState *state = [[self alloc] init];
  if (!state) {
    return nil;
  }

  state->_model = model;
  state->_boundingRect = boundingRect;
  state->_transform = transform;
  state->_position = position;
  state->_size = [size copy];
  state->_rotation = rotation;
  state->_anchor = anchor;
  state->_pivot = pivot;
  state->_scale = scale;

  return state;
}

+ (instancetype)stateWithUnionBoundingRect:(CGRect)rect
{
  return [self stateWithLayerModel:nil
    boundingRect:rect
    transform:CATransform3DIdentity
    position:(DEFloatVec3) { }
    size:nil
    rotation:(DEFloatVec3) { }
    anchor:(DEFloatVec2) { }
    pivot:(DEFloatVec3) { }
    scale:diamond::engine::FloatVec3Ones];
}

#pragma mark - Mutations

- (DECanvasLayerUpdatedState *)stateWithBoundingRect:(CGRect)boundingRect
{
  return [DECanvasLayerUpdatedState updatedStateWithInitialState:self boundingRect:boundingRect transform:_transform];
}

- (DECanvasLayerUpdatedState *)stateWithTransform:(CATransform3D)transform
{
  return [DECanvasLayerUpdatedState updatedStateWithInitialState:self boundingRect:_boundingRect transform:transform];
}

@end

@implementation DECanvasLayerUpdatedState : NSObject

+ (instancetype)updatedStateWithInitialState:(DECanvasLayerInitialState *)initial
                                boundingRect:(CGRect)boundingRect
                                   transform:(CATransform3D)transform
{
  DECanvasLayerUpdatedState *state = [[self alloc] init];
  if (!state) {
    return nil;
  }

  state->_initialState = initial;
  state->_boundingRect = boundingRect;
  state->_transform = transform;

  return state;
}

- (DECanvasLayerUpdatedState *)stateWithBoundingRect:(CGRect)boundingRect
{
  return [self.class updatedStateWithInitialState:_initialState boundingRect:boundingRect transform:_transform];
}

- (DECanvasLayerUpdatedState *)stateWithManipulationConstraints:
  (const DEManipulationConstraints &)manipulationConstraints
{
  CGRect boundingRect = _boundingRect;
  CATransform3D transform = _transform;
  if (!manipulationConstraints.canModifyRotation) {
    transform = _initialState.transform;
  }
  if (!manipulationConstraints.canModifyOriginX) {
    boundingRect.origin.x = _initialState.boundingRect.origin.x;
  }
  if (!manipulationConstraints.canModifyOriginY) {
    boundingRect.origin.y = _initialState.boundingRect.origin.y;
  }
  return [self.class updatedStateWithInitialState:_initialState boundingRect:boundingRect transform:transform];
}

- (DECanvasLayerUpdatedState *)stateWithTransform:(CATransform3D)transform
{
  return [self.class updatedStateWithInitialState:_initialState boundingRect:_boundingRect transform:transform];
}

@end
