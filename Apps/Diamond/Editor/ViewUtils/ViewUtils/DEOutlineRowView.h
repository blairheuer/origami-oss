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

#import <Cocoa/Cocoa.h>
#import <Utils/DDefines.h>
#import <ViewUtils/DEOutlineView.h>

NS_ASSUME_NONNULL_BEGIN

/**
 This allows subviews of a layer list table row to be notified when the background style changes, allowing the view
 to update text/control color or redraw accordingly
 */
@protocol DEOutlineRowViewSubview <NSObject>

// We don't actually need to call this - it gets called automatically as long as we are a subview of NSTableRowView
- (void)setBackgroundStyle:(NSBackgroundStyle)backgroundStyle;

//! @abstract Whether or not this row should draw as if it were being selected (inverted).
@property (nonatomic, assign) BOOL selected;

//! @abstract Whether or not this row should draw as if it were being dragged (inverted).
@property (nonatomic, assign) BOOL beingDragged;

@end

extern CGPathRef
DEBezierPathForRoundedCornersInRectForRowSelectionState(const CGRect &rect,
                                                        const BOOL previousRowSelected,
                                                        const BOOL nextRowSelected,
                                                        const CGFloat cornerRadius) CF_RETURNS_RETAINED;

@interface DEOutlineRowView : NSTableRowView <DEOutlineViewDraggableRowView>

D_INIT_AND_NEW_UNAVAILABLE
D_INIT_WITH_CODER_UNAVAILABLE

- (instancetype)initWithFrame:(NSRect)frameRect NS_DESIGNATED_INITIALIZER;

//! @abstract The first column view of this row view.
- (NSView<DEOutlineRowViewSubview> *)rowView;

@end

NS_ASSUME_NONNULL_END
