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

#import "DEInspectorPopupButton.h"

#import <algorithm>

#import <QuartzCore/QuartzCore.h>

#import <OrigamiStyles/NSColor+DEColors.h>
#import <Utils/DSetterDefines.h>
#import <ViewUtils/DEControlStateUtils.h>
#import <ViewUtils/DEGraphicsUtils.h>
#import <ViewUtils/NSView+BackingScaleFactor.h>

#import "DEHairlineBorderView.h"
#import "DEPopupArrowsView.h"

using namespace diamond;

@interface _DEInspectorPopupButton : NSPopUpButton
@property (nonatomic, readwrite, weak) DEInspectorPopupButton *parent;
@property (nonatomic, readwrite, copy) NSColor *textColor;
@end

@interface DEInspectorPopupButtonCell : NSPopUpButtonCell
@property (nonatomic, assign) BOOL showMixedTitle;
@property (nonatomic, assign) BOOL showUnsupportedTitle;
@end

@implementation DEInspectorPopupButtonCell

- (instancetype)initTextCell:(NSString *)stringValue pullsDown:(BOOL)pullDown
{
  self = [super initTextCell:stringValue pullsDown:pullDown];
  if (!self) {
    return nil;
  }
  /**
   NSPopUpButtonCell animates when you select a menu item. It uses an image of the stock control instead of
   asking the cell to draw into an image. -setBordered:NO disables this animation.
   */
  self.bordered = NO;
  return self;
}

- (BOOL)validateMenuItem:(NSMenuItem *)menuItem
{
  // If we are in a mixed state then make sure NONE of the menu items are shown as checked
  if (_showMixedTitle || _showUnsupportedTitle) {
    menuItem.state = NSControlStateValueOff;
    return YES;
  }
  return [super validateMenuItem:menuItem];
}

#pragma mark - NSButtonCell

- (NSRect)drawTitle:(NSAttributedString *)title withFrame:(CGRect)frame inView:(_DEInspectorPopupButton *)controlView
{
  if (_showMixedTitle) {
    NSString *multiple = NSLocalizedString(
      @"\u2026", @"The title of the popup button when it's showing multiple ports with different values");
    title = [[NSAttributedString alloc] initWithString:multiple
                                            attributes:[title attributesAtIndex:0 effectiveRange:nil]];
  } else if (_showUnsupportedTitle) {
    NSString *unsupported =
      NSLocalizedString(@"Unsupported", @"The title of the popup button when something is unsupported");
    title = [[NSAttributedString alloc] initWithString:unsupported
                                            attributes:[title attributesAtIndex:0 effectiveRange:nil]];
  }
  // The cell has no border, which causes the superclass to position the string in a dumb place, so we move it around.
  frame = CGRectOffset(frame, -2, -2);

  NSMutableAttributedString *mutableTitle = [title mutableCopy];
  [mutableTitle addAttributes:@{
    NSForegroundColorAttributeName : controlView.textColor,
    NSFontAttributeName : [NSFont systemFontOfSize:11 weight:NSFontWeightRegular],
  }
                        range:NSMakeRange(0, title.length)];
  return [super drawTitle:mutableTitle withFrame:frame inView:controlView];
}

- (NSRect)imageRectForBounds:(NSRect)rect
{
  // Magic numbers, we've moved the title b/c we have no border, so we have to move the (optional) image as well.
  return CGRectOffset([super imageRectForBounds:rect], -5, -1);
}

#pragma mark - NSMenuItemCell

- (void)drawBorderAndBackgroundWithFrame:(NSRect)cellFrame inView:(_DEInspectorPopupButton *)controlView
{
  controlView.highlighted = self.highlighted;
}

- (NSRect)focusRingMaskBoundsForFrame:(NSRect)cellFrame inView:(NSView *)controlView
{
  return controlView.bounds;
}

- (void)drawFocusRingMaskWithFrame:(NSRect)cellFrame inView:(NSView *)controlView
{
  [[NSBezierPath bezierPathWithRoundedRect:cellFrame xRadius:2 yRadius:2] fill];
}

@end

@implementation _DEInspectorPopupButton

+ (Class)cellClass
{
  return [DEInspectorPopupButtonCell class];
}

/**
 The ugly part, we call back up to the parent button from the cell so we can change the state of our background view.
 */
- (void)setHighlighted:(BOOL)highlighted
{
  super.highlighted = highlighted;
  _parent.highlighted = highlighted;
}

- (void)keyDown:(NSEvent *)event
{
  if (!self.enabled) {
    [super keyDown:event];
    return;
  }
  if ([[event charactersIgnoringModifiers] isEqualToString:@" "]) {
    [self performClick:self];
  } else {
    [self interpretKeyEvents:@[ event ]];
  }
}

- (void)cancelOperation:(id)sender
{
  [self.window makeFirstResponder:nil];
}

- (void)insertTab:(id)sender
{
  [self.window selectNextKeyView:self];
}

- (void)insertBacktab:(id)sender
{
  [self.window selectPreviousKeyView:self];
}

- (void)mouseDown:(NSEvent *)event
{
  // Make sure that we clear focus on any other inspector ports.
  [event.window makeFirstResponder:nil];

  [super mouseDown:event];
}

@end

/**
 We layer a popup button on a background view. If we draw a rounded rect using a bezier path in the cell, the corners
 are aliased slightly differently to using a DEHairlineBorderView (which uses a layer + cornerRadius). All our controls
 match b/c they use DEHairlineBorderView.
 */
@implementation DEInspectorPopupButton {
  DEHairlineBorderView *_background;
  _DEInspectorPopupButton *_popup;
  DEPopupArrowsView *_arrows;

  state_color_map _backgrondColors;
  state_color_map _borderColors;
  state_color_map _arrowColors;
}

- (instancetype)initWithFrame:(CGRect)frame
{
  self = [super initWithFrame:frame];
  if (!self) {
    return nil;
  }

  _background = [[DEHairlineBorderView alloc] initWithFrame:CGRectZero];
  _background.cornerRadius = 4;
  [self addSubview:_background];

  _popup = [[_DEInspectorPopupButton alloc] initWithFrame:CGRectZero pullsDown:NO];
  _popup.target = self;
  _popup.action = @selector(_onSelectionChange:);
  _popup.parent = self;
  [self addSubview:_popup];

  _arrows = [[DEPopupArrowsView alloc] initWithFrame:CGRectZero];
  [self addSubview:_arrows];

  [self setBackgroundColor:[NSColor dePopupButton] forState:DEControlStateNormal];
  [self setBackgroundColor:[NSColor dePopupButtonBorder] forState:DEControlStateHighlighted];

  [self setBorderColor:[NSColor dePopupButtonBorder] forState:DEControlStateNormal];

  [self setArrowsColor:[NSColor deTextPrimary] forState:DEControlStateNormal];

  _popup.textColor = [NSColor deTextPrimary];

  return self;
}

#pragma mark - Properties

- (void)setMixed:(BOOL)mixed
{
  DSetterReturnIfSameValue(_mixed, mixed);
  _mixed = mixed;

  [(DEInspectorPopupButtonCell *)_popup.cell setShowMixedTitle:mixed];
  [_popup setNeedsDisplay:YES];
}

- (void)setUnsupportedSelection:(BOOL)unsupportedSelection
{
  DSetterReturnIfSameValue(_unsupportedSelection, unsupportedSelection);
  _unsupportedSelection = unsupportedSelection;

  [(DEInspectorPopupButtonCell *)_popup.cell setShowUnsupportedTitle:unsupportedSelection];
  [_popup setNeedsDisplay:YES];
}

- (BOOL)wantsLayoutOnBackingScaleFactorChange
{
  return YES;
}

- (NSColor *)borderColorForState:(DEControlState)state
{
  return colorForState(_borderColors, state);
}

- (void)setBorderColor:(NSColor *)color forState:(DEControlState)state
{
  if (setColorForState(_borderColors, color, state)) {
    [self setNeedsDisplay:YES];
  }
}

- (NSColor *)backgroundColorForState:(DEControlState)state
{
  return colorForState(_backgrondColors, state);
}

- (void)setBackgroundColor:(NSColor *)color forState:(DEControlState)state
{
  if (setColorForState(_backgrondColors, color, state)) {
    [self setNeedsDisplay:YES];
  }
}

- (NSColor *)arrowsColorForState:(DEControlState)state
{
  return colorForState(_arrowColors, state);
}

- (void)setArrowsColor:(NSColor *)color forState:(DEControlState)state
{
  if (setColorForState(_arrowColors, color, state)) {
    [self setNeedsDisplay:YES];
  }
}

- (void)setTextColor:(NSColor *)textColor
{
  _popup.textColor = textColor;
  [_popup setNeedsDisplay:YES];
}

- (NSColor *)textColor
{
  return _popup.textColor;
}

- (void)setEnabled:(BOOL)enabled
{
  super.enabled = enabled;
  _popup.enabled = enabled;
  _arrows.hidden = !enabled;
}

- (NSView *)viewForKeyViewLoop
{
  return _popup;
}

#pragma mark - Layout & Display

- (const origami::ui::core::SizeConstraints)sizeConstraints
{
  return {.width = {44, INFINITY}, .height = 22};
}

- (void)layout
{
  [super layout];

  const CGRect bounds = self.bounds;

  _background.frame = bounds;
  _popup.frame = bounds;

  const CGFloat scale = self.de_backingScaleFactor;
  const CGSize arrowSize = [_arrows sizeThatFits:bounds.size];
  _arrows.frame = {.origin = {.x = CGRectGetMaxX(bounds) - (arrowSize.width + 6),
                              .y = roundToPixelGrid(CGRectGetMidY(bounds) - (arrowSize.height / 2), scale)},
                   .size = arrowSize};
}

- (void)updateLayer
{
  [super updateLayer];

  _background.backgroundColor = [self backgroundColorForState:self.state];
  _background.borderColor = [self borderColorForState:self.state];
  _arrows.strokeColor = [self arrowsColorForState:self.state];
}

#pragma mark - Misc

- (void)addItemWithTitle:(NSString *)title
{
  [_popup addItemWithTitle:title];
}

- (void)addItemsWithTitles:(NSArray<NSString *> *)itemTitles
{
  [_popup addItemsWithTitles:itemTitles];
}

- (void)addItemsWithTitlesAndTooltipIndex:(NSArray<NSString *> *)itemTitles
{
  [self addItemsWithTitles:itemTitles];
  for (int i = 0; i < _popup.itemArray.count; i++) {
    _popup.itemArray[i].toolTip = [NSString stringWithFormat:@"Index: %d", i];
  }
}

- (void)insertItemWithTitle:(NSString *)title atIndex:(NSInteger)index
{
  [_popup insertItemWithTitle:title atIndex:index];
}

- (void)removeItemWithTitle:(NSString *)title
{
  [_popup removeItemWithTitle:title];
}

- (void)removeItemAtIndex:(NSInteger)index
{
  [_popup removeItemAtIndex:index];
}

- (void)removeAllItems
{
  [_popup removeAllItems];
}

- (void)setMenu:(NSMenu *)menu
{
  _popup.menu = menu;
}

- (NSMenu *)menu
{
  return _popup.menu;
}

- (void)selectItem:(nullable NSMenuItem *)item
{
  [_popup selectItem:item];
}

- (void)selectItemAtIndex:(NSInteger)index
{
  [_popup selectItemAtIndex:index];
}

- (NSInteger)indexOfItemWithRepresentedObject:(nullable id)representedObject
{
  return [_popup indexOfItemWithRepresentedObject:representedObject];
}

- (NSInteger)selectedIndex
{
  return _popup.indexOfSelectedItem;
}

- (NSMenuItem *)selectedItem
{
  return _popup.selectedItem;
}

#pragma mark - Actions

- (void)_onSelectionChange:(NSPopUpButton *)sender
{
  [self sendActionsForControlEvent:DEControlEventValueChanged];
}

@end
