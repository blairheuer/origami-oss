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

#import "DESimpleRowView.h"

#import <DYDesktop/DYContainerView+Subclass.h>
#import <DYDesktop/DYImageButton.h>
#import <DYDesktop/DYTextField.h>
#import <DYDesktop/DYView.h>
#import <OrigamiStyles/NSColor+DEColors.h>
#import <Utils/DESafeAccess.h>
#import <Utils/DSetterDefines.h>

typedef NSString * (^DESimpleRowViewEndEditingFn)(NSString *);

@interface DESimpleRowView () <NSTextFieldDelegate>
@end

@implementation DESimpleRowView {
  DYView *_rootView;
  DYContainer *_root;
  DYContainer *_actionsContainer;
  DYNode *_titleFieldNode;
  DYNode *_actionButtonNode;
  DYImageButton *_actionButton;
  DESimpleRowViewEndEditingFn _endEditingFn;
  BOOL _mouseInside;
  BOOL _isEditing;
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
  _root.paddings = [DYEdgeInsets T:0 R:4 B:0 L:4];
  [self addSubview:_rootView];

  _titleField = [DYTextField new];
  _titleField.drawsBackground = NO;
  _titleField.bordered = NO;
  _titleField.editable = NO;
  _titleField.selectable = NO;
  _titleField.allowsEditingTextAttributes = NO;
  _titleField.allowsDefaultTighteningForTruncation = NO;
  _titleField.lineBreakMode = NSLineBreakByTruncatingTail;
  _titleField.font = [NSFont systemFontOfSize:NSFont.systemFontSize];
  [_titleField setWantsLayer:YES];
  _titleFieldNode = [DYNode newWithView:_titleField];
  _titleFieldNode.size = [DYSize W:DYDimension.Grow H:[DYDimension Fixed:16]];
  [_root addChild:_titleFieldNode];

  _actionsContainer = [DYContainer newWithView:[DYView new]];
  _actionsContainer.enable = NO;
  _actionsContainer.direction = DYContainerDirectionHorizontal;
  _actionsContainer.paddings = [DYEdgeInsets T:6 R:0 B:6 L:0];
  [_root addChild:_actionsContainer];

  [self prepareForReuse];
  self.mouseEventTrackingMode = DEViewTrackingModeActiveApp;
  self.wantsMouseMovedEvents = YES;

  return self;
}

- (void)layout
{
  [super layout];

  _root.size = [DYSize fromCGSize:self.bounds.size];
}

- (void)viewDidMoveToSuperview
{
  [super viewDidMoveToSuperview];
  [self _updateForSelectionState];
  [self setNeedsLayout];
}

- (void)prepareForReuse
{
  [super prepareForReuse];
  if (_actionButtonNode) {
    [_actionsContainer removeChild:_actionButtonNode];
    _actionButtonNode = nil;
    _actionButton = nil;
  }
  _action = nil;
  _actionIcon = nil;
  _showActionOnHover = YES;
  if ([self _shouldShowActionStack]) {
    _actionsContainer.enable = !(_showActionOnHover && !_mouseInside);
  } else {
    _actionsContainer.enable = NO;
  }
}

- (void)setBackgroundStyle:(NSBackgroundStyle)backgroundStyle
{
  NSTextFieldCell *cell = DESafeCastToClass(_titleField.cell, NSTextFieldCell);
  if (cell) {
    [cell setBackgroundStyle:backgroundStyle];
  }
}

- (void)setSelected:(BOOL)selected
{
  DSetterReturnIfSameValue(_selected, selected);
  _selected = selected;

  [self _updateForSelectionState];
}

- (void)_updateForSelectionState
{
  const BOOL inverted = self.selected;
  NSColor *controlColor = inverted ? [NSColor selectedControlTextColor] : [NSColor controlTextColor];
  _titleField.textColor = controlColor;
}

- (void)setBeingDragged:(BOOL)beingDragged
{
  DSetterReturnIfSameValue(_beingDragged, beingDragged);
  _beingDragged = beingDragged;
  if (_beingDragged) {
    _actionsContainer.enable = NO;
  } else {
    _actionsContainer.enable = !_showActionOnHover;
  }

  [self setNeedsLayout];
}

#pragma mark - Action

- (void)setShowActionOnHover:(BOOL)showActionOnHover
{
  DSetterReturnIfSameValue(_showActionOnHover, showActionOnHover);
  _showActionOnHover = showActionOnHover;
  _actionsContainer.enable = !_showActionOnHover;
}

- (void)setActionIcon:(NSImage *)actionIcon
{
  _actionIcon = actionIcon;
  if (_actionButtonNode) {
    [_actionsContainer removeChild:_actionButtonNode];
    _actionButtonNode = nil;
  }

  _actionButton = [[DYImageButton alloc] initWithImage:_actionIcon];
  [_actionButton.image setTemplate:YES];
  _actionButton.controlSize = NSControlSizeSmall;
  _actionButton.imageScaling = NSImageScaleProportionallyDown;
  _actionButton.bordered = NO;
  _actionButton.imagePosition = NSImageOnly;
  [_actionButton setTarget:self];
  [_actionButton setAction:@selector(actionClicked:)];
  _actionsContainer.enable = !_showActionOnHover;
  _actionButtonNode = [DYNode newWithView:_actionButton];
  [_actionsContainer addChild:_actionButtonNode];
  [self setNeedsLayout];
}

- (void)setAction:(DESimpleRowViewAction)action
{
  _action = [action copy];
}

- (void)actionClicked:(id)sender
{
  if (_action) {
    _action(self);
  }
}

- (BOOL)_shouldShowActionStack
{
  return _showActionOnHover && _actionsContainer.children.count > 0;
}

- (void)mouseEntered:(NSEvent *)event
{
  _mouseInside = YES;
  if ([self _shouldShowActionStack] && !_titleField.currentEditor) {
    _actionsContainer.enable = YES;
    [self setNeedsLayout];
  }
}

- (void)mouseExited:(NSEvent *)event
{
  _mouseInside = NO;
  if (_showActionOnHover) {
    _actionsContainer.enable = NO;
    [self setNeedsLayout];
  }
}

- (void)beginEditingTitleWithEndEditingCallback:(NSString * (^)(NSString *value))endEditing
{
  _isEditing = YES;
  _endEditingFn = [endEditing copy];
  _actionsContainer.enable = NO;
  _titleField.editable = YES;
  _titleField.selectable = YES;
  _titleField.delegate = self;
  [self setNeedsLayout];
  [_titleField.window makeFirstResponder:_titleField];
}

- (void)controlTextDidEndEditing:(NSNotification *)obj
{
  [self endEditing];
}

- (void)endEditing
{
  if (!_isEditing) {
    return;
  }

  if (_endEditingFn) {
    NSString *value = _endEditingFn(_titleField.stringValue);
    _titleField.stringValue = value;
    _endEditingFn = nil;
  }

  _titleField.editable = NO;
  _titleField.selectable = NO;
  _titleField.delegate = nil;
  _actionsContainer.enable = [self _shouldShowActionStack] && _mouseInside;
  [self setNeedsLayout];
}

@end
