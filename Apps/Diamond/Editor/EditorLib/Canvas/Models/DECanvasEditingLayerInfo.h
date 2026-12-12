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

#ifndef DE_DECanvasEditingLayerInfo_h
#define DE_DECanvasEditingLayerInfo_h

#import <Foundation/Foundation.h>
#import <QuartzCore/QuartzCore.h>

#import <EditorLib/DELayerHandle.h>
#import <Model/DEValueType.h>

@class DREditingLayerInfo;

// We want to keep DRBoundingRectInfo model to be pretty generic as part of the renderer
// so this model object is created from that, but provides more specific information for the editor
@interface DECanvasEditingLayerInfo : NSObject

+ (instancetype)infoWithRendererBoundingRectInfo:(DREditingLayerInfo *)info
                            transformFromContent:(CGAffineTransform)transformFromContent;

// The bounding rect as if the layer was unrotated and not scaled
@property (nonatomic, readonly, assign) CGRect normalizedBoundingRect;

// With the transformFromContent applied
@property (nonatomic, readonly, assign) CGRect transformedNormalizedBoundingRect;

// Bounding rect that fits the rotated rect (if rotated). If not rotated OR scaled this will be the same as normalizedBoundingRect
@property (nonatomic, readonly, assign) CGRect boundingRect;

// With the transformFromContent applied
@property (nonatomic, readonly, assign) CGRect transformedBoundingRect;

/*
 If this is a textLayer the textBoundingRect includes the rect from the cap height to the baseline
 of the text. Otherwise, this is just the same as boundingRect
 */
@property (nonatomic, readonly, assign) CGRect textBoundingRect;

@property (nonatomic, readonly, assign) DEFloatVec3 position;
@property (nonatomic, readonly, assign) DEFloatVec2 size;
@property (nonatomic, readonly, assign) DEFloatVec3 rotation;
@property (nonatomic, readonly) CGFloat zRotationInRadians;
@property (nonatomic, readonly, assign) DEFloatVec2 anchor;
@property (nonatomic, readonly, assign) DEFloatVec3 pivot;
@property (nonatomic, readonly, assign) DEFloatVec3 scale;
@property (nonatomic, readonly, assign) CGRect parentBoundingRect;
@property (nonatomic, readonly, assign) CATransform3D layerTransform;

// This point will be transformed to be correct and include rotation
- (CGPoint)boundingRectPositionForHandle:(DELayerHandle)handle rect:(CGRect)rect;

// Mutation to quickly update the transform without having to re-query the renderer
- (instancetype)infoWithTransform:(CGAffineTransform)transform;

@end

#endif // DE_DECanvasEditingLayerInfo_h
