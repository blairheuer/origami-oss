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

#import "DEComponentDetailActionBasedRowView.h"

#import <DYDesktop/DYContainerView+Subclass.h>
#import <DYDesktop/DYTextField.h>
#import <DYDesktop/DYView.h>
#import <OrigamiStyles/NSColor+DEColors.h>
#import <Utils/DESafeAccess.h>
#import <Utils/DSetterDefines.h>
#import <ViewUtils/DEComponentDetailRowActionButton.h>

@implementation DEComponentDetailActionBasedRowView {
  DYView *_rootView;
  DYContainer *_root;
  DYNode *_leadingIconViewNode;
  DYNode *_titleFieldNode;
  DYNode *_actionButtonNode;
}

@synthesize selected = _selected;
@synthesize beingDragged = _beingDragged;

- (instancetype)initWithFrame:(CGRect)frame
{
  self = [super initWithFrame:frame];
  if (!self) {
    return nil;
  }

  _rootView = [DYView new];
  _root = [DYContainer newWithView:_rootView];
  _root.direction = DYContainerDirectionHorizontal;
  _root.alignment = DYAlignmentCenter;
  _root.horizontalSpacing = [DYSpacing Fixed:0];
  _root.paddings = [DYEdgeInsets Left:4];
  [self addSubview:_rootView];

  if (self.leadingIconView) {
    _leadingIconViewNode = [DYNode newWithView:self.leadingIconView];
    _leadingIconViewNode.margins = [DYEdgeInsets T:2 R:self.leadingIconViewTrailingMargin B:0 L:0];
    _leadingIconViewNode.size = [DYSize W:DYDimension.Auto H:DYDimension.Auto];
    [_root addChild:_leadingIconViewNode];
  }

  _titleField = [DYTextField new];
  _titleField.drawsBackground = NO;
  _titleField.bordered = NO;
  _titleField.editable = NO;
  _titleField.selectable = NO;
  _titleField.allowsEditingTextAttributes = NO;
  _titleField.allowsDefaultTighteningForTruncation = NO;
  _titleField.lineBreakMode = NSLineBreakByTruncatingTail;
  [_titleField setWantsLayer:YES];
  _titleFieldNode = [DYNode newWithView:_titleField];
  _titleFieldNode.size = [DYSize W:DYDimension.Grow H:[DYDimension Fixed:16]];
  [_root addChild:_titleFieldNode];

  // Allow subclasses a chance to configure the title field style
  [self configureTitleField:NO];

  self.mouseEventTrackingMode = DEViewTrackingModeActiveApp;
  self.wantsMouseMovedEvents = YES;

  return self;
}

- (void)layout
{
  [super layout];
  _rootView.frame = self.bounds;
  _root.size = [DYSize fromCGSize:self.bounds.size];
  [_root layoutIfNeeded];
}

- (void)viewDidMoveToSuperview
{
  [super viewDidMoveToSuperview];
  [self _updateForSelectionState];
  [self setNeedsLayout];
}

- (CGFloat)leadingIconViewTrailingMargin
{
  return 4;
}

- (void)prepareForReuse
{
  [super prepareForReuse];
  if (_actionButtonNode) {
    _actionButtonNode.enable = NO;
  }
  self.delegate = nil;
}

- (void)mouseEntered:(NSEvent *)event
{
  if (_action.showOnlyOnHover && _actionButtonNode) {
    _actionButtonNode.enable = YES;
    [self setNeedsLayout];
  }
}

- (void)mouseExited:(NSEvent *)event
{
  if (_action.showOnlyOnHover && _actionButtonNode) {
    _actionButtonNode.enable = NO;
    [self setNeedsLayout];
  }
}

- (void)setAction:(DEComponentDetailAction *)action
{
  DSetterReturnIfEqualPointers_DOES_NOT_CHECK_OBJECT_EQUALITY_AND_SHOULD_RARELY_BE_USED(_action, action);

  _action = action;

  _actionButton = [[DEComponentDetailRowActionButton alloc] initWithAction:action];
  _actionButton.target = self;
  _actionButton.action = @selector(actionInvoked:);
  _actionButtonNode = [DYNode newWithView:_actionButton];
  _actionButtonNode.size = [DYSize W:[DYDimension Fixed:12] H:DYDimension.Auto];
  _actionButtonNode.enable = !action.showOnlyOnHover;

  [_root addChild:_actionButtonNode];

  [self setNeedsLayout];
}

- (void)setAltAction:(DEComponentDetailAction *)altAction
{
  DSetterReturnIfEqualPointers_DOES_NOT_CHECK_OBJECT_EQUALITY_AND_SHOULD_RARELY_BE_USED(_altAction, altAction);

  _altAction = altAction;
}

- (void)actionInvoked:(DEComponentDetailRowActionButton *)sender
{
  [_delegate rowView:self invokedAction:sender.actionItem];
}

- (void)setBackgroundStyle:(NSBackgroundStyle)backgroundStyle
{
  NSTextFieldCell *cell = DESafeCastToClass(_titleField.cell, NSTextFieldCell);
  if (cell) {
    [cell setBackgroundStyle:backgroundStyle];
  }
}

- (void)configureTitleField:(BOOL)selected
{
}

- (void)configureLeadingIcon:(BOOL)selected
{
}

- (void)setSelected:(BOOL)selected
{
  DSetterReturnIfSameValue(_selected, selected);
  _selected = selected;

  [self _updateForSelectionState];
}

- (void)_updateForSelectionState
{
  [self configureTitleField:_selected];
  [self configureLeadingIcon:_selected];
}

@end
