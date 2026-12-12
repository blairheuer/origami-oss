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

#ifndef DE_DECanvasLayerState_h
#define DE_DECanvasLayerState_h

#import <CoreGraphics/CoreGraphics.h>
#import <QuartzCore/QuartzCore.h>

#import <CanvasLib/DECanvasManipulationOperation.h>
#import <Model/DEIdentifier.h>
#import <Model/DETypeInfo.h>

@class DECanvasLayerModel;
@class DECanvasLayerUpdatedState;

/**
 This class represents the initial state captured at the beginning of a manipulation.
 The bounding rect and the transform may change. This changes are applied against a baseline,
 captured in the initialState property
*/
@interface DECanvasLayerInitialState : NSObject

+ (instancetype)stateWithLayerModel:(DECanvasLayerModel *)model
                       boundingRect:(CGRect)boundingRect
                          transform:(CATransform3D)transform
                           position:(DEFloatVec3)position
                               size:(DEValue *)size
                           rotation:(DEFloatVec3)rotation
                             anchor:(DEFloatVec2)anchor
                              pivot:(DEFloatVec3)pivot
                              scale:(DEFloatVec3)scale;

// Special case for when we're dragging multiple layers, we just transform to the union rect and then offset each layer
// by the diff between the original and new union rects
+ (instancetype)stateWithUnionBoundingRect:(CGRect)rect;

@property (nonatomic, readonly, strong) DECanvasLayerModel *model;
@property (nonatomic, readonly, assign) CGRect boundingRect;
@property (nonatomic, readonly, assign) CATransform3D transform;
@property (nonatomic, readonly, assign) DEFloatVec3 position;
@property (nonatomic, readonly, copy) DEValue *size;
@property (nonatomic, readonly, assign) DEFloatVec3 rotation;
@property (nonatomic, readonly, assign) DEFloatVec2 anchor;
@property (nonatomic, readonly, assign) DEFloatVec3 pivot;
@property (nonatomic, readonly, assign) DEFloatVec3 scale;

#pragma mark - Mutations
- (DECanvasLayerUpdatedState *)stateWithBoundingRect:(CGRect)boundingRect;
- (DECanvasLayerUpdatedState *)stateWithTransform:(CATransform3D)transform;

@end

/**
 This class represents the changes that can happen during a manipulation. Namely,
 the bounding rect and the transform may change. This changes are applied against a baseline,
 captured in the initialState property
 */
@interface DECanvasLayerUpdatedState : NSObject

@property (nonatomic, readonly, copy) DECanvasLayerInitialState *initialState;
@property (nonatomic, readonly, assign) CGRect boundingRect;
@property (nonatomic, readonly, assign) CATransform3D transform;

- (instancetype)stateWithBoundingRect:(CGRect)boundingRect;
- (instancetype)stateWithManipulationConstraints:(const DEManipulationConstraints &)manipulationConstraints;
- (instancetype)stateWithTransform:(CATransform3D)transform;
@end

#endif // DE_DECanvasLayerState_h
