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
#import <ViewUtils/DEOutlineRowView.h>
#import <ViewUtils/DEOutlineView.h>

D_EXTERN NSString *const kDEComponentRowFocusTitleContext;

@class DEComponent;
@class DEEditorFocus;
@class DELayerListComponentView;

@protocol DELayerListComponentRowViewDelegate <NSObject>

@property (nonatomic, readonly) DEEditorFocus *currentFocus;

@end

@interface DELayerListComponentRowView : DEOutlineRowView

@property (nonatomic, weak) id<DELayerListComponentRowViewDelegate> delegate;

@end

@protocol DELayerListComponentViewDelegate <NSObject>

@property (nonatomic, strong) NSString *searchQuery;

- (void)layerListComponentView:(DELayerListComponentView *)layerView
                didChangeTitle:(NSString *)newTitle
                      forLayer:(DEIdentifier)layerIdentifier;

- (CGFloat)backingScaleFactor;

@end

@interface DELayerListComponentView : DEView <DEOutlineRowViewSubview>

D_INIT_AND_NEW_UNAVAILABLE
D_INIT_WITH_CODER_UNAVAILABLE

- (instancetype)initWithFrame:(NSRect)frameRect NS_DESIGNATED_INITIALIZER;

- (void)beginEditingTitle:(id)sender;

- (BOOL)shouldEnterPatchGroupBasedOnMouseLocation:(NSPoint)point;

@property (nonatomic, weak) id<DELayerListComponentViewDelegate> delegate;

/**
 @abstract The document component to display.
 */
@property (nonatomic, copy) DEComponent *component;

//! @abstract If this layer view presents a popover, set this to YES so it can maintain its state (visibility of icons) for the lifecycle of the popover.
@property (nonatomic, assign) BOOL presentingPopover;

/// Number of instances for the component.
@property (nonatomic, assign) NSUInteger instanceCount;

@end
