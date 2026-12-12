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

#import "DECanvasAlignmentsView.h"

#import <DesktopUIUtils/NSImage+Color.h>
#import <EditorUtils/NSBundle+ImageLoading.h>
#import <OrigamiStyles/NSColor+DEColors.h>
#import <Utils/DSetterDefines.h>
#import <ViewUtils/DEMultiParameterAction.h>

#import "DECanvasAlignmentProtocol.h"

static const CGFloat kDEAlignmentButtonWidth = 34.5;

struct DECanvasAlignmentButtonLUT {
  DECanvasAlignmentButtonLUT(NSString *icon,
                             NSString *tooltip,
                             DECanvasAlignmentOperation operation,
                             NSUInteger minimumRequiredLayers)
    : iconName(icon)
    , tooltip(tooltip)
    , operation(operation)
    , minimumNumberOfLayersRequired(minimumRequiredLayers)
  {
  }

  NSString *iconName;
  NSString *tooltip;
  DECanvasAlignmentOperation operation;
  NSUInteger minimumNumberOfLayersRequired;
};

static std::vector<DECanvasAlignmentButtonLUT> _getAlignmentButtons()
{
  static std::vector<DECanvasAlignmentButtonLUT> buttons = {
    {@"align.horizontal.left", NSLocalizedString(@"Align Left", @""), DECanvasAlignmentOperationLeft, 1},
    {@"align.horizontal.center", NSLocalizedString(@"Align Horizontally", @""), DECanvasAlignmentOperationCenter, 1},
    {@"align.horizontal.right", NSLocalizedString(@"Align Right", @""), DECanvasAlignmentOperationRight, 1},
    {@"align.vertical.top", NSLocalizedString(@"Align Top", @""), DECanvasAlignmentOperationTop, 1},
    {@"align.vertical.center", NSLocalizedString(@"Align Vertically", @""), DECanvasAlignmentOperationMiddle, 1},
    {@"align.vertical.bottom", NSLocalizedString(@"Align Bottom", @""), DECanvasAlignmentOperationBottom, 1},
    {@"distribute.horizontal.left",
     NSLocalizedString(@"Distribute Horizontally", @""),
     DECanvasAlignmentOperationDistributeHorizontally,
     3}, // This requires at least 3 layers to work properly
    {@"distribute.vertical.top",
     NSLocalizedString(@"Distribute Vertically", @""),
     DECanvasAlignmentOperationDistributeVertically,
     3}, // This requires at least 3 layers to work properly
  };
  return buttons;
}

@implementation DECanvasAlignmentsView {
  NSMutableArray<NSButton *> *_alignmentButtons;

  __weak id<DECanvasAlignmentProtocol> _handler;
  BOOL _disabled;
}

- (instancetype)initWithHandler:(id<DECanvasAlignmentProtocol>)handler
{
  self = [super initWithFrame:CGRectZero];
  if (!self) {
    return nil;
  }
  if (@available(macOS 26.0, *)) {
    self.backgroundColor = NSColor.clearColor;
  } else {
    self.backgroundColor = [NSColor deWashLightest];
  }

  _handler = handler;

  _alignmentButtons = [NSMutableArray array];
  for (const DECanvasAlignmentButtonLUT &entry : _getAlignmentButtons()) {
    NSButton *button = [[NSButton alloc] initWithFrame:CGRectZero];
    [button setEnabled:NO];
    NSImage *sfSymbol = [NSImage imageWithSystemSymbolName:entry.iconName accessibilityDescription:entry.tooltip];
    [sfSymbol setTemplate:YES];
    [button setImage:sfSymbol];
    [button setTarget:self];
    [button setAction:@selector(alignButtonTapped:)];
    [button setBordered:NO];
    [button setBezelStyle:NSBezelStyleInline];
    [button setToolTip:entry.tooltip];
    [self addSubview:button];
    [_alignmentButtons addObject:button];
  }

  return self;
}

- (void)setNumberOfSelectedLayers:(NSUInteger)numberOfSelectedLayers
{
  DSetterReturnIfSameValue(_numberOfSelectedLayers, numberOfSelectedLayers);
  _numberOfSelectedLayers = numberOfSelectedLayers;
  [self _invalidateButtonEnabledState];
}

- (void)_invalidateButtonEnabledState
{
  BOOL hasSelection = _numberOfSelectedLayers > 0;

  // Enumerate our buttons and enable/disable based on if the operation supports multiple selection
  NSUInteger index = 0;
  const std::vector<DECanvasAlignmentButtonLUT> buttons = _getAlignmentButtons();
  for (NSButton *b in _alignmentButtons) {
    const auto &entry = buttons[index];
    // If all alignments are enabled then check if this particular one should be, otherwise disable it
    [b setEnabled:hasSelection && (_numberOfSelectedLayers >= entry.minimumNumberOfLayersRequired)];
    index++;
  }
}

- (CGSize)sizeThatFits:(CGSize)size
{
  return {.width = kDEAlignmentButtonWidth * _alignmentButtons.count, .height = 31};
}

- (void)layout
{
  [super layout];

  // Align all our buttons
  CGFloat totalWidth = self.bounds.size.width;
  CGFloat buttonWidth = kDEAlignmentButtonWidth;
  CGFloat buttonRowWidth = buttonWidth * _alignmentButtons.count;
  CGSize buttonSize = CGSizeMake(totalWidth / _alignmentButtons.count, self.bounds.size.height);
  CGFloat origin = totalWidth / 2 - (buttonRowWidth / 2) + 5;
  for (NSButton *b in _alignmentButtons) {
    b.frame = CGRectMake(origin, 0, buttonWidth, buttonSize.height);
    origin += buttonWidth;
  }
}

- (void)alignButtonTapped:(NSButton *)sender
{
  if (_disabled) {
    [_handler didClickDisabledInspector];
    return;
  }

  NSUInteger index = [_alignmentButtons indexOfObject:sender];

  const std::vector<DECanvasAlignmentButtonLUT> buttons = _getAlignmentButtons();
  // Should never happen but just to be safe we can no-op here
  if (index == NSNotFound || index >= buttons.size()) {
    return;
  }

  // Clear any focus before performing alignment.
  [[sender window] makeFirstResponder:nil];

  const auto &entry = buttons[index];
  [_handler alignLayersWithAlignmentOperation:entry.operation];
}

- (void)setDisabledState:(BOOL)disabled
{
  DSetterReturnIfSameValue(_disabled, disabled);
  _disabled = disabled;
}

@end
