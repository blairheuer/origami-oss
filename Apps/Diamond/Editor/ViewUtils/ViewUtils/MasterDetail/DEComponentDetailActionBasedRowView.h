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

#import <DYDesktop/DYTextField.h>
#import <DYDesktop/DYView.h>
#import <Utils/DDefines.h>
#import <ViewUtils/DEComponentDetailAction.h>
#import <ViewUtils/DEOutlineRowView.h>

NS_ASSUME_NONNULL_BEGIN

@class DEComponentDetailRowActionButton;
@protocol DEComponentDetailActionBasedRowViewDelegate;

/**
 Shared super class of the rows in the component collection view.
 This view can be configured with a stack of actions that appear on hover of the row
 */
@interface DEComponentDetailActionBasedRowView : DYView <DEOutlineRowViewSubview>

D_INIT_AND_NEW_UNAVAILABLE
D_INIT_WITH_CODER_UNAVAILABLE

- (instancetype)initWithFrame:(CGRect)frame NS_DESIGNATED_INITIALIZER;

@property (nonatomic, copy) DEComponentDetailAction *action;
// Called on right-click
@property (nonatomic, copy) DEComponentDetailAction *altAction;

@property (nonatomic, weak) id<DEComponentDetailActionBasedRowViewDelegate> delegate;

/**
 This can be configured by subclasses for rendering the content. This text field is set up in layout
 so that when actions are visible the text may be truncated.
 */
@property (nonatomic, readonly, strong) DYTextField *titleField;
@property (nonatomic, readonly, strong) NSView<DYAutoSizableView> *leadingIconView;
@property (nonatomic, readonly, assign) CGFloat leadingIconViewTrailingMargin;
@property (nonatomic, readonly, strong) DEComponentDetailRowActionButton *actionButton;

/**
 Override this to get a chance to configure the title field font/styling
 */
- (void)configureTitleField:(BOOL)selected;
- (void)configureLeadingIcon:(BOOL)selected;

@end

@protocol DEComponentDetailActionBasedRowViewDelegate <NSObject>

- (void)rowView:(DEComponentDetailActionBasedRowView *)view invokedAction:(DEComponentDetailAction *)action;

@end

NS_ASSUME_NONNULL_END
