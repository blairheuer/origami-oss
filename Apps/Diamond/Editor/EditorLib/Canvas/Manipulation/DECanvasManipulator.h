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

#ifndef DE_DECanvasManipulator_h
#define DE_DECanvasManipulator_h

#import <map>

#import <EditorLib/DELayerHandle.h>
#import <Model/DEIdentifier.h>

@class DECanvasGestureState;
@class DECanvasLayerUpdatedState;
@class DECanvasManipulationInfo;
@class DECanvasTooltipInfo;
@class DESnappingGuide;
@protocol DECanvasManipulationOperation;
@protocol DECanvasValues;

// This is the main entry point for performing a manipulation operation
@interface DECanvasManipulator : NSObject

+ (instancetype)newWithManipulationInfo:(DECanvasManipulationInfo *)info
                              operation:(id<DECanvasManipulationOperation>)operation
                                 handle:(DELayerHandle)handle
                                 values:(id<DECanvasValues>)values
                           staticGuides:(NSArray<DESnappingGuide *> *)staticGuides
                            canvasState:(DEIdentifier)canvasState
                      capHeightBaseline:(BOOL)capHeightBaseline
                              zoomScale:(CGFloat)zoomScale
                      deviceScreenScale:(CGFloat)screenScale;

// Main update trigger, should be called whenever the gesture updates
- (void)updateWithGestureState:(DECanvasGestureState *)state spaceDown:(BOOL)spaceDown;

// Outputs
@property (nonatomic, readonly, strong) DECanvasTooltipInfo *tooltipInfo;
@property (nonatomic, readonly, strong) NSArray<DECanvasLayerUpdatedState *> *currentState;
@property (nonatomic, readonly, assign) BOOL finishedManipulating;
@property (nonatomic, readonly, copy) NSArray<DESnappingGuide *> *alignedGuides;

@end

#endif // DE_DECanvasManipulator_h
