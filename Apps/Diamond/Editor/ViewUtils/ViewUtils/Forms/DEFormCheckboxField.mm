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

#import "DEFormCheckboxField.h"

#import <DYDesktop/DYCheckboxButton.h>
#import <DYDesktop/DYContainerView+Subclass.h>
#import <DYDesktop/DYLabel.h>
#import <OrigamiStyles/NSColor+DEColors.h>

@interface DEFormCheckboxField ()
@end

@implementation DEFormCheckboxField {
  DYCheckboxButton *_checkbox;
  void (^_onChanged)(BOOL);
}

- (instancetype)initWithInitialValue:(BOOL)checked onChange:(void (^)(BOOL))onChange
{
  return [self initWithInitialValue:checked title:nil onChange:onChange];
}

- (instancetype)initWithInitialValue:(BOOL)checked title:(nullable NSString *)title onChange:(void (^)(BOOL))onChange
{
  self = [super initWithFrame:CGRectZero];
  if (!self) {
    return nil;
  }

  self.root.direction = DYContainerDirectionVertical;

  _checkbox = [DYCheckboxButton checkboxWithTitle:@"" target:self action:@selector(checkboxChanged)];
  _checkbox.state = checked ? NSControlStateValueOn : NSControlStateValueOff;

  DYNode *checkboxNode = [DYNode newWithView:_checkbox];
  [self.root addChild:checkboxNode];

  _onChanged = [onChange copy];

  _title = title;

  // Add title, if the checkbox has one.
  if (_title.length) {
    NSDictionary *attributes = @{
      NSFontAttributeName : [NSFont systemFontOfSize:10.],
      NSForegroundColorAttributeName : [NSColor deTextSecondary]
    };
    NSAttributedString *attributedTitle = [[NSAttributedString alloc] initWithString:_title attributes:attributes];
    DYLabel *titleLabel = [[DYLabel alloc] initWithAttributedString:attributedTitle];

    DYNode *titleNode = [DYNode newWithView:titleLabel];
    titleNode.margins = [DYEdgeInsets T:3 R:10 B:8 L:22];
    [self.root addChild:titleNode];
  }

  return self;
}

- (void)checkboxChanged
{
  if (_onChanged) {
    _onChanged(_checkbox.state == NSControlStateValueOn);
  }
}

- (BOOL)enabled
{
  return _checkbox.enabled;
}

- (void)setEnabled:(BOOL)enabled
{
  _checkbox.enabled = enabled;
}

@end
