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

#ifndef DE_DECanvasView_h
#define DE_DECanvasView_h

#import <Model/DEIdentifier.h>
#import <Utils/DDefines.h>
#import <ViewUtils/DEZoomingPanView.h>
#import <folly/container/F14Map.h>

@class DECanvasControlsView;
@class DECanvasLayerManipulationView;
@class DECanvasStateManipulationView;
@class DECanvasStateModel;
@class DECanvasStateRenderersView;
@class DECanvasStateTitlesView;
@class DRRenderer;
@protocol DECanvasViewDelegate;

/*
 * Canvas View contains the multiple canvases and the canvasNode, which is used for all of them
 * There are individual rendererViews within
 */

@interface DECanvasView : DEZoomingPanView

D_INIT_AND_NEW_UNAVAILABLE
D_INIT_WITH_CODER_UNAVAILABLE

// Whether canvas is enabled. Short circuits work when disabled.
@property (nonatomic, readwrite, assign) BOOL enabled;

// UI Layers
@property (nonatomic, readonly, strong) DECanvasControlsView *canvasControlsView;
@property (nonatomic, readonly, strong) DECanvasLayerManipulationView *canvasLayerManipulationView;
@property (nonatomic, readonly, strong) DECanvasStateManipulationView *canvasStateManipulationView;
@property (nonatomic, readonly, strong) DECanvasStateTitlesView *canvasStateTitlesView;
@property (nonatomic, readonly, strong) DECanvasStateRenderersView *canvasStateRenderersView;

@property (nonatomic, readonly, strong) DEView *scrollDocumentView;

@property (nonatomic, strong) DECanvasStateModel *state;

@property (nonatomic, weak) id<DECanvasViewDelegate> delegate;

@property (nonatomic, assign) CGFloat magnification;
@property (nonatomic, readonly, assign) CGFloat currentZoomLevel;

@property (nonatomic, readwrite, assign) BOOL invertedZoomDirection;

- (void)setStateFrames:(const folly::F14FastMap<DEIdentifier, CGRect> &)stateFrames;

// Outputs
- (DRRenderer *)rendererForStateID:(DEIdentifier)stateID;

- (instancetype)initWithFrame:(NSRect)frame NS_DESIGNATED_INITIALIZER;

/**
 Pauses/Resumes all renderers within canvas components.
 */
@property (nonatomic, assign) BOOL paused;

- (void)invalidateViewTransform;
- (void)centerAndFitCanvas;
- (void)offsetScrollPosition:(CGPoint)offset;
- (void)recalculateOverlayCanvasStateFrames;

@end

@protocol DECanvasViewDelegate <NSObject>

- (void)canvasView:(DECanvasView *)canvasView mouseDownInEmptyArea:(NSGestureRecognizer *)gesture;

- (void)canvasView:(DECanvasView *)canvasView changedScrollBounds:(CGRect)bounds;

- (void)canvasView:(DECanvasView *)canvasView recalculatedTransformFromContent:(CGAffineTransform)transform;

- (void)canvasViewDidResignFirstResponder:(DECanvasView *)canvasView;

- (CGRect)boundingRectFromSelectedPatches;

@property (nullable, nonatomic, readonly) DRRenderer *activeRenderer;

@end

#endif // DE_DECanvasView_h
