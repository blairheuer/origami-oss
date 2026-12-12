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

#import "DEJRowView.h"

#import <QuartzCore/QuartzCore.h>

#import "DEJNode.h"

static const CGFloat kButtonSize = 16.0;
static const CGFloat kButtonSpacing = 2.0;
static const CGFloat kButtonRightMargin = 0.0;

@interface DEJRowView ()
@property (nonatomic, strong) NSButton *addButton;
@property (nonatomic, strong) NSButton *deleteButton;
@property (nonatomic, strong) NSTrackingArea *trackingArea;
@property (nonatomic, strong) NSTimer *hoverTimer;
@property (nonatomic, assign) BOOL isHovering;
@end

/// Delay before showing buttons on hover (prevents flickering during scroll)
static const NSTimeInterval kHoverDelay = 0.1;

@implementation DEJRowView

#pragma mark - Initialization

- (instancetype)initWithFrame:(NSRect)frameRect
{
  if (self = [super initWithFrame:frameRect]) {
    [self setupButtons];
    _isHovering = NO;
  }
  return self;
}

#pragma mark - Setup

- (void)setupButtons
{
  // Add button (+)
  _addButton = [self createButtonWithSymbol:@"plus.circle.fill" action:@selector(addButtonClicked:)];
  _addButton.toolTip = @"Add item";
  [self addSubview:_addButton];

  // Delete button (-)
  _deleteButton = [self createButtonWithSymbol:@"minus.circle.fill" action:@selector(deleteButtonClicked:)];
  _deleteButton.toolTip = @"Delete item";
  [self addSubview:_deleteButton];

  // Initially hidden
  _addButton.alphaValue = 0.0;
  _deleteButton.alphaValue = 0.0;

  // Ensure buttons are on top and receive clicks
  _addButton.wantsLayer = YES;
  _deleteButton.wantsLayer = YES;
}

- (NSButton *)createButtonWithSymbol:(NSString *)symbolName action:(SEL)action
{
  NSButton *button = [[NSButton alloc] initWithFrame:NSMakeRect(0, 0, kButtonSize, kButtonSize)];
  button.bezelStyle = NSBezelStyleInline;
  button.bordered = NO;
  button.target = self;
  button.action = action;

  // Use SF Symbol
  NSImage *image = [NSImage imageWithSystemSymbolName:symbolName accessibilityDescription:nil];
  if (image) {
    NSImageSymbolConfiguration *config = [NSImageSymbolConfiguration configurationWithPointSize:12
                                                                                         weight:NSFontWeightRegular];
    button.image = [image imageWithSymbolConfiguration:config];
    button.imagePosition = NSImageOnly;
    button.contentTintColor = [NSColor secondaryLabelColor];
  }

  return button;
}

#pragma mark - Layout

- (void)layout
{
  [super layout];

  CGFloat rowHeight = NSHeight(self.bounds);
  CGFloat buttonY = (rowHeight - kButtonSize) / 2.0;

  // Get the Key column width from the outline view
  // The buttons should be positioned at the right side of the Key column
  CGFloat keyColumnWidth = 200.0; // Default fallback

  // Find the outline view and get the actual Key column width
  NSOutlineView *outlineView = [self _findOutlineView];
  if (outlineView != nil) {
    NSTableColumn *keyColumn = outlineView.outlineTableColumn;
    if (keyColumn != nil) {
      keyColumnWidth = keyColumn.width;
    }
  }

  // Position buttons at the right edge of the Key column (tight to edge like Xcode)
  CGFloat deleteX = keyColumnWidth - kButtonRightMargin - kButtonSize;
  CGFloat addX = deleteX - kButtonSpacing - kButtonSize;

  _addButton.frame = NSMakeRect(addX, buttonY, kButtonSize, kButtonSize);
  _deleteButton.frame = NSMakeRect(deleteX, buttonY, kButtonSize, kButtonSize);
}

- (NSOutlineView *)_findOutlineView
{
  // Walk up the view hierarchy to find the outline view
  NSView *view = self.superview;
  while (view != nil) {
    if ([view isKindOfClass:[NSOutlineView class]]) {
      return (NSOutlineView *)view;
    }
    view = view.superview;
  }
  return nil;
}

// Override hitTest to ensure buttons receive mouse events even if positioned over cell views
- (NSView *)hitTest:(NSPoint)point
{
  // Convert point to local coordinates
  NSPoint localPoint = [self convertPoint:point fromView:self.superview];

  // Check if point is in add button (only when visible)
  if (_addButton.alphaValue > 0 && NSPointInRect(localPoint, _addButton.frame)) {
    return _addButton;
  }

  // Check if point is in delete button (only when visible)
  if (_deleteButton.alphaValue > 0 && NSPointInRect(localPoint, _deleteButton.frame)) {
    return _deleteButton;
  }

  return [super hitTest:point];
}

- (void)updateTrackingAreas
{
  [super updateTrackingAreas];

  if (_trackingArea) {
    [self removeTrackingArea:_trackingArea];
  }

  _trackingArea = [[NSTrackingArea alloc] initWithRect:self.bounds
                                               options:(NSTrackingMouseEnteredAndExited | NSTrackingActiveInKeyWindow)
                                                 owner:self
                                              userInfo:nil];
  [self addTrackingArea:_trackingArea];
}

#pragma mark - Mouse Tracking

- (void)mouseEntered:(NSEvent *)event
{
  // Don't show buttons in read-only mode
  if (self.readOnly) {
    return;
  }

  _isHovering = YES;

  // Notify delegate for global hover coordination
  if ([_delegate respondsToSelector:@selector(rowViewDidBeginHover:)]) {
    [_delegate rowViewDidBeginHover:self];
  }

  // Cancel any existing timer
  [_hoverTimer invalidate];

  // Start a new timer to show buttons after delay (prevents flickering during scroll)
  _hoverTimer = [NSTimer scheduledTimerWithTimeInterval:kHoverDelay
                                                 target:self
                                               selector:@selector(showButtonsAfterDelay)
                                               userInfo:nil
                                                repeats:NO];
}

- (void)mouseExited:(NSEvent *)event
{
  _isHovering = NO;

  // Notify delegate for global hover coordination
  if ([_delegate respondsToSelector:@selector(rowViewDidEndHover:)]) {
    [_delegate rowViewDidEndHover:self];
  }

  // Cancel any pending show timer
  [_hoverTimer invalidate];
  _hoverTimer = nil;

  // Hide buttons immediately
  [self animateButtonsVisible:NO];
}

- (void)showButtonsAfterDelay
{
  _hoverTimer = nil;

  // Only show if still hovering (mouse hasn't left)
  if (_isHovering && !self.readOnly) {
    [self animateButtonsVisible:YES];
  }
}

#pragma mark - Programmatic Button Control

- (void)showButtonsImmediately
{
  // Cancel any pending timer
  [_hoverTimer invalidate];
  _hoverTimer = nil;

  _addButton.alphaValue = 1.0;
  _deleteButton.alphaValue = 1.0;
}

- (void)hideButtonsImmediately
{
  // Cancel any pending timer
  [_hoverTimer invalidate];
  _hoverTimer = nil;

  _addButton.alphaValue = 0.0;
  _deleteButton.alphaValue = 0.0;
}

- (void)animateButtonsVisible:(BOOL)visible
{
  CGFloat targetAlpha = visible ? 1.0 : 0.0;

  [NSAnimationContext runAnimationGroup:^(NSAnimationContext *context) {
    context.duration = 0.15;
    context.timingFunction = [CAMediaTimingFunction functionWithName:kCAMediaTimingFunctionEaseInEaseOut];
    self.addButton.animator.alphaValue = targetAlpha;
    self.deleteButton.animator.alphaValue = targetAlpha;
  }];
}

#pragma mark - Button Actions

- (void)addButtonClicked:(id)sender
{
  DEJNode *node = _node;
  if (node != nil && [_delegate respondsToSelector:@selector(rowViewDidClickAdd:)]) {
    [_delegate rowViewDidClickAdd:node];
  }
}

- (void)deleteButtonClicked:(id)sender
{
  DEJNode *node = _node;
  if (node != nil && [_delegate respondsToSelector:@selector(rowViewDidClickDelete:)]) {
    [_delegate rowViewDidClickDelete:node];
  }
}

#pragma mark - View Reuse

- (void)prepareForReuse
{
  [super prepareForReuse];

  // Cancel any pending hover timer
  [_hoverTimer invalidate];
  _hoverTimer = nil;

  _node = nil;
  _isHovering = NO;
  _isSearchMatch = NO;
  _isCurrentSearchMatch = NO;
  _readOnly = NO;
  _addButton.alphaValue = 0.0;
  _deleteButton.alphaValue = 0.0;
}

#pragma mark - Drawing

- (void)drawBackgroundInRect:(NSRect)dirtyRect
{
  // Draw search highlight background (before selection)
  if (_isCurrentSearchMatch) {
    // Use systemOrangeColor for current match - adapts to light/dark mode
    [[[NSColor systemOrangeColor] colorWithAlphaComponent:0.4] setFill];
    NSRectFill(dirtyRect);
  } else if (_isSearchMatch) {
    // Use systemYellowColor for other matches - adapts to light/dark mode
    [[[NSColor systemYellowColor] colorWithAlphaComponent:0.3] setFill];
    NSRectFill(dirtyRect);
  } else {
    [super drawBackgroundInRect:dirtyRect];
  }
}

- (void)drawSelectionInRect:(NSRect)dirtyRect
{
  if (self.isSelected) {
    [[NSColor selectedContentBackgroundColor] setFill];
    NSRectFill(dirtyRect);
  }
}

@end
