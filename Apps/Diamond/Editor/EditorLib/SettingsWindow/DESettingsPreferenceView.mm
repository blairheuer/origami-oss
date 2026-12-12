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

#import "DESettingsPreferenceView.h"

#import <objc/runtime.h>

#import <DEReportObjC/DEReportObjC.h>
#import <DYDesktop/DYCheckboxButton.h>
#import <DYDesktop/DYLabel.h>
#import <DYDesktop/DYRadioButton.h>
#import <DYDesktop/DYView.h>
#import <DYLayout/DYLayout.h>
#import <EditorLib/DEEditablePreference.h>
#import <EditorLib/DEPreferenceCategory.h>
#import <EditorLib/DERoundColorWell.h>
#import <OrigamiStyles/NSColor+DEColors.h>
#import <OrigamiStyles/NSFont+DEFonts.h>

static const char *kAssociatedPreferenceKey = "kAssociatedPreferenceKey";

@implementation DESettingsPreferenceView {
  DYContainer *_root;
  DEPreferenceCategory *_preferences;
  NSString *_message;
}

- (instancetype)initWithEditablePreferences:(DEPreferenceCategory *)preferences message:(nullable NSString *)message
{
  self = [super initWithFrame:NSZeroRect];
  if (self) {
    _preferences = preferences;
    _message = [message copy];
    [self _setupViews];
  }
  return self;
}

- (DYContainer *)root
{
  return _root;
}

- (void)_setupViews
{
  auto *const rootView = [DYView new];
  _root = [DYContainer newWithView:rootView];
  _root.size = [DYSize W:[DYDimension Percentage:100] H:DYDimension.Auto];
  _root.direction = DYContainerDirectionVertical;
  _root.paddings = [DYEdgeInsets Same:20.];
  _root.verticalSpacing = [DYSpacing Fixed:10.];
  [self addSubview:rootView];

  // Add message to top, if any.
  if (_message.length) {
    DYLabel *const messageLabel =
      [[DYLabel alloc] initWithAttributedString:[[NSAttributedString alloc]
                                                  initWithString:_message
                                                      attributes:@{
                                                        NSFontAttributeName : [NSFont fbeSmallSystemControlFont],
                                                      }]];
    auto messageNode = [DYNode newWithView:messageLabel];
    messageNode.size = [DYSize W:DYDimension.Grow H:DYDimension.Auto];
    messageNode.margins = [DYEdgeInsets Bottom:10];
    [_root addChild:messageNode];
  }

  // Output the sections and preferences in a stack to show something.
  for (NSString *section in _preferences.orderedSections) {
    // Setup a container to handle each section.
    DYView *const sectionView = [DYView new];
    DYContainer *const sectionContainer = [DYContainer newWithView:sectionView];
    sectionContainer.direction = DYContainerDirectionHorizontal;
    sectionContainer.size = [DYSize W:DYDimension.Grow H:DYDimension.Auto];
    sectionContainer.horizontalSpacing = [DYSpacing Fixed:1];
    [_root addChild:sectionContainer];

    // Left-side: section Label
    {
      NSMutableParagraphStyle *paragraph = [[NSParagraphStyle defaultParagraphStyle] mutableCopy];
      paragraph.alignment = NSTextAlignmentRight;

      NSAttributedString *const sectionLabelString = [[NSAttributedString alloc]
        initWithString:[NSString stringWithFormat:@"%@:", section]
            attributes:@ {
              NSFontAttributeName :
                [NSFont boldSystemFontOfSize:[NSFont systemFontSizeForControlSize:NSControlSizeRegular]],
              NSParagraphStyleAttributeName : paragraph,
            }];

      DYLabel *const sectionLabel = [[DYLabel alloc] initWithAttributedString:sectionLabelString];
      auto sectionNode = [DYNode newWithView:sectionLabel];
      sectionNode.size = [DYSize W:[DYDimension Fixed:128.] H:DYDimension.Auto];
      sectionNode.margins = [DYEdgeInsets Top:1];
      [sectionContainer addChild:sectionNode];
    }

    // Right-side: preferences stack
    {
      DYView *const preferencesView = [DYView new];
      DYContainer *const preferencesContainer = [DYContainer newWithView:preferencesView];
      preferencesContainer.direction = DYContainerDirectionVertical;
      preferencesContainer.size = [DYSize W:DYDimension.Grow H:DYDimension.Auto];
      [sectionContainer addChild:preferencesContainer];

      DYNode *addedNode = nil;
      for (DEEditablePreference *preference in [_preferences preferencesForSection:section]) {
        switch (preference.displayStyle) {
          case DEPreferenceDisplayStyleCheckbox:
            addedNode = [self _addCheckboxPreference:preference toPreferencesContainer:preferencesContainer];
            break;
          case DEPreferenceDisplayStyleColorWell:
            addedNode = [self _addColorWellPreference:preference toPreferencesContainer:preferencesContainer];
            break;
          case DEPreferenceDisplayStyleRadio:
            addedNode = [self _addRadioButtonPreference:preference toPreferencesContainer:preferencesContainer];
            break;
          case DEPreferenceDisplayStyleNone:
            continue; // No control, so skip any other content for this preference.
          default:
            DE_SWITCH_UNEXPECTED_VALUE_REPORT(DEPreferenceDisplayStyle, preference.displayStyle);
            break;
        }

        // Show about description below control, if any.
        if (preference.about.length) {
          DYLabel *const aboutLabel = [[DYLabel alloc]
            initWithAttributedString:[[NSAttributedString alloc]
                                       initWithString:preference.about
                                           attributes:@ {
                                             NSFontAttributeName : [NSFont fbeSmallSystemControlFont],
                                             NSForegroundColorAttributeName : [NSColor deTextSecondary],
                                           }]];
          auto aboutNode = [DYNode newWithView:aboutLabel];
          aboutNode.size = [DYSize W:DYDimension.Grow H:DYDimension.Auto];
          aboutNode.margins = [DYEdgeInsets T:0 R:0 B:4 L:21];
          [preferencesContainer addChild:aboutNode];
        } else if (addedNode) {
          // Add bottom margin to the actual preference we added instead of the about label (as it won't show)
          addedNode.margins = [DYEdgeInsets T:0 R:0 B:8 L:0];
        }
      }
    }
  }

  [_root setNeedsLayout];
}

- (DYNode *)_addCheckboxPreference:(DEEditablePreference *const)preference
            toPreferencesContainer:(DYContainer *const)preferencesContainer
{
  auto *const checkbox = [DYCheckboxButton checkboxWithTitle:preference.name
                                                      target:self
                                                      action:@selector(_toggleCheckboxPreference:)];
  checkbox.state = [preference.value boolValue] ? NSControlStateValueOn : NSControlStateValueOff;
  objc_setAssociatedObject(checkbox, kAssociatedPreferenceKey, preference, OBJC_ASSOCIATION_RETAIN_NONATOMIC);

  auto *const preferenceNode = [DYNode newWithView:checkbox];
  preferenceNode.size = [DYSize W:DYDimension.Auto H:DYDimension.Auto];
  [preferencesContainer addChild:preferenceNode];
  return preferenceNode;
}

- (void)_toggleCheckboxPreference:(DYCheckboxButton *)sender
{
  [self _updatePreference:objc_getAssociatedObject(sender, kAssociatedPreferenceKey)
                    value:@(sender.state == NSControlStateValueOn)];
}

- (DYNode *)_addRadioButtonPreference:(DEEditablePreference *const)preference
               toPreferencesContainer:(DYContainer *const)preferencesContainer
{
  DYNode *lastNode = nil;
  for (NSNumber *const option in preference.options) {
    auto *const radioButton = [DYRadioButton radioButtonWithTitle:preference.titleOptionsBlock(option)
                                                           target:self
                                                           action:@selector(_toggleRadioButtonPreference:)];
    radioButton.tag = option.integerValue;
    radioButton.state = [preference.value isEqualTo:option] ? NSControlStateValueOn : NSControlStateValueOff;
    objc_setAssociatedObject(radioButton, kAssociatedPreferenceKey, preference, OBJC_ASSOCIATION_RETAIN_NONATOMIC);

    auto *const preferenceNode = [DYNode newWithView:radioButton];
    preferenceNode.size = [DYSize W:DYDimension.Auto H:DYDimension.Auto];
    [preferencesContainer addChild:preferenceNode];
    lastNode = preferenceNode;
  }
  return lastNode;
}

- (void)_toggleRadioButtonPreference:(DYRadioButton *)sender
{
  [self _updatePreference:objc_getAssociatedObject(sender, kAssociatedPreferenceKey) value:@(sender.tag)];
}

- (DYNode *)_addColorWellPreference:(DEEditablePreference *const)preference
             toPreferencesContainer:(DYContainer *const)preferencesContainer
{
  // Container to put color well and label horizontally.
  auto *const container = [DYContainer newWithView:[DYView new]];
  container.direction = DYContainerDirectionHorizontal;
  container.size = [DYSize W:DYDimension.Auto H:DYDimension.Auto];
  container.horizontalSpacing = [DYSpacing Fixed:2];
  container.margins = [DYEdgeInsets Top:1];

  {
    // Color Well
    DERoundColorWell *const colorWell = [[DERoundColorWell alloc] initWithFrame:CGRectZero];
    colorWell.color = preference.value;
    colorWell.lineWidth = 1;
    colorWell.target = self;
    colorWell.action = @selector(_colorPreferencePicked:);
    objc_setAssociatedObject(colorWell, kAssociatedPreferenceKey, preference, OBJC_ASSOCIATION_RETAIN_NONATOMIC);

    auto *const colorNode = [DYNode newWithView:(id<DYViewProtocol>)colorWell];
    colorNode.size = [DYSize W:[DYDimension Fixed:16] H:[DYDimension Fixed:16]];
    colorNode.margins = [DYEdgeInsets Horizontal:1];
    [container addChild:colorNode];
  }

  {
    // Label
    NSAttributedString *const preferenceLabelString = [[NSAttributedString alloc] initWithString:preference.name];
    DYLabel *const preferenceLabel = [[DYLabel alloc] initWithAttributedString:preferenceLabelString];

    auto preferenceNode = [DYNode newWithView:preferenceLabel];
    preferenceNode.size = [DYSize W:DYDimension.Auto H:DYDimension.Auto];
    [container addChild:preferenceNode];
  }

  [preferencesContainer addChild:container];
  return container;
}

- (void)_colorPreferencePicked:(DERoundColorWell *)sender
{
  [self _updatePreference:objc_getAssociatedObject(sender, kAssociatedPreferenceKey) value:sender.color];
}

- (void)_updatePreference:(DEEditablePreference *)preference value:(id)value
{
  if (preference.setPreferenceBlock) {
    preference.setPreferenceBlock(value);
  }
}

@end
