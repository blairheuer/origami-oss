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

#ifndef DE_DECanvasLayerValues_h
#define DE_DECanvasLayerValues_h

#import <Model/DETypeInfo.h>

NS_ASSUME_NONNULL_BEGIN

@class DECanvasLayerUpdatedState;
@class DECanvasSnapResult;

@interface DECanvasLayerValues : NSObject

+ (instancetype)layerValuesForState:(DECanvasLayerUpdatedState *)state
                         snapResult:(DECanvasSnapResult *)lastSnapResult
                        screenScale:(CGFloat)screenScale
               shouldRoundPositionX:(BOOL)shouldRoundPositionX
               shouldRoundPositionY:(BOOL)shouldRoundPositionY
               shouldRoundSizeWidth:(BOOL)shouldRoundSizeWidth
              shouldRoundSizeHeight:(BOOL)shouldRoundSizeHeight
          rotationRoundingPrecision:(CGFloat)rotationRoundingPrecision;

#pragma mark - Outputs
@property (nonatomic, readonly, assign) DEFloatVec3 position;
@property (nonatomic, readonly, assign) BOOL positionChanged;

@property (nonatomic, readonly, strong) DEValue *size;
@property (nonatomic, readonly, assign) BOOL sizeChanged;

@property (nonatomic, readonly, assign) DEFloatVec3 rotation;
@property (nonatomic, readonly, assign) BOOL rotationChanged;

@end

NS_ASSUME_NONNULL_END

#endif // DE_DECanvasLayerValues_h
