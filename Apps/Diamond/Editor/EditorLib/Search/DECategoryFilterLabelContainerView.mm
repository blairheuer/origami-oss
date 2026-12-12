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

#import "DECategoryFilterLabelContainerView.h"

#import <Carbon/Carbon.h>
#import <OrigamiStyles/DEColor.h>
#import <OrigamiStyles/NSColor+DEColors.h>
#import <Utils/DSetterDefines.h>

NS_ASSUME_NONNULL_BEGIN

@implementation DECategoryFilterLabelContainerView

- (instancetype)init
{
  if (self = [super init]) {
    self.backgroundColor = [NSColor fbeAccentColorLight];
    self.wantsLayer = YES;
    self.layer.cornerRadius = 2;

    self.userInteractionEnabled = YES;
    NSClickGestureRecognizer *const clickGestureRecognizer =
      [[NSClickGestureRecognizer alloc] initWithTarget:self action:@selector(labelClicked:)];
    [self addGestureRecognizer:clickGestureRecognizer];
  }

  return self;
}

- (void)labelClicked:(NSGestureRecognizer *)gesture
{
  [_delegate clearOtherSelectedCategoryFiltersWithCurrentCategoryFilter:self];
  [self setSelected:!_selected];
}

- (void)setSelected:(BOOL)selected
{
  DSetterReturnIfSameValue(_selected, selected);
  _selected = selected;
  self.backgroundColor = _selected ? [NSColor fbeAccentColor] : [NSColor fbeAccentColorLight];

  if (_selected) {
    [self.window makeFirstResponder:self];
  } else {
    [self resignFirstResponder];
  }

  [_delegate categoryFilterLabelContainerView:self selected:_selected];
}

- (void)keyDown:(NSEvent *)event
{
  if (!_selected) {
    return;
  }

  if (event.keyCode == kVK_Delete) {
    // If users press the delete key, we should just delete the category filter
    [_delegate deleteCategoryFilter:_categoryFilter];
  } else if (event.keyCode == kVK_LeftArrow || event.keyCode == kVK_RightArrow) {
    [_delegate moveFocusFromCategoryFilter:self toRight:event.keyCode == kVK_RightArrow];
  } else if (event.keyCode == kVK_Return || event.keyCode == kVK_Tab || event.keyCode == kVK_Escape ||
             event.keyCode == kVK_DownArrow || event.keyCode == kVK_UpArrow) {
    self.selected = NO;
    [_delegate resetFocusToTextField];
  } else {
    // If users press other keys, delete the category filter while adding other keys to the query string
    NSString *const eventString = event.charactersIgnoringModifiers;
    [_delegate deleteCategoryFilter:_categoryFilter prependWithQueryString:eventString];
  }
}

@end

NS_ASSUME_NONNULL_END
