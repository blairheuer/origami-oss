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

#ifndef DE_DECanvasLayerManipulationView_h
#define DE_DECanvasLayerManipulationView_h

#import <DEView/DEView.h>
#import <Model/DEIdentifier.h>
#import <Utils/DDefines.h>

@class DECanvasEditingLayerInfo;
@class DECanvasLayerModel;
@class DESnappingGuide;
@protocol DECanvasResponder;

// Responsible for rendering UI related to visual manipulation (handles, guides etc.)
D_FINAL_CLASS
@interface DECanvasLayerManipulationView : DEView

D_INIT_AND_NEW_UNAVAILABLE

// Canvas Responder
@property (nonatomic, weak) id<DECanvasResponder> canvasResponder;

// Canvas UI state
@property (nonatomic, assign) CGAffineTransform transformFromContent;

// Drag selection
@property (nonatomic, assign) CGRect dragSelectionRect;

// Selection + Visual Manipulation
@property (nonatomic, copy) NSArray<DECanvasLayerModel *> *selectedLayerModels;
@property (nonatomic, assign) DEIdentifier manipulatingLayerId;
@property (nonatomic, assign) BOOL draggingLayers;
@property (nonatomic, assign) BOOL editingText;
@property (nonatomic, assign) BOOL scrubbing;
@property (nonatomic, copy) NSDictionary<NSNumber *, DECanvasEditingLayerInfo *> *editingLayerInfo;
@property (nonatomic, assign) CGRect focusedParentLayerFrame;

// Guides
@property (nonatomic, copy) NSArray<DESnappingGuide *> *visibleGuides;

- (instancetype)initWithFrame:(NSRect)frameRect NS_DESIGNATED_INITIALIZER;
D_INIT_WITH_CODER_UNAVAILABLE

@end

#endif // DE_DECanvasLayerManipulationView_h
