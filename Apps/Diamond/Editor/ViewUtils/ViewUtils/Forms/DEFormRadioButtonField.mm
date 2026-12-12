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

#import "DEFormRadioButtonField.h"

#import <DEReportObjC/DEReportObjC.h>
#import <DYDesktop/DYLabel.h>
#import <DYDesktop/DYRadioButton.h>
#import <OrigamiStyles/NSColor+DEColors.h>

#pragma mark - DEFormRadioButtonField

@implementation DEFormRadioButtonField {
  NSArray<DEFormRadioButtonOption *> *_options;
  size_t _selectedIdx;
  void (^_onChanged)(id);
}

- (instancetype)initWithInitialValue:(id)initialValue
                             options:(NSArray<DEFormRadioButtonOption *> *)options
                            onChange:(void (^)(id))onChange
{
  self = [super initWithFrame:CGRectZero];
  if (!self) {
    return nil;
  }

  _options = [options copy];
  _onChanged = [onChange copy];
  _root = [DYContainer newWithView:self];
  _root.paddings = [DYEdgeInsets Vertical:4];
  _root.direction = DYContainerDirectionVertical;

  for (size_t idx = 0; idx < _options.count; idx++) {
    DEFormRadioButtonOption *option = _options[idx];

    // Radio button
    DYRadioButton *button = [DYRadioButton radioButtonWithTitle:option.title
                                                         target:self
                                                         action:@selector(radioButtonChanged:)];
    button.font = [NSFont systemFontOfSize:12 weight:NSFontWeightRegular];
    const bool selected = [option.value isEqual:initialValue];
    if (selected) {
      _selectedIdx = idx;
    }
    button.state = selected ? NSControlStateValueOn : NSControlStateValueOff;
    button.tag = idx;
    DYNode *const buttonNode = [DYNode newWithView:button];
    buttonNode.size = [DYSize W:DYDimension.Auto H:DYDimension.Auto];
    // We do artifical spacing of each new item so we can keep the hierarchy flat,
    // otherwise the radio buttons won't auto-change other options when selected
    if (idx > 0) {
      buttonNode.margins = [DYEdgeInsets Top:16];
    }
    [_root addChild:buttonNode];

    const auto styleSubtitle = [](NSString *subtitle) -> NSAttributedString * {
      return [[NSAttributedString alloc] initWithString:subtitle
                                             attributes:@{
                                               NSFontAttributeName : [NSFont systemFontOfSize:11.],
                                               NSForegroundColorAttributeName : [NSColor deTextSecondary]
                                             }];
    };

    // Add subtitle, if the button has one.
    if (option.subtitle.length) {
      DYLabel *const subtitle = [[DYLabel alloc] initWithAttributedString:styleSubtitle(option.subtitle)];
      DYNode *const subtitleNode = [DYNode newWithView:subtitle];
      subtitleNode.margins = [DYEdgeInsets Left:24];
      subtitleNode.size = [DYSize W:DYDimension.Grow H:DYDimension.Auto];
      [_root addChild:subtitleNode];
    }
  }

  return self;
}

- (void)radioButtonChanged:(NSButton *)sender
{
  const size_t idx = sender.tag;
  if (idx >= _options.count) {
    DEReportMustFix(@"Selected radio button could not be found in field.");
    return;
  }

  if (idx == _selectedIdx) {
    return;
  }
  _selectedIdx = idx;

  if (_onChanged) {
    _onChanged(_options[_selectedIdx].value);
  }
}

@end
