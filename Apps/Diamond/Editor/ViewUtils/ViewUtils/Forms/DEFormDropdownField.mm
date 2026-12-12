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

#import "DEFormDropdownField.h"

#import <OrigamiStyles/NSColor+DEColors.h>
#import <ViewUtils/NSView+BackingScaleFactor.h>

static const CGFloat DEFormDropdownFieldCellPadding = 8;

@interface DEFormDropdownFieldCell : NSPopUpButtonCell
@end

@implementation DEFormDropdownFieldCell

- (instancetype)initTextCell:(NSString *)stringValue pullsDown:(BOOL)pullDown
{
  self = [super initTextCell:stringValue pullsDown:pullDown];
  if (!self) {
    return nil;
  }

  // We want to draw a custom border for this control so set this to no. This also fixes an issue where AppKit uses
  // an image of the default control to do the animation of selecting an item
  self.bordered = NO;
  return self;
}

- (void)drawBorderAndBackgroundWithFrame:(NSRect)cellFrame inView:(NSView *)controlView
{
  [super drawBorderAndBackgroundWithFrame:CGRectInset(
                                            cellFrame, DEFormDropdownFieldCellPadding, DEFormDropdownFieldCellPadding)
                                   inView:controlView];

  // Draw a custom border (hairline)
  const CGFloat width = 1.f / controlView.de_backingScaleFactor;
  NSBezierPath *path = [NSBezierPath bezierPathWithRoundedRect:CGRectInset(controlView.bounds, width, width)
                                                       xRadius:4
                                                       yRadius:4];
  path.lineWidth = width;
  [[NSColor deUIBlack25] setStroke];
  [path stroke];
}

@end

@implementation DEFormDropdownField {
  DEFormDropdownFieldOnChange _onChanged;
}

+ (Class)cellClass
{
  return [DEFormDropdownFieldCell class];
}

- (instancetype)initWithOptions:(NSArray<NSString *> *)options
                       selected:(NSString *)selected
                       onChange:(DEFormDropdownFieldOnChange)onChange
{
  return [self initWithOptions:options selectedIndex:[options indexOfObject:selected] onChange:onChange];
}

- (instancetype)initWithOptions:(NSArray<NSString *> *)options
                  selectedIndex:(NSInteger)selectedIndex
                       onChange:(DEFormDropdownFieldOnChange)onChange
{
  self = [super initWithFrame:CGRectZero pullsDown:NO];
  if (!self) {
    return nil;
  }

  [self addItemsWithTitles:options];
  [self selectItemAtIndex:selectedIndex];

  self.target = self;
  self.action = @selector(itemChanged:);

  _onChanged = [onChange copy];

  return self;
}

- (void)updateWithOptions:(NSArray<NSString *> *)options selectedIndex:(NSInteger)selectedIndex
{
  [self removeAllItems];
  [self addItemsWithTitles:options];
  [self selectItemAtIndex:selectedIndex];

  NSString *selected = options.count > 0 ? options[selectedIndex] : nil;
  if (_onChanged) {
    _onChanged(selected, selectedIndex);
  }
}

- (void)viewDidChangeBackingProperties
{
  [self setNeedsDisplay:YES];
}

- (void)itemChanged:(NSMenuItem *)item
{
  if (_onChanged) {
    _onChanged(item.title, [self indexOfItemWithTitle:item.title]);
  }
}

@end
