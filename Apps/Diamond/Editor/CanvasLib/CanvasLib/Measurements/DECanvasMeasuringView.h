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

#ifndef DE_DECanvasMeasuringView_h
#define DE_DECanvasMeasuringView_h

#import <DEView/DEView.h>
#import <Model/DEIdentifier.h>
#import <Utils/DDefines.h>

@class DECanvasLayerModel;
@class DRRenderer;

/**
 This view can be added to a renderer and displays measurements from a selected layer to hovered layer
 If no layer is hovered we just show measurements from the selected layer to the artboard
 */
D_FINAL_CLASS
@interface DECanvasMeasuringView : DEView

D_INIT_AND_NEW_UNAVAILABLE
- (instancetype)initWithRenderer:(DRRenderer *)renderer NS_DESIGNATED_INITIALIZER;
D_INIT_WITH_CODER_AND_FRAME_UNAVAILABLE

// Inputs
@property (nonatomic, strong) DRRenderer *renderer;
@property (nonatomic, copy) NSArray<DECanvasLayerModel *> *selectedLayers;
@property (nonatomic, assign) DEIdentifier focusedParentLayer;
@property (nonatomic, assign) DEIdentifier hoveredLayer;
@property (nonatomic, assign) NSUInteger loopIndex;
/*
 If useCapHeightBaseline is true then the measured bounds will be different for text layers. Instead
 of the frame it will be measuring relative to the first line's cap height and bottom line's baseline.
 */
@property (nonatomic, assign) BOOL useCapHeightBaseline;
@property (nonatomic, assign) CGFloat zoomScale;

@end

#endif // DE_DECanvasMeasuringView_h
