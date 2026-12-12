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

#import "DESafariToolbarController.h"

#import <DEReportObjC/DEReportObjC.h>
#import <Utils/DSetterDefines.h>

static NSString *const kDEToolbarItemBackForward = @"BackForward";
static NSString *const kDEToolbarItemAddressField = @"URLField";

@interface DESafariToolbarController () <NSToolbarDelegate>

@end

@implementation DESafariToolbarController {
  NSTextField *_addressTextField;
  NSSegmentedControl *_backForwardButton;
}

- (instancetype)init
{
  self = [super init];
  if (!self) {
    return nil;
  }

  _toolbar = [[NSToolbar alloc] initWithIdentifier:@"DESafariToolbar"];
  _toolbar.displayMode = NSToolbarDisplayModeIconOnly;
  _toolbar.delegate = self;

  _addressBarText = @"facebook.com";
  _enableBackButton = YES;
  _enableForwardButton = YES;

  return self;
}

- (NSToolbarItem *)backForwardItem
{
  NSToolbarItem *const segmentedItem = [[NSToolbarItem alloc] initWithItemIdentifier:kDEToolbarItemBackForward];
  NSSegmentedControl *const backForwardButtons = [NSSegmentedControl new];
  backForwardButtons.segmentCount = 2;
  ((NSSegmentedCell *)backForwardButtons.cell).trackingMode = NSSegmentSwitchTrackingMomentary;

  [backForwardButtons setImage:[NSImage imageNamed:@"NSLeftFacingTriangleTemplate"] forSegment:0];
  [backForwardButtons setImage:[NSImage imageNamed:@"NSRightFacingTriangleTemplate"] forSegment:1];

  backForwardButtons.segmentStyle = NSSegmentStyleSeparated;

  segmentedItem.view = backForwardButtons;
  DEReportMustFixIfNil(_backForwardTarget, @"Needs to be set at this point");
  backForwardButtons.target = _backForwardTarget;
  backForwardButtons.action = _backForwardSelector;

  _backForwardButton = backForwardButtons;

  return segmentedItem;
}

- (NSToolbarItem *)addressItem
{
  NSToolbarItem *const textFieldItem = [[NSToolbarItem alloc] initWithItemIdentifier:kDEToolbarItemAddressField];

  NSTextField *const textField = [NSTextField new];
  [textField addConstraint:[NSLayoutConstraint constraintWithItem:textField
                                                        attribute:NSLayoutAttributeHeight
                                                        relatedBy:NSLayoutRelationEqual
                                                           toItem:nil
                                                        attribute:NSLayoutAttributeNotAnAttribute
                                                       multiplier:0
                                                         constant:22]];
  textField.stringValue = _addressBarText;
  textField.alignment = NSTextAlignmentCenter;

  textFieldItem.view = textField;

  _addressTextField = textField;

  return textFieldItem;
}

- (NSToolbarItem *)toolbar:(NSToolbar *)toolbar
      itemForItemIdentifier:(NSString *)itemIdentifier
  willBeInsertedIntoToolbar:(BOOL)flag
{
  if ([itemIdentifier isEqualToString:kDEToolbarItemBackForward]) {
    return [self backForwardItem];
  } else if ([itemIdentifier isEqualToString:kDEToolbarItemAddressField]) {
    return [self addressItem];
  }
  return nil;
}

- (void)setAddressBarText:(NSString *)addressBarText
{
  DSetterReturnIfEqualObjects(_addressBarText, addressBarText);

  _addressBarText = [addressBarText copy];

  _addressTextField.stringValue = _addressBarText ?: @"";
}

- (void)setEnableBackButton:(BOOL)enableBackButton
{
  DSetterReturnIfSameValue(_enableBackButton, enableBackButton);

  _enableBackButton = enableBackButton;

  [_backForwardButton setEnabled:enableBackButton forSegment:0];
}

- (void)setEnableForwardButton:(BOOL)enableForwardButton
{
  DSetterReturnIfSameValue(_enableForwardButton, enableForwardButton);

  _enableForwardButton = enableForwardButton;

  [_backForwardButton setEnabled:enableForwardButton forSegment:1];
}

- (NSArray *)toolbarDefaultItemIdentifiers:(NSToolbar *)toolbar
{
  return @[
    kDEToolbarItemBackForward,
    NSToolbarFlexibleSpaceItemIdentifier,
    kDEToolbarItemAddressField,
    NSToolbarFlexibleSpaceItemIdentifier,
    NSToolbarSpaceItemIdentifier,
    NSToolbarSpaceItemIdentifier
  ];
}

- (NSArray *)toolbarAllowedItemIdentifiers:(NSToolbar *)toolbar
{
  return [self toolbarDefaultItemIdentifiers:toolbar];
}

@end
