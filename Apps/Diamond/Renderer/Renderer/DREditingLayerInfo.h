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
#import <QuartzCore/QuartzCore.h>

#import <diamond/foundation/types.h>

// Provides information about the layer that can be used to visually manipulate it or
// show a bounding rect in an editor that's attached to this renderer
@interface DREditingLayerInfo : NSObject

+ (instancetype)infoWithBoundingRectInRoot:(CGRect)boundingRectInRoot
           untransformedBoundingRectInRoot:(CGRect)untransformedBoundingRectInRoot
                  parentBoundingRectInRoot:(CGRect)parentBoundingRectInRoot
                    textBoundingRectInRoot:(CGRect)textBoundingRectInRoot
                        transformsFromRoot:(CATransform3D)transformsFromRoot
                                  position:(diamond::engine::FloatVec3)position
                               anchorPoint:(diamond::engine::FloatVec2)anchorPoint
                                pivotPoint:(diamond::engine::FloatVec3)pivotPoint
                                  rotation:(diamond::engine::FloatVec3)rotation
                                     scale:(diamond::engine::FloatVec3)scale;

/// All the transforms to go from the identity in the root to the current layer
@property (nonatomic, readonly, assign) CATransform3D transformsFromRoot;
/// The bounding rect, with transformations applied, in the coordinate system of the root
@property (nonatomic, readonly, assign) CGRect boundingRectInRoot;
/// The bounding rect, without transformations applied, in the coordinate system of the root
@property (nonatomic, readonly, assign) CGRect untransformedBoundingRectInRoot;
/// The bounding rect, with transformations applied, in the coordinate system of the root
@property (nonatomic, readonly, assign) CGRect parentBoundingRectInRoot;
/**
 The cap height and baseline bounding rect, with transformations applied, in the coordinate system of the root.
 If this is not a text layer, it just holds the same value as boundingRectInRoot
 */
@property (nonatomic, readonly, assign) CGRect textBoundingRectInRoot;
/// Origami's computed position
@property (nonatomic, readonly, assign) diamond::engine::FloatVec3 position;
/// Origami's anchor point for this layer, that is, the point inside the layer that serves as the origin for position
@property (nonatomic, readonly, assign) diamond::engine::FloatVec2 anchorPoint;
/// The pivot point used for transformations like rotation (translates to CALayer.anchorPoint)
@property (nonatomic, readonly, assign) diamond::engine::FloatVec3 pivotPoint;
@property (nonatomic, readonly, assign) diamond::engine::FloatVec3 rotation;
@property (nonatomic, readonly, assign) diamond::engine::FloatVec3 scale;

@end
