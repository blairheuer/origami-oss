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

#import <optional>

#import <DEView/DEView.h>
#import <Model/DEIdentifier.h>
#import <Utils/DDefines.h>
#import <ViewUtils/DEOutlineRowView.h>
#import <ViewUtils/DEOutlineView.h>

D_EXTERN NSString *const kDELayerRowFocusTitleContext;

@class DEFlattenedLayerHierarchyLayer;

@class DEEditorFocus;
@class DELayerListLayerView;
@class DESystemLookup;

@protocol DELayerListLayerRowViewDelegate <NSObject>

@property (nonatomic, readonly) DEEditorFocus *currentFocus;

@end

@interface DELayerListLayerRowView : DEOutlineRowView

@property (nonatomic, weak) id<DELayerListLayerRowViewDelegate> delegate;

@end

typedef NS_ENUM(NSUInteger, DELayerListNextEditAction) {
  DELayerListNextEditActionStop,
  DELayerListNextEditActionEditForward,
  DELayerListNextEditActionEditBackward,
};

@protocol DELayerListLayerViewDelegate <NSObject>

@property (nonatomic, strong) NSString *searchQuery;

- (void)layerListLayerView:(DELayerListLayerView *)layerView
            didChangeTitle:(NSString *)newTitle
                  forLayer:(DEIdentifier)layerIdentifier
            nextEditAction:(DELayerListNextEditAction)nextEditAction;

- (void)layerListLayerView:(DELayerListLayerView *)layerView
              didSetLocked:(BOOL)locked
                  forLayer:(DEIdentifier)layerIdentifier;
- (void)layerListLayerView:(DELayerListLayerView *)layerView
             didSetEnabled:(BOOL)enabled
                  forLayer:(DEIdentifier)layerIdentifier;
- (void)layerListLayerViewDidClickTouchMenu:(DELayerListLayerView *)layerView
                                   forLayer:(DEIdentifier)layerIdentifier
                       touchMenuButtonFrame:(CGRect)touchMenuButtonFrame;

- (DESystemLookup *)systemLookup;

- (CGFloat)backingScaleFactor;

- (BOOL)isCurrentContainerExternalComponent;

@end

@interface DELayerListLayerView : DEView <DEOutlineRowViewSubview>

D_INIT_AND_NEW_UNAVAILABLE
D_INIT_WITH_CODER_UNAVAILABLE

- (instancetype)initWithFrame:(NSRect)frameRect NS_DESIGNATED_INITIALIZER;

- (void)beginEditingTitle:(id)sender;

- (void)setLayerInteractionToolbarHiddenForDragAndDrop:(BOOL)hidden;

/// Tell the list layer view to update the icon visibility based on whether the
/// mouse should be seen as outside the view. Due to an issue with mouseExited:
/// not always pairing with mouseEntered: we let the controller handle this as
/// it has a timer to detect issues here.
- (void)updateIconVisibilityForMouseInside:(BOOL)inside;

- (BOOL)shouldEnterPatchGroupBasedOnMouseLocation:(NSPoint)point;

@property (nonatomic, weak) id<DELayerListLayerViewDelegate> delegate;

/**
 @abstract The flattened layer to display.
 @discussion Setting this clears the component.
*/
@property (nonatomic, copy) DEFlattenedLayerHierarchyLayer *flattenedLayer;

@property (nonatomic, assign) BOOL layerEnabled;

//! @abstract If this layer view presents a popover, set this to YES so it can maintain its state (visibility of icons) for the lifecycle of the popover.
@property (nonatomic, assign) BOOL presentingPopover;

/// The percent of time in this container spent on this layer.
@property (nonatomic, assign) std::optional<CGFloat> evaluationPercent;

/// The loop count of the layer.
@property (nonatomic, assign) NSUInteger layerLoopCount;

@end
