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

#import "DEInspectorTextStyleRowController.h"

#import <DEDevice/DEDeviceInfo.h>
#import <EditorLib/DEStyleLibrary.h>
#import <EditorLib/DETextStyleConfigModel+Helpers.h>
#import <EditorModel/DEModel.h>
#import <Inspector/DEInspectorColorPalette.h>
#import <Inspector/DEInspectorNonMenuPopupButton.h>
#import <Inspector/DETableStylePickerController.h>
#import <Inspector/DETableStylePickerItem.h>
#import <Inspector/DETableStylePickerSection.h>
#import <Inspector/DETableStylePickerTitleSubtitleRowItem.h>
#import <Model/DECommonPorts.h>
#import <Model/DEPatchModel+Search.h>
#import <Model/DEPortModel.h>
#import <Model/DETextStyleModel.h>
#import <Model/DETypeKitModel.h>
#import <Model/DEValue.h>
#import <Utils/NSArray+DAdditions.h>
#import <ViewUtils/DEMultiParameterAction.h>
#import <ViewUtils/DEPopover.h>

using namespace diamond::inspector;

@interface DEInspectorTextStyleRowController () <DETableStylePickerControllerDelegate>

@end

@implementation DEInspectorTextStyleRowController {
  DEInspectorNonMenuPopupButton *_popup;
  DEStyleLibrary *_styleLibrary;
  NSArray<DETextStyleCategory *> *_textStyleCategories;
  NSDictionary<NSString *, DETextStyleModel *> *_textStylesByID;
  NSString *_platform;
  DEPopover *_popover;
  DETableStylePickerController *_picker;
  NSSet<NSString *> *_selectedStyleIDs;
  DETableStylePickerTitleSubtitleRowItem *_sizingRow;
}

- (instancetype)initWithStyleLibrary:(DEStyleLibrary *)library
{
  self = [super init];
  if (!self) {
    return nil;
  }
  _styleLibrary = library;

  _popup = [[DEInspectorNonMenuPopupButton alloc] initWithFrame:CGRectZero];
  _popup.downArrowOnly = YES;
  _popup.mixed = NO;
  _popup.enabled = YES;

  [_popup addTarget:self action:@selector(_popupTapped:) forControlEvents:DEControlEventMouseUpInside];
  _row.values = @[ _popup ];

  return self;
}

- (NSArray<NSView *> *)keyViews
{
  return @[ _popup ];
}

- (void)onValuesChange:(NSDictionary<NSNumber *, DEValue *> *)values
{
  _popup.mixed = YES;

  NSMutableSet<NSString *> *selectedIDs = [NSMutableSet set];
  [values enumerateKeysAndObjectsUsingBlock:^(NSNumber *key, DEValue *value, BOOL *stop) {
    [selectedIDs addObject:value.stringValue];
  }];
  _selectedStyleIDs = selectedIDs;
}

- (void)onValueChange:(DEValue *)value
{
  _selectedStyleIDs = [NSSet setWithObjects:value.stringValue, nil];
  _popup.mixed = NO;
  [self selectTextStyleIdentifier:[value stringValue]];
}

- (void)selectTextStyleIdentifier:(NSString *)textStyleIdentifier
{
  DETextStyleModel *style = _textStylesByID[textStyleIdentifier];
  if (style) {
    _popup.title = style.title;
  } else {
    _popup.title = NSLocalizedString(@"Unsupported", @"Shown when the value is no longer supported / available");
  }
}

- (void)onPortBindingsChange
{
  const BOOL bound = self.bindingInfo.isBound;
  const BOOL delegated = self.bindingInfo.isDelegated;
  _popup.enabled = !bound && !delegated && self.isEditable;
  [_popup setBackgroundColor:palette::background(bound, delegated) forState:DEControlStateNormal];
  [_popup setBackgroundColor:palette::highlighted() forState:DEControlStateHighlighted];
  [_popup setBorderColor:palette::border(bound, delegated) forState:DEControlStateNormal];
  _popup.titleColor = palette::text(bound, delegated);
  [_popup setArrowsColor:palette::text() forState:DEControlStateNormal];
}

- (void)onPortsChange
{
  NSArray<DEValue *> *designSystemValues = [self.patchInfoDelegate selectedDesignSystemValues];
  DEValue *designSystemValue = [designSystemValues firstObject];
  _platform = [self.patchInfoDelegate.device.platform copy];
  _textStyleCategories = [[_styleLibrary textStyleCategoriesForDesignSystem:designSystemValue.stringValue
                                                                forPlatform:_platform] copy];

  NSMutableDictionary<NSString *, DETextStyleModel *> *textStylesByID = [NSMutableDictionary new];
  for (DETextStyleCategory *category in _textStyleCategories) {
    for (DETextStyleModel *style in category.textStyles) {
      textStylesByID[style.identifier] = style;
    }
  }
  _textStylesByID = [textStylesByID copy];

  if (_textStyleCategories.count == 0) {
    _popup.title = NSLocalizedString(@"System Unsupported", @"System Unsupported");
    _popup.enabled = NO;
  }
}

- (BOOL)rowSupportsPortPublishing:(DEInspectorRow *)row
{
  return NO; // Do not allow publishing Text Style rows
}

- (void)_popupTapped:(id)sender
{
  DETableStylePickerController *picker = [[DETableStylePickerController alloc] initWithNibName:nil bundle:nil];
  picker.delegate = self;
  [picker resizeToPreferredSize];
  _picker = picker;

  DEPopover *p = [DEPopover new];
  p.contentViewController = picker;
  p.behavior = NSPopoverBehaviorSemitransient; // Allow it to stay open while switching between apps
  _popover = p;

  [p showRelativeToRect:_popup.bounds ofView:_popup preferredEdge:NSRectEdgeMaxY];
}

- (NSArray<DETableStylePickerSection *> *)contentForFilter:(NSString *)filter
                                        inPickerController:(DETableStylePickerController *)pickerController
{
  NSString *lowercaseFilter = filter.lowercaseString;

  NSArray<DETableStylePickerSection *> *sections = [_textStyleCategories map:^id(DETextStyleCategory *category) {
    NSArray<DETextStyleModel *> *textStyles = category.textStyles;
    if (lowercaseFilter.length > 0) {
      textStyles = [category.textStyles filter:^BOOL(DETextStyleModel *style) {
        return [style.title.lowercaseString containsString:lowercaseFilter] ||
          [category.name.lowercaseString containsString:lowercaseFilter];
      }];
    }
    NSArray<DETableStylePickerItem *> *items = [textStyles map:^id(DETextStyleModel *style) {
      DETextStyleConfigModel *model = style.platformStyles[self->_platform];
      if (!model) {
        return nil;
      }
      return [self _itemForStyleModel:style model:model];
    }];

    if (items.count > 0) {
      return [[DETableStylePickerSection alloc] initWithTitle:category.name items:items];
    } else {
      return nil;
    }
  }];

  return sections;
}

- (DETableStylePickerTitleSubtitleRowItem *)sizingRow
{
  // We use the view itself to figure out each row size. We cache a single view for all sizing to avoid the creation/destruction of so many objects
  if (!_sizingRow) {
    _sizingRow = [DETableStylePickerTitleSubtitleRowItem new];
  }
  return _sizingRow;
}

- (DETableStylePickerItem *)_itemForStyleModel:(DETextStyleModel *)style model:(DETextStyleConfigModel *)model
{
  // Configure the item
  ItemConfigurationBlock configurationBlock = ^void(NSCollectionViewItem *item) {
    DETableStylePickerTitleSubtitleRowItem *rowItem = (DETableStylePickerTitleSubtitleRowItem *)item;

    rowItem.attributedTitle = [model attributedStringWithText:style.title];

    NSString *subtitle = [NSString stringWithFormat:@"%@ %@ %@/%@",
                                                    model.fontName ?: @"",
                                                    model.weight ?: @"",
                                                    [@(model.fontSize) stringValue],
                                                    [@(model.lineSpacing) stringValue]];

    rowItem.subtitle = subtitle;
  };

  ItemSizingBlock sizingBlock = ^CGFloat(CGFloat width) {
    configurationBlock(self.sizingRow);
    return [self.sizingRow layoutAndReturnPreferredHeightForWidth:width];
  };

  return [[DETableStylePickerItem alloc] initWithIdentifier:style.identifier
                                        collectionItemClass:[DETableStylePickerTitleSubtitleRowItem class]
                                     itemConfigurationBlock:configurationBlock
                                            itemSizingBlock:sizingBlock
                                          initiallySelected:[_selectedStyleIDs containsObject:style.identifier]];
}

- (void)itemPickedWithIdentifier:(NSString *)identifier
              inPickerController:(DETableStylePickerController *)pickerController
{
  DETextStyleModel *style = _textStylesByID[identifier];
  DETextStyleConfigModel *model = style.platformStyles[_platform];
  if (!model) {
    return;
  }

  NSArray<DEValue *> *designSystemValues = [self.patchInfoDelegate selectedDesignSystemValues];
  DEValue *designSystemValue = [designSystemValues firstObject];
  [[self de_sendAction] onTextStyleChange:model inDesignSystem:designSystemValue.stringValue rowController:self];
}

@end
