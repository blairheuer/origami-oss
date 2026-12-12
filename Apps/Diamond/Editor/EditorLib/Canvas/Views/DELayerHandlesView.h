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

#ifndef DE_DELayerHandlesView_h
#define DE_DELayerHandlesView_h

#import <Foundation/Foundation.h>

#import <DEView/DEView.h>
#import <DYLayout/DYLayout.h>
#import <EditorLib/DELayerHandle.h>
#import <Model/DEIdentifier.h>
#import <Utils/DDefines.h>

@class DECanvasEditingLayerInfo;

@protocol DELayerHandlesViewDelegate;

@interface DELayerHandlesView : DEView <DYAutoSizableView>

D_INIT_AND_NEW_UNAVAILABLE
D_INIT_WITH_CODER_UNAVAILABLE

/// Defaults to fbeCanvasLayerBorderColor, can be changed dynamically
@property (nonatomic, strong) NSColor *borderColor;

/// Will call with NO for useInteractionHandle. Use other constructor to specify.
- (instancetype)initWithFrame:(NSRect)frameRect;

/// Whether to use the interaction handle for the right middle. Otherwise a normal handle.
- (instancetype)initWithFrame:(NSRect)frameRect
         useInteractionHandle:(BOOL)useInteractionHandle NS_DESIGNATED_INITIALIZER;

/// Identifier for what these handles are on, either a layer or a canvas state.
@property (nonatomic, assign) DEIdentifier layerOrStateID;

@property (nonatomic, weak) id<DELayerHandlesViewDelegate> delegate;

@property (nonatomic, copy) DECanvasEditingLayerInfo *boundingRectInfo;
@property (nonatomic, assign) CGFloat zoomLevel;

// We use these properties to show or hide handles or change our selection border
@property (nonatomic, assign) BOOL active;
@property (nonatomic, assign) BOOL beingDragged;
@property (nonatomic, assign) BOOL editingText;
@property (nonatomic, assign) BOOL widthSizable;
@property (nonatomic, assign) BOOL heightSizable;
/// Hides the border while dragging. Use if the thing you are dragging and the handles
/// are hard to keep in sync.
@property (nonatomic, assign) BOOL hideOnDrag;

// The current handle being interacted with. We need this for guide calculations
@property (nonatomic, readonly, assign) DELayerHandle interactiveHandle;
@end

@protocol DELayerHandlesViewDelegate

- (void)handlesView:(DELayerHandlesView *)handlesView resize:(CGRect)rect gesture:(NSGestureRecognizer *)gesture;

- (void)handlesView:(DELayerHandlesView *)handlesView rotate:(CGFloat)rotation gesture:(NSGestureRecognizer *)gesture;

- (void)handlesView:(DELayerHandlesView *)handlesView addInteractionClicked:(NSClickGestureRecognizer *)gesture;

- (BOOL)handlesView:(DELayerHandlesView *)handlesView shouldDisplayHandle:(DELayerHandle)handle;

- (BOOL)handlesView:(DELayerHandlesView *)handlesView shouldEnableAction:(DELayerHandleAction)action;

@end

#endif // DE_DELayerHandlesView_h
