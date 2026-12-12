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

#import "DEInspectorTextField.h"
#import "DEInspectorTextField+Subclass.h"

#import <QuartzCore/QuartzCore.h>

#import <OrigamiStyles/NSColor+DEColors.h>
#import <Utils/DESafeAccess.h>
#import <Utils/DSetterDefines.h>
#import <ViewUtils/NSTextField+DEAdditions.h>

#import "DEHairlineBorderView.h"
#import "DEPopupArrowsView.h"

static const CGFloat kDEInspectorTextFieldPrefixPadding = 4.;

@interface _DEInspectorTextFieldCell : NSTextFieldCell
@property (nonatomic, assign) CGFloat widthAdjustment;
@property (nonatomic, assign) CGFloat xOffset;
@end

@implementation _DEInspectorTextFieldCell

#pragma mark - Layout & Display

- (NSRect)titleRectForBounds:(NSRect)rect
{
  return NSMakeRect(rect.origin.x + _xOffset, rect.origin.y, rect.size.width, rect.size.height);
}

- (void)editWithFrame:(NSRect)rect
               inView:(NSView *)controlView
               editor:(NSText *)textObj
             delegate:(id)delegate
                event:(NSEvent *)event
{
  auto newRect = NSMakeRect(rect.origin.x + _xOffset, rect.origin.y, rect.size.width, rect.size.height);
  [super editWithFrame:newRect inView:controlView editor:textObj delegate:delegate event:event];
}

- (void)selectWithFrame:(NSRect)rect
                 inView:(NSView *)controlView
                 editor:(NSText *)textObj
               delegate:(id)delegate
                  start:(NSInteger)selStart
                 length:(NSInteger)selLength
{
  auto newRect = NSMakeRect(rect.origin.x + _xOffset, rect.origin.y, rect.size.width, rect.size.height);
  [super selectWithFrame:newRect inView:controlView editor:textObj delegate:delegate start:selStart length:selLength];
}

- (void)drawInteriorWithFrame:(NSRect)rect inView:(NSView *)controlView
{
  auto newRect = NSMakeRect(rect.origin.x + _xOffset, rect.origin.y, rect.size.width, rect.size.height);
  [super drawInteriorWithFrame:newRect inView:controlView];
}

- (NSRect)drawingRectForBounds:(NSRect)bounds
{
  CGRect titleRect = [super drawingRectForBounds:bounds];
  titleRect.size.width += _widthAdjustment;
  return titleRect;
}

@end

@protocol _DEInspectorTextFieldContainer
- (void)onTextFieldBecomeFirstResponder:(NSTextField *)field;
- (void)onTextFieldResignFirstResponder:(NSTextField *)field;
- (void)onTextChanged:(NSTextField *)field;
- (BOOL)handleCommandWithSelector:(SEL)selector;
@end

@interface _DEInspectorTextField : NSTextField
@property (nonatomic, weak) id<_DEInspectorTextFieldContainer> container;
@property (nonatomic, assign) CGFloat widthAdjustment;
@property (nonatomic, assign) CGFloat xOffset;
@property (nonatomic, assign) BOOL selectAllOnFocus;
@end

@implementation _DEInspectorTextField : NSTextField

+ (Class)cellClass
{
  return [_DEInspectorTextFieldCell class];
}

- (void)textDidChange:(NSNotification *)notification
{
  [_container onTextChanged:self];
  [super textDidChange:notification];
}

#pragma mark - Properties

- (void)setWidthAdjustment:(CGFloat)widthAdjustment
{
  _DEInspectorTextFieldCell *myCell = DESafeCastToClass(self.cell, _DEInspectorTextFieldCell);
  myCell.widthAdjustment = widthAdjustment;
}

- (CGFloat)widthAdjustment
{
  _DEInspectorTextFieldCell *myCell = DESafeCastToClass(self.cell, _DEInspectorTextFieldCell);
  return myCell.widthAdjustment;
}

- (void)setXOffset:(CGFloat)xOffset
{
  _DEInspectorTextFieldCell *myCell = DESafeCastToClass(self.cell, _DEInspectorTextFieldCell);
  myCell.xOffset = xOffset;
}

- (CGFloat)xOffset
{
  _DEInspectorTextFieldCell *myCell = DESafeCastToClass(self.cell, _DEInspectorTextFieldCell);
  return myCell.xOffset;
}

#pragma mark - Start All Selected

- (void)mouseDown:(NSEvent *)event
{
  [super mouseDown:event];

  if (_selectAllOnFocus) {
    if (NSTextView *textField = DESafeCastToClass(self.currentEditor, NSTextView)) {
      [textField selectAll:self];
    }
  }
}

#pragma mark - Focus Ring

- (void)drawFocusRingMask
{
  [[NSBezierPath bezierPathWithRoundedRect:self.focusRingMaskBounds xRadius:2 yRadius:2] fill];
}

static const CGPoint offset = {.x = 3, .y = 4};

- (NSRect)focusRingMaskBounds
{
  return CGRectInset(self.bounds, -offset.x, -offset.y);
}

#pragma mark - First Responder

- (BOOL)becomeFirstResponder
{
  if (![super becomeFirstResponder]) {
    return NO;
  }

  [_container onTextFieldBecomeFirstResponder:self];

  [self _syncTextColorToInsertionPointColor];

  return YES;
}

- (void)setTextColor:(NSColor *)textColor
{
  [super setTextColor:textColor];

  [self _syncTextColorToInsertionPointColor];
}

- (void)_syncTextColorToInsertionPointColor
{
  // Avoid a weird bug where the insertion pointer is hidden because it is a color that is
  // not visible on the background by syncing it with the text color if we are editing.
  if (NSTextView *textField = DESafeCastToClass(self.currentEditor, NSTextView)) {
    [textField setInsertionPointColor:self.textColor];
  }
}

- (void)textDidEndEditing:(NSNotification *)notification
{
  if ([[self window] makeFirstResponder:nil]) {
    [_container onTextFieldResignFirstResponder:self];
  }
  [super textDidEndEditing:notification];
}

- (BOOL)textView:(NSTextView *)aTextView doCommandBySelector:(SEL)selector
{
  if ([_container handleCommandWithSelector:selector]) {
    return YES;
  }
  return [self.delegate control:self textView:aTextView doCommandBySelector:selector];
}

@end

@interface DEInspectorTextField () <_DEInspectorTextFieldContainer>
@end

@implementation DEInspectorTextField {
  DEHairlineBorderView *_background;
  _DEInspectorTextField *_valueField;
  NSTextField *_unitsField;
  NSTextField *_prefixField;
  NSClickGestureRecognizer *_unitsClickRecognizer;
  NSClickGestureRecognizer *_prefixClickRecognizer;
  NSClickGestureRecognizer *_arrowsClickRecognizer;
  DEPopupArrowsView *_arrows;
  void (^_onUnitsClick)(DEInspectorTextField *);
  void (^_onArrowsClick)(DEInspectorTextField *);
}

- (instancetype)initWithFrame:(CGRect)frame
{
  self = [super initWithFrame:frame];
  if (!self) {
    return nil;
  }

  _background = [[DEHairlineBorderView alloc] initWithFrame:CGRectZero];
  _background.backgroundColor = [NSColor deTextFieldBackground];
  [self addSubview:_background];

  _valueField = [[_DEInspectorTextField alloc] initWithFrame:CGRectZero];
  _valueField.stringValue = @"";
  _valueField.container = self;
  _valueField.font = [NSFont systemFontOfSize:11 weight:NSFontWeightRegular];
  _valueField.textColor = [NSColor deTextPrimary];
  _valueField.bordered = NO;
  _valueField.drawsBackground = NO;
  _valueField.lineBreakMode = NSLineBreakByTruncatingTail;
  _valueField.maximumNumberOfLines = 1;
  _valueField.selectAllOnFocus = YES;
  [self addSubview:_valueField];

  _unitsField = [[NSTextField alloc] initWithFrame:CGRectZero];
  _unitsField.stringValue = @"";
  _unitsField.font = [NSFont systemFontOfSize:11 weight:NSFontWeightRegular];
  _unitsField.textColor = [NSColor deTextFieldPrefixAndUnits];
  _unitsField.editable = NO;
  _unitsField.selectable = NO;
  _unitsField.bordered = NO;
  _unitsField.drawsBackground = NO;
  _unitsField.lineBreakMode = NSLineBreakByTruncatingMiddle;
  _unitsField.maximumNumberOfLines = 1;
  [self addSubview:_unitsField];

  _prefixField = [[NSTextField alloc] initWithFrame:CGRectZero];
  _prefixField.stringValue = @"";
  _prefixField.font = [NSFont systemFontOfSize:11 weight:NSFontWeightRegular];
  _prefixField.textColor = [NSColor deTextFieldPrefixAndUnits];
  _prefixField.editable = NO;
  _prefixField.selectable = NO;
  _prefixField.bordered = NO;
  _prefixField.drawsBackground = NO;
  _prefixField.lineBreakMode = NSLineBreakByTruncatingMiddle;
  _prefixField.maximumNumberOfLines = 1;
  _prefixField.hidden = YES;
  [self addSubview:_prefixField];

  _unitsClickRecognizer = [[NSClickGestureRecognizer alloc] initWithTarget:self action:@selector(_unitsClick:)];
  [_unitsField addGestureRecognizer:_unitsClickRecognizer];

  _prefixClickRecognizer = [[NSClickGestureRecognizer alloc] initWithTarget:self action:@selector(_prefixClick:)];
  [_prefixField addGestureRecognizer:_prefixClickRecognizer];

  return self;
}

- (void)dealloc
{
  [_unitsField removeGestureRecognizer:_unitsClickRecognizer];
  [_prefixField removeGestureRecognizer:_prefixClickRecognizer];
}

- (void)onUnitsClick:(void (^)(DEInspectorTextField *))block
{
  _onUnitsClick = block;
}

- (void)onArrowsClick:(void (^)(DEInspectorTextField *_Nonnull))block
{
  _onArrowsClick = block;
}

- (void)_unitsClick:(NSClickGestureRecognizer *)recognizer
{
  if (recognizer.state == NSGestureRecognizerStateRecognized) {
    if (_onUnitsClick) {
      _onUnitsClick(self);
    }
  }
}

- (void)_arrowsClick:(NSClickGestureRecognizer *)recognizer
{
  if (recognizer.state == NSGestureRecognizerStateRecognized) {
    if (_onArrowsClick) {
      _onArrowsClick(self);
    }
  }
}

- (void)_prefixClick:(NSClickGestureRecognizer *)recognizer
{
  if (recognizer.state == NSGestureRecognizerStateRecognized) {
    [[self window] makeFirstResponder:_valueField];
  }
}

#pragma mark - Properties

- (BOOL)isFirstResponder
{
  if (NSText *currentEditor = _valueField.currentEditor) {
    return currentEditor == self.window.firstResponder;
  }
  return NO;
}

/**
 We don't need to -setNeedsLayout here. Layout is not dependent on the value.
 */
- (void)setValue:(NSString *)value
{
  DSetterReturnIfEqualObjects(_valueField.stringValue, value);
  _valueField.stringValue = value ?: @"";
}

- (NSString *)value
{
  return _valueField.stringValue;
}

- (void)setUnits:(NSString *)units
{
  DSetterReturnIfEqualObjects(_unitsField.stringValue, units);
  _unitsField.stringValue = units ?: @"";
  [self setNeedsLayout:YES];
}

- (NSString *)units
{
  return _unitsField.stringValue;
}

- (void)setPrefix:(NSString *)units
{
  DSetterReturnIfEqualObjects(_prefixField.stringValue, units);
  _prefixField.stringValue = units ?: @"";
  [self setNeedsLayout:YES];
}

- (NSString *)prefix
{
  return _prefixField.stringValue;
}

- (void)setBackgroundColor:(NSColor *)backgroundColor
{
  _background.backgroundColor = backgroundColor;
  _valueField.backgroundColor = backgroundColor;
  _unitsField.backgroundColor = backgroundColor;
}

- (NSColor *)backgroundColor
{
  return _background.backgroundColor;
}

- (void)setBorderColor:(NSColor *)borderColor
{
  _background.borderColor = borderColor;
}

- (NSColor *)borderColor
{
  return _background.borderColor;
}

- (void)setTextColor:(NSColor *)textColor
{
  _valueField.textColor = textColor;
}

- (NSColor *)textColor
{
  return _valueField.textColor;
}

- (void)setUnitsColor:(NSColor *)unitsColor
{
  _unitsField.textColor = unitsColor;
  _arrows.strokeColor = unitsColor;
}

- (NSColor *)unitsColor
{
  return _unitsField.textColor;
}

- (void)setPrefixColor:(NSColor *)prefixColor
{
  _prefixField.textColor = prefixColor;
}

- (NSColor *)prefixColor
{
  return _prefixField.textColor;
}

- (void)setEditable:(BOOL)editable
{
  _valueField.editable = editable;
}

- (BOOL)editable
{
  return _valueField.editable;
}

- (void)setSelectAllOnFocus:(BOOL)selectAllOnFocus
{
  DSetterReturnIfSameValue(_valueField.selectAllOnFocus, selectAllOnFocus);
  _valueField.selectAllOnFocus = selectAllOnFocus;
}

- (BOOL)selectAllOnFocus
{
  return _valueField.selectAllOnFocus;
}

- (void)setShowArrows:(BOOL)showArrows
{
  if (!showArrows) {
    _arrows.hidden = YES;
  } else {
    if (!_arrows) {
      _arrows = [[DEPopupArrowsView alloc] initWithFrame:CGRectZero];
      _arrows.strokeColor = _unitsField.textColor;
      _arrowsClickRecognizer = [[NSClickGestureRecognizer alloc] initWithTarget:self action:@selector(_arrowsClick:)];
      [_arrows addGestureRecognizer:_arrowsClickRecognizer];
      [self addSubview:_arrows];
    }
    _arrows.hidden = NO;
    [self setNeedsLayout:YES];
  }
}

- (void)setDelegate:(id<NSTextFieldDelegate>)delegate
{
  _valueField.delegate = delegate;
}

- (id<NSTextFieldDelegate>)delegate
{
  return _valueField.delegate;
}

- (NSView *)viewForKeyViewLoop
{
  return _valueField;
}

#pragma mark - Layout & Display

- (const origami::ui::core::SizeConstraints)sizeConstraints
{
  return {.width = {30, INFINITY}, .height = 22};
}

- (void)layout
{
  [super layout];

  _background.frame = self.bounds;
  _background.cornerRadius = 4;

  const CGRect insetBounds = CGRectInset(self.bounds, offset.x, offset.y);
  const CGRect bounds = CGRectIsNull(insetBounds) ? self.bounds : insetBounds;

  _valueField.frame = bounds;

  if (_arrows && !_arrows.hidden) {
    // Position the arrows
    const CGSize arrowsSize = [_arrows sizeThatFits:bounds.size];
    _arrows.frame = CGRectMake(CGRectGetMaxX(bounds) - (arrowsSize.width + 3), // Arrows need additional padding
                               bounds.origin.y,
                               arrowsSize.width,
                               bounds.size.height);

    _valueField.widthAdjustment = CGRectGetMinX(_arrows.frame) - CGRectGetMaxX(_valueField.frame);
  } else {
    // Position the units field
    const CGSize unitsSize = [_unitsField de_sizeThatFits:CGSizeZero];
    _unitsField.frame =
      CGRectMake(CGRectGetMaxX(bounds) - unitsSize.width, bounds.origin.y, unitsSize.width, bounds.size.height);
    _valueField.widthAdjustment = CGRectGetMinX(_unitsField.frame) - CGRectGetMaxX(_valueField.frame);
  }

  _prefixField.hidden = ([self.prefix length] == 0);

  if (!_prefixField.hidden) {
    const CGSize prefixSize = [_prefixField de_sizeThatFits:CGSizeZero];
    _prefixField.frame =
      CGRectMake(kDEInspectorTextFieldPrefixPadding, bounds.origin.y, prefixSize.width, bounds.size.height);
    _valueField.xOffset = prefixSize.width;
  }
}

#pragma mark - _DEInspectorTextFieldContainer

- (void)onTextFieldBecomeFirstResponder:(NSTextField *)field
{
  [self textFieldDidBecomeFirstResponder:field];
  _unitsField.hidden = YES;
}

- (void)onTextFieldResignFirstResponder:(NSTextField *)field
{
  [self textFieldDidResignFirstResponder:field];
  _unitsField.hidden = NO;
}

- (void)onTextChanged:(NSTextField *)field
{
  [self textDidChange:field];
}

#pragma mark - Misc

- (BOOL)ownsTextField:(NSTextField *)textField
{
  return textField == _valueField;
}

#pragma mark - DEInspectorTextField+Subclass

- (NSTextField *)underlyingTextField
{
  return _valueField;
}

- (void)textDidChange:(NSTextField *)textField
{
  // no-op here, can be overwritten
}

- (void)textFieldDidBecomeFirstResponder:(NSTextField *)field
{
  // no-op here, can be overwritten
}

- (void)textFieldDidResignFirstResponder:(NSTextField *)field
{
  // no-op here, can be overwritten
}

- (BOOL)handleCommandWithSelector:(SEL)selector
{
  // We want the default behavior here
  return NO;
}

@end
