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

#import "DYLoopIndexFieldNode.h"

#import <Common/DRCursor.h>
#import <DYDesktop/DYLabel.h>
#import <DYDesktop/DYTextField.h>
#import <DYDesktop/DYView.h>
#import <EditorUtils/DEScrubbing.h>
#import <EditorUtils/DEValueScrubbingGestureRecognizer.h>
#import <OrigamiStyles/DEColor.h>
#import <OrigamiStyles/NSColor+DEColors.h>
#import <Utils/DESafeAccess.h>
#import <Utils/DSetterDefines.h>

using namespace diamond;

NS_ASSUME_NONNULL_BEGIN

#pragma mark - DYLoopIndexView

/// Draws the green background with rounded corners around everything.
@interface DYLoopIndexView : DYView
D_INIT_AND_NEW_UNAVAILABLE
D_INIT_WITH_CODER_UNAVAILABLE
- (instancetype)initWithFrame:(NSRect)frameRect NS_DESIGNATED_INITIALIZER;
@end

@implementation DYLoopIndexView

- (instancetype)initWithFrame:(NSRect)frameRect
{
  self = [super initWithFrame:frameRect];
  if (self) {
    self.wantsLayer = YES;
    self.layer.borderWidth = 0.5;
    self.layer.borderColor = [NSColor deLoopIndicatorBorderColor].CGColor;
    self.layer.cornerRadius = frameRect.size.height / 2.;
    self.layer.backgroundColor = [NSColor deLoopIndicatorBackgroundColor].CGColor;
  }
  return self;
}

- (void)setFrame:(NSRect)frame
{
  [super setFrame:frame];
  self.layer.cornerRadius = frame.size.height / 2;
}

@end

#pragma mark - DYLoopIndexField

@protocol DYLoopIndexFieldDelegate <NSTextFieldDelegate>
- (void)didBecomeFirstResponder;
@end

/// Subclassed to be able to respond to when we become first responder.
@interface DYLoopIndexField : DYTextField
@property (nullable, weak) id<DYLoopIndexFieldDelegate> delegate;
@end

@implementation DYLoopIndexField

@dynamic delegate;

- (BOOL)becomeFirstResponder
{
  const BOOL became = [super becomeFirstResponder];
  if (became) {
    [self.delegate didBecomeFirstResponder];
  }
  return became;
}

@end

@interface DYLoopIndexFieldNode () <DYLoopIndexFieldDelegate>
@end

@implementation DYLoopIndexFieldNode {
  DYNode *_loopIndexFieldNode;
  DYLoopIndexField *_loopIndexField;
  DYLabel *_loopCountLabel;
  DEValueScrubbingGestureRecognizer *_valueScrubbingGestureRecognizer;
  BOOL _editing;
  NSUInteger _loopIndex;
  NSUInteger _loopCount;
  NSTimer *_debounce;
}

+ (instancetype)new
{
  return [[self alloc] init];
}

- (instancetype)init
{
  auto *const view = [[DYLoopIndexView alloc] initWithFrame:NSZeroRect];
  self = [super initWithView:view];
  if (self) {
    [self _setup];
    [self setLoopIndex:0 loopCount:1];
  }
  return self;
}

- (void)_setup
{
  self.direction = DYContainerDirectionHorizontal;
  self.paddings = [DYEdgeInsets H:8 V:2];

  {
    // Loop Index Field
    _loopIndexField = [DYLoopIndexField new];
    _loopIndexField.focusRingType = NSFocusRingTypeNone;
    _loopIndexField.drawsBackground = NO;
    _loopIndexField.bezeled = NO;
    _loopIndexField.font = [NSFont monospacedSystemFontOfSize:13. weight:NSFontWeightLight];
    _loopIndexField.textColor = [DEColor textWhiteAllModes];
    _loopIndexField.delegate = self;

    // Restrict input to integers. We do let it go beyond the max as we can just
    // modulo, but this will make things clip sometimes.
    NSNumberFormatter *const formatter = [NSNumberFormatter new];
    formatter.numberStyle = NSNumberFormatterDecimalStyle;
    formatter.maximumIntegerDigits = 3;
    formatter.maximumFractionDigits = 0;
    [_loopIndexField setFormatter:formatter];

    _valueScrubbingGestureRecognizer =
      [[DEValueScrubbingGestureRecognizer alloc] initWithTarget:self action:@selector(loopIndexFieldMouseScrubbed:)];
    [_loopIndexField addGestureRecognizer:_valueScrubbingGestureRecognizer];

    _loopIndexFieldNode = [DYNode newWithView:_loopIndexField];
    [self addChild:_loopIndexFieldNode];

    [self _updateDisplayedLoopIndex];
  }

  {
    // Slash
    DYLabel *const slashLabel = [[DYLabel alloc]
      initWithAttributedString:[[NSAttributedString alloc]
                                 initWithString:@"/"
                                     attributes:@ {
                                       NSFontAttributeName : [NSFont monospacedSystemFontOfSize:13.
                                                                                         weight:NSFontWeightLight],
                                       NSForegroundColorAttributeName : [DEColor iconWhiteSecondaryAllModes],
                                     }]];
    auto *const slashLabelNode = [DYNode newWithView:slashLabel];
    slashLabelNode.size = [DYSize W:DYDimension.Auto H:[DYDimension Fixed:16]];
    [self addChild:slashLabelNode];
  }

  {
    // Loop Count
    _loopCountLabel = [[DYLabel alloc] initWithAttributedString:[self _loopCountAttributedString]];
    auto *const loopCountLabelNode = [DYNode newWithView:_loopCountLabel];
    loopCountLabelNode.size = [DYSize W:DYDimension.Auto H:[DYDimension Fixed:16]];
    [self addChild:loopCountLabelNode];
  }
}

- (NSAttributedString *)_loopCountAttributedString
{
  return [[NSAttributedString alloc] initWithString:[NSString stringWithFormat:@"%lu", _loopCount]
                                         attributes:@{
                                           NSFontAttributeName : [NSFont monospacedSystemFontOfSize:13.
                                                                                             weight:NSFontWeightLight],
                                           NSForegroundColorAttributeName : [DEColor textWhiteAllModes],
                                         }];
}

- (void)setLoopIndex:(NSUInteger)loopIndex loopCount:(NSUInteger)loopCount
{
  if (_loopIndex == loopIndex && _loopCount == loopCount) {
    return;
  }

  _loopIndex = loopIndex;
  _loopCount = loopCount;

  [_loopCountLabel setAttributedString:[self _loopCountAttributedString]];

  // Update the displayed value based on the current value, unless editing.
  if (!_editing) {
    [self _updateDisplayedLoopIndex];
  }
}

#pragma mark - Editing

- (void)_beginEditing
{
  if (_editing) {
    return;
  }

  _editing = YES;

  // Update selection and insertion point colors.
  if (NSTextView *textView = DESafeCastToClass(_loopIndexField.currentEditor, NSTextView)) {
    [textView setSelectedTextAttributes:@{
      NSBackgroundColorAttributeName : [[DEColor iconWhiteAllModes] colorWithAlphaComponent:0.5],
      NSForegroundColorAttributeName : [DEColor textWhiteAllModes],
    }];
    textView.insertionPointColor = [DEColor textWhiteSecondaryAllModes];
  }
}

- (void)_endEditing
{
  if (!_editing) {
    return;
  }

  _editing = NO;

  // Make sure that we leave this in the right state.
  _loopIndex = [self _sanitizeUserProvidedLoopIndex:_loopIndexField.integerValue];
  [self _updateDisplayedLoopIndex];
  [self informDelegateOfUpdatedLoopIndex:NO];
}

- (void)_updateDisplayedLoopIndex
{
  _loopIndexField.stringValue = [NSString stringWithFormat:@"%lu", _loopIndex];
  [self _updateLoopIndexFieldSize];
}

- (void)_updateLoopIndexFieldSize
{
  // Note: This text field is special in that we size the width to fit the contents.
  NSString *loopIndexString = _loopIndexField.stringValue;
  if (loopIndexString.length == 0) {
    loopIndexString = @"0";
  }
  const CGSize textSize = [loopIndexString sizeWithAttributes:@{NSFontAttributeName : _loopIndexField.font}];
  _loopIndexFieldNode.size = [DYSize W:[DYDimension Fixed:textSize.width + 6] H:[DYDimension Fixed:16]];
}

#pragma mark - NSTextFieldDelegate

- (BOOL)control:(NSControl *)control textView:(NSTextView *)textView doCommandBySelector:(SEL)commandSelector
{
  if (commandSelector == @selector(insertNewline:) || commandSelector == @selector(cancelOperation:)) {
    [textView.window makeFirstResponder:nil];
    return YES;
  }

  const ScrubCommand command = scrubCommandForSelector(commandSelector, NO);
  if (command.size != ScrubSize::None) {
    const DEInteger rawLoopIndex = scrubInteger(_loopIndex, command.size, command.direction, nil);

    _loopIndex = [self _sanitizeUserProvidedLoopIndex:rawLoopIndex];
    [self _updateDisplayedLoopIndex]; // Show it immediately
    [self informDelegateOfUpdatedLoopIndex:YES];

    return YES;
  }
  return NO;
}

- (void)controlTextDidBeginEditing:(NSNotification *)obj
{
  // NOTE: This is only called when we make edits, not when focused.
  // Should not be needed, as it should be a no-op, but here just in case.
  [self _beginEditing];
}

- (void)controlTextDidChange:(NSNotification *)obj
{
  _loopIndex = [self _sanitizeUserProvidedLoopIndex:_loopIndexField.integerValue];
  // Do not update display as user is typing.
  [self _updateLoopIndexFieldSize];
  [self informDelegateOfUpdatedLoopIndex:NO];
}

- (void)controlTextDidEndEditing:(NSNotification *)obj
{
  // NOTE: This is ALWAYS closed when we lose focus, unlike controlTextDidBeginEditing:,
  // so we use this to know when we are done editing.
  [self _endEditing];
}

#pragma mark - DEValueScrubbingGestureRecognizer

- (void)loopIndexFieldMouseScrubbed:(DEValueScrubbingGestureRecognizer *)scrub
{
  if (scrub.state == NSGestureRecognizerStateBegan) {
    // Start scrubbing
    scrub.initialValue = [DEValue valueWithInteger:_loopIndex];
    [[DRCursor resizeLeftRightCursor] push];
  } else if (scrub.state == NSGestureRecognizerStateChanged) {
    // Apply scrub

    // Slow it down a lot
    CGFloat multiplier = 0.25;
    {
      const auto flags = [NSEvent modifierFlags];
      if (flags & NSEventModifierFlagOption) {
        multiplier *= 0.1;
      } else if (flags & NSEventModifierFlagShift) {
        multiplier *= 10;
      }
    }

    const CGFloat deltaX = floor([scrub translationInView:scrub.view].x);
    const DEInteger rawLoopIndex = scrub.initialValue.integerValue + floor(deltaX * multiplier);

    _loopIndex = [self _sanitizeUserProvidedLoopIndex:rawLoopIndex];
    [self _updateDisplayedLoopIndex]; // Show it immediately
    [self informDelegateOfUpdatedLoopIndex:YES];
  } else {
    // Done scrubbing
    [DRCursor pop];
  }
}

#pragma mark - DYLoopIndexFieldDelegate

- (void)didBecomeFirstResponder
{
  [self _beginEditing];
}

#pragma mark -

- (NSUInteger)_sanitizeUserProvidedLoopIndex:(DEInteger)loopIndex
{
  const DEInteger loopCount = static_cast<DEInteger>(_loopCount);
  // Make sure that numbers stay within the acceptable range.
  // Note that we chose not to wrap here as it felt confusing.
  // Not std::clamp: the upper bound is -1 when the loop is empty.
  const DEInteger maxLoopIndex = loopCount - 1;
  return loopIndex < 0 ? 0 : (maxLoopIndex < loopIndex ? maxLoopIndex : loopIndex);
}

- (void)informDelegateOfUpdatedLoopIndex:(BOOL)debounce
{
  [_debounce invalidate];

  if (debounce) {
    // Debounce the sending of the change slightly so that we do not try to change
    // this a million times a second as it is being scrubbed/edited.
    _debounce = [NSTimer scheduledTimerWithTimeInterval:0.2
                                                 target:self
                                               selector:@selector(_informDelegateOfUpdatedLoopIndex)
                                               userInfo:nil
                                                repeats:NO];
  } else {
    [self _informDelegateOfUpdatedLoopIndex];
  }
}

- (void)_informDelegateOfUpdatedLoopIndex
{
  [self.delegate loopIndexFieldNode:self didChangeLoopIndex:_loopIndex];
}

@end

NS_ASSUME_NONNULL_END
