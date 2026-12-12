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

#ifndef DE_DECanvasLayerMeasurementController_h
#define DE_DECanvasLayerMeasurementController_h

#import <Cocoa/Cocoa.h>
#import <Model/DEIdentifier.h>
#import <Utils/DDefines.h>

@class DECanvasLayerModel;
@class DRRenderer;

D_FINAL_CLASS
@interface DECanvasLayerMeasurementController : NSObject

D_INIT_AND_NEW_UNAVAILABLE

/**
 Whether the measurement view should be displayed for the current event

 @param event The current event.
 @return YES or NO depending on if the view should be shown
 */
+ (BOOL)shouldShowMeasurementsWithEvent:(NSEvent *)event;

- (instancetype)initWithRenderer:(DRRenderer *)renderer NS_DESIGNATED_INITIALIZER;

// These hooks allow the controller to setup/tear down views
- (void)beginMeasuringWithCapHeightBaseline:(BOOL)capHeightBaseline;
- (void)endMeasuring;

// Main update method which should be called as the hover/zoom changes
- (void)updateMeasuringWithRenderer:(DRRenderer *)renderer
                selectedLayerModels:(NSArray<DECanvasLayerModel *> *)selectedLayers
                 focusedParentLayer:(DEIdentifier)focusedParentLayer
                       hoveredLayer:(DEIdentifier)hoveredLayer
                          zoomScale:(CGFloat)zoomScale
                          loopIndex:(NSUInteger)loopIndex;

// Forces the measure to update in case the layers have updated properties.
- (void)forceUpdate;

// Update method that can be called when the focus has changed
- (void)updateMeasuringAfterFocusChange:(NSArray<DECanvasLayerModel *> *)selectedLayers;

@end

#endif // DE_DECanvasLayerMeasurementController_h
