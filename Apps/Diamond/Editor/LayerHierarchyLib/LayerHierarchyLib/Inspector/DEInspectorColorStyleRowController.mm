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

#import "DEInspectorColorStyleRowController.h"

#import <Common/DRColor+MainColorSpace.h>
#import <DEDevice/DEDeviceInfo.h>
#import <EditorLib/DEColorUsageStyleAndModel.h>
#import <EditorLib/DEStyleLibrary.h>
#import <EditorLib/DETextStyleConfigModel+Helpers.h>
#import <EditorModel/DEModel.h>
#import <Inspector/DEInspectorColorPalette.h>
#import <Inspector/DEInspectorColorStyleWell.h>
#import <Inspector/DEInspectorLabel.h>
#import <Inspector/DETableStylePickerController.h>
#import <Inspector/DETableStylePickerItem.h>
#import <Inspector/DETableStylePickerSection.h>
#import <Inspector/DETableStylePickerTitleSubtitleRowItem.h>
#import <Model/DEColorStyleModel.h>
#import <Model/DECommonPorts.h>
#import <Model/DEPatchModel.h>
#import <Model/DEPatchModel+Search.h>
#import <Model/DEPortModel.h>
#import <Model/DEValue.h>
#import <Utils/NSArray+DAdditions.h>
#import <ViewUtils/DEMultiParameterAction.h>
#import <ViewUtils/DEPopover.h>
#import <diamond/foundation/color_utils.h>

using namespace diamond::inspector;

@interface DEInspectorColorStyleRowController () <DETableStylePickerControllerDelegate>

@end

@implementation DEInspectorColorStyleRowController {
  DEInspectorColorStyleWell *_colorWell;
  DEInspectorLabel *_label;

  DEStyleLibrary *_styleLibrary;
  NSArray<DEColorUsageStyleAndModel *> *_colorStyles;
  DETextStyleConfigModel *_firstSelectedTextStyle;
  NSString *_platform;
  DEPopover *_popover;
  DETableStylePickerController *_picker;
  NSSet<NSString *> *_selectedColorIDs;
  DETableStylePickerTitleSubtitleRowItem *_sizingRow;
}

- (instancetype)initWithStyleLibrary:(DEStyleLibrary *)library
{
  self = [super init];
  if (!self) {
    return nil;
  }
  _styleLibrary = library;

  _colorWell = [[DEInspectorColorStyleWell alloc] initWithFrame:CGRectZero];
  _colorWell.mixed = NO;
  [_colorWell addTarget:self action:@selector(_colorWellTapped:) forControlEvents:DEControlEventMouseUpInside];

  _label = [[DEInspectorLabel alloc] initWithFrame:CGRectZero];

  _row.values = @[ _colorWell, _label ];

  return self;
}

- (NSArray<NSView *> *)keyViews
{
  return @[ _colorWell ];
}

- (void)onValuesChange:(NSDictionary<NSNumber *, DEValue *> *)values
{
  _colorWell.mixed = YES;
  _label.text = NSLocalizedString(@"\u2026", @""); // Shows a ... when values are mixed
  NSMutableSet<NSString *> *selectedColorIDs = [NSMutableSet set];
  [values enumerateKeysAndObjectsUsingBlock:^(NSNumber *key, DEValue *value, BOOL *stop) {
    [selectedColorIDs addObject:value.stringValue];
  }];
  _selectedColorIDs = selectedColorIDs;
}

- (void)onValueChange:(DEValue *)value
{
  _selectedColorIDs = [NSSet setWithObjects:value.stringValue, nil];
  _colorWell.mixed = NO;

  [self selectColorUsageIdentifier:[value stringValue]];
}

- (void)selectColorUsageIdentifier:(NSString *)identifier
{
  // We always reload _colorStyles because the textStyle may have changed which results
  // in different colors being available
  [self reloadAvailableColorStyles];

  for (DEColorUsageStyleAndModel *colorStyle in _colorStyles) {
    if ([colorStyle.usageStyle.identifier isEqualToString:identifier]) {
      _label.text = colorStyle.usageStyle.name;
      // Convert color for display
      NSColor *color = [NSColor colorWithRed:colorStyle.styleModel.redColor
                                       green:colorStyle.styleModel.greenColor
                                        blue:colorStyle.styleModel.blueColor
                                       alpha:colorStyle.styleModel.alpha];
      _colorWell.color = [DRColor convertToRGBGeneric:color];
      return;
    }
  }
}

- (void)onPortsChange
{
  [self reloadAvailableColorStyles];
}

- (void)reloadAvailableColorStyles
{
  NSArray<DEValue *> *designSystemValues = [self.patchInfoDelegate selectedDesignSystemValues];
  DEValue *designSystemValue = [designSystemValues firstObject];
  _platform = [self.patchInfoDelegate.device.platform copy];
  NSArray<NSString *> *textStyles =
    [[self.patchInfoDelegate selectedTextStyleValues] mapObjects:^(DEValue *value, NSUInteger index, BOOL *stop) {
      return value.stringValue ?: @"";
    }];

  _colorStyles = [_styleLibrary commonColorsForTextStyles:textStyles
                                           inDesignSystem:designSystemValue.stringValue
                                              forPlatform:_platform];

  DETypeKitModel *typeKitModel = [_styleLibrary systemWithIdentifier:designSystemValue.stringValue].typeKitModel;
  _firstSelectedTextStyle = typeKitModel.textStyles[textStyles.firstObject].platformStyles[_platform];

  if (_colorStyles.count > 0) {
    _colorWell.enabled = YES;
  } else {
    _label.text = NSLocalizedString(@"System Unsupported", @"System Unsupported");
    _colorWell.enabled = NO;
  }
}

- (void)onPortBindingsChange
{
  const BOOL bound = self.bindingInfo.isBound;
  const BOOL delegated = self.bindingInfo.isDelegated;
  _colorWell.enabled = !bound && !delegated && self.isEditable;
  _colorWell.backgroundColor = palette::background(bound, delegated);
  _colorWell.borderColor = palette::border(bound, delegated);
}

- (BOOL)rowSupportsPortPublishing:(DEInspectorRow *)row
{
  return NO; // Do not allow publishing Color Style rows
}

- (void)_colorWellTapped:(id)sender
{
  if (!_colorWell.enabled) {
    return;
  }

  [self reloadAvailableColorStyles];

  DETableStylePickerController *picker = [[DETableStylePickerController alloc] initWithNibName:nil bundle:nil];
  picker.delegate = self;
  [picker resizeToPreferredSize];
  _picker = picker;

  DEPopover *p = [DEPopover new];
  p.contentViewController = picker;
  p.behavior = NSPopoverBehaviorSemitransient; // Allow it to stay open while switching between apps
  _popover = p;

  [p showRelativeToRect:_colorWell.bounds ofView:_colorWell preferredEdge:NSRectEdgeMaxY];
}

- (void)itemPickedWithIdentifier:(NSString *)identifier
              inPickerController:(DETableStylePickerController *)pickerController
{
  DEColorUsageStyleAndModel *model =
    [_colorStyles de_firstObjectPassingTest:^BOOL(DEColorUsageStyleAndModel *obj, NSUInteger idx, BOOL *stop) {
      return [obj.usageStyle.identifier isEqualToString:identifier];
    }];
  if (!model) {
    return;
  }

  [[self de_sendAction] onColorStyleChange:model forPlatform:_platform rowController:self];
}

- (NSArray<DETableStylePickerSection *> *)contentForFilter:(NSString *)filter
                                        inPickerController:(DETableStylePickerController *)pickerController
{
  NSMutableArray<NSString *> *sectionNames = [NSMutableArray array];
  NSMutableDictionary<NSString *, NSMutableArray<DETableStylePickerItem *> *> *sectionItems =
    [NSMutableDictionary dictionary];

  NSString *lowercaseFilter = filter.lowercaseString;
  for (DEColorUsageStyleAndModel *colorStyle in _colorStyles) {
    if (lowercaseFilter.length > 0) {
      BOOL match = NO;
      match = match || [colorStyle.usageStyle.name.lowercaseString containsString:lowercaseFilter];
      match = match || [colorStyle.styleModel.title.lowercaseString containsString:lowercaseFilter];

      if (!match) {
        continue;
      }
    }

    NSString *sectionName = @""; // TODO: Make this real
    NSMutableArray<DETableStylePickerItem *> *items = sectionItems[sectionName];
    if (!items) {
      // This is the first item in this section that we have encountered
      [sectionNames addObject:sectionName];
      items = [NSMutableArray array];
      sectionItems[sectionName] = items;
    }

    [items addObject:[self _itemForColorStyleModel:colorStyle]];
  }

  // Now that we know all the items and which sections are present we collect them into immutable DETableStylePickerSection
  return [sectionNames map:^id(NSString *sectionName) {
    NSArray<DETableStylePickerItem *> *items = sectionItems[sectionName];
    if (items.count > 0) {
      return [[DETableStylePickerSection alloc] initWithTitle:sectionName items:items];
    }
    return nil;
  }];
}

- (DETableStylePickerTitleSubtitleRowItem *)sizingRow
{
  // We use the view itself to figure out each row size. We cache a single view for all sizing to avoid the creation/destruction of so many objects
  if (!_sizingRow) {
    _sizingRow = [DETableStylePickerTitleSubtitleRowItem new];
  }
  return _sizingRow;
}

- (DETableStylePickerItem *)_itemForColorStyleModel:(DEColorUsageStyleAndModel *)colorModel
{
  // Configure the item
  DETextStyleConfigModel *textStyle = _firstSelectedTextStyle;
  ItemConfigurationBlock configurationBlock = ^void(NSCollectionViewItem *item) {
    DETableStylePickerTitleSubtitleRowItem *rowItem = (DETableStylePickerTitleSubtitleRowItem *)item;

    NSColor *color = [NSColor colorWithRed:colorModel.styleModel.redColor
                                     green:colorModel.styleModel.greenColor
                                      blue:colorModel.styleModel.blueColor
                                     alpha:colorModel.styleModel.alpha];

    NSColor *backgroundColor = [self backgroundForTextColor:colorModel.styleModel];

    NSString *plainTitle = colorModel.usageStyle.name;
    // We try to use the same font as the first selected label, but that might be nil so we have a reasonable fallback
    NSMutableAttributedString *title = [[textStyle attributedStringWithText:plainTitle] mutableCopy];
    if (!title) {
      title = [[NSMutableAttributedString alloc] initWithString:plainTitle];
    }

    [title addAttributes:@{
      NSForegroundColorAttributeName : color,
      NSBackgroundColorAttributeName : backgroundColor,
    }
                   range:NSMakeRange(0, title.length)];

    rowItem.attributedTitle = title;

    rowItem.subtitle = colorModel.styleModel.title;
  };

  ItemSizingBlock sizingBlock = ^CGFloat(CGFloat width) {
    configurationBlock(self.sizingRow);
    return [self.sizingRow layoutAndReturnPreferredHeightForWidth:width];
  };

  return [[DETableStylePickerItem alloc]
        initWithIdentifier:colorModel.usageStyle.identifier
       collectionItemClass:[DETableStylePickerTitleSubtitleRowItem class]
    itemConfigurationBlock:configurationBlock
           itemSizingBlock:sizingBlock
         initiallySelected:[_selectedColorIDs containsObject:colorModel.usageStyle.identifier]];
}

- (NSColor *)backgroundForTextColor:(DEColorStyleModel *)color
{
  float luminance = diamond::engine::relativeLuminanceForColor(
    {(float)color.redColor, (float)color.greenColor, (float)color.blueColor, (float)color.alpha});

  if (luminance < 0.5) {
    return [NSColor whiteColor];
  } else {
    return [NSColor blackColor];
  }
}

@end
