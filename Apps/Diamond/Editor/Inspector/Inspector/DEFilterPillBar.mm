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

#import "DEFilterPillBar.h"

#import <DYDesktop/DYContainerView+Subclass.h>
#import <Inspector/DEPillButton.h>
#import <Utils/DESafeAccess.h>
#import <Utils/DSetterDefines.h>

NS_ASSUME_NONNULL_BEGIN

static const CGFloat kDEFilterPillBarSpacing = 4.0;

@implementation DEFilterPillBar {
  NSArray<NSString *> *_titles;
  NSMutableArray<DEPillButton *> *_buttons;
}

- (instancetype)initWithTitles:(NSArray<NSString *> *)titles
{
  self = [super initWithFrame:NSZeroRect];
  if (!self) {
    return nil;
  }
  self.root.horizontalSpacing = [DYSpacing Fixed:kDEFilterPillBarSpacing];
  self.root.alignment = DYAlignmentLeft;
  self.root.direction = DYContainerDirectionHorizontal;

  _buttons = [NSMutableArray new];

  [titles enumerateObjectsUsingBlock:^(NSString *_Nonnull str, NSUInteger idx, BOOL *_Nonnull stop) {
    DEPillButton *button = [[DEPillButton alloc] initWithTitle:str];
    button.tag = idx;
    [self->_buttons addObject:button];
    [button addTarget:self action:@selector(_pillButtonClicked:) forControlEvents:DEControlEventMouseUpInside];
    auto buttonNode = [DYNode newWithView:button];
    buttonNode.size = [DYSize Same:DYDimension.Auto];
    [self.root addChild:buttonNode];
  }];

  _selectedIndex = 0;
  _titles = [titles copy];

  return self;
}

- (void)_pillButtonClicked:(id)sender
{
  DEPillButton *button = DESafeCastToClass(sender, DEPillButton);
  if (!button) {
    return;
  }
  _buttons[_selectedIndex].selected = NO;

  _selectedIndex = button.tag;

  _buttons[_selectedIndex].selected = YES;

  [_delegate filterPillBar:self filterSelected:self.selectedTitle atIndex:_selectedIndex];
}

- (nullable NSString *)selectedTitle
{
  return _titles[_selectedIndex];
}

- (void)setSelectedIndex:(NSUInteger)selectedIndex
{
  DSetterReturnIfSameValue(_selectedIndex, selectedIndex);
  _selectedIndex = selectedIndex;
  [self setNeedsLayout];
}

- (void)layout
{
  [super layout];
  _buttons[_selectedIndex].selected = YES;
}

@end

NS_ASSUME_NONNULL_END
