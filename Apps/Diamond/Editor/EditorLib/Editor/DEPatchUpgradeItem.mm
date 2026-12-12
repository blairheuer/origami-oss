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

#import "DEPatchUpgradeItem.h"

#import <DEReportObjC/DEReportObjC.h>
#import <ModelSupport/DEModelHash.h>

typedef NS_ENUM(NSUInteger, DEPatchUpgradeItemSubtype) {
  DEPatchUpgradeItemSubtypeCategory,
  DEPatchUpgradeItemSubtypePatchLibraryMain,
  DEPatchUpgradeItemSubtypeStyledSystemInfo,
  DEPatchUpgradeItemSubtypeColorStyleModel,
  DEPatchUpgradeItemSubtypeTextStyleModel,
};

NS_ASSUME_NONNULL_BEGIN

@interface DEPatchUpgradeItem ()
- (instancetype)initWithSubtype:(DEPatchUpgradeItemSubtype)subtype;
@end

@implementation DEPatchUpgradeItem {
  DEPatchUpgradeItemSubtype _subtype;
  NSString *_category_category;
  DEPatchLibraryMain *_patchLibraryMain_patchLibraryMain;
  DEStyledSystemInfo *_styledSystemInfo_styledSystemInfo;
  NSString *_styledSystemInfo_system;
  DEColorStyleModel *_colorStyleModel_colorStyleModel;
  DETextStyleModel *_textStyleModel_textStyleModel;
}

+ (instancetype)categoryWithCategory:(NSString *)category
{
  DEReportMustFixIfNil(category, @"Expected `category` to be non-nil");
  DEPatchUpgradeItem *object = [[self alloc] initWithSubtype:DEPatchUpgradeItemSubtypeCategory];
  object->_category_category = category;
  return object;
}

+ (instancetype)colorStyleModelWithColorStyleModel:(DEColorStyleModel *)colorStyleModel
{
  DEReportMustFixIfNil(colorStyleModel, @"Expected `colorStyleModel` to be non-nil");
  DEPatchUpgradeItem *object = [[self alloc] initWithSubtype:DEPatchUpgradeItemSubtypeColorStyleModel];
  object->_colorStyleModel_colorStyleModel = colorStyleModel;
  return object;
}

+ (instancetype)patchLibraryMainWithPatchLibraryMain:(DEPatchLibraryMain *)patchLibraryMain
{
  DEReportMustFixIfNil(patchLibraryMain, @"Expected `patchLibraryMain` to be non-nil");
  DEPatchUpgradeItem *object = [[self alloc] initWithSubtype:DEPatchUpgradeItemSubtypePatchLibraryMain];
  object->_patchLibraryMain_patchLibraryMain = patchLibraryMain;
  return object;
}

+ (instancetype)styledSystemInfoWithStyledSystemInfo:(DEStyledSystemInfo *)styledSystemInfo system:(NSString *)system
{
  DEReportMustFixIfNil(styledSystemInfo, @"Expected `styledSystemInfo` to be non-nil");
  DEReportMustFixIfNil(system, @"Expected `system` to be non-nil");
  DEPatchUpgradeItem *object = [[self alloc] initWithSubtype:DEPatchUpgradeItemSubtypeStyledSystemInfo];
  object->_styledSystemInfo_styledSystemInfo = styledSystemInfo;
  object->_styledSystemInfo_system = system;
  return object;
}

+ (instancetype)textStyleModelWithTextStyleModel:(DETextStyleModel *)textStyleModel
{
  DEReportMustFixIfNil(textStyleModel, @"Expected `textStyleModel` to be non-nil");
  DEPatchUpgradeItem *object = [[self alloc] initWithSubtype:DEPatchUpgradeItemSubtypeTextStyleModel];
  object->_textStyleModel_textStyleModel = textStyleModel;
  return object;
}

- (instancetype)initWithSubtype:(DEPatchUpgradeItemSubtype)subtype
{
  self = [super init];
  if (self) {
    _subtype = subtype;
  }
  return self;
}

- (id)copyWithZone:(nullable NSZone *)zone
{
  return self;
}

- (BOOL)isEqual:(id)object
{
  if (self == object) {
    return YES;
  }
  if (![object isKindOfClass:[DEPatchUpgradeItem class]]) {
    return NO;
  }
  DEPatchUpgradeItem *other = object;
  if (_subtype != other->_subtype) {
    return NO;
  }
  switch (_subtype) {
    case DEPatchUpgradeItemSubtypeCategory:
      return DEModelObjectsEqual(_category_category, other->_category_category);
    case DEPatchUpgradeItemSubtypePatchLibraryMain:
      return DEModelObjectsEqual(_patchLibraryMain_patchLibraryMain, other->_patchLibraryMain_patchLibraryMain);
    case DEPatchUpgradeItemSubtypeStyledSystemInfo:
      return DEModelObjectsEqual(_styledSystemInfo_styledSystemInfo, other->_styledSystemInfo_styledSystemInfo) &&
        DEModelObjectsEqual(_styledSystemInfo_system, other->_styledSystemInfo_system);
    case DEPatchUpgradeItemSubtypeColorStyleModel:
      return DEModelObjectsEqual(_colorStyleModel_colorStyleModel, other->_colorStyleModel_colorStyleModel);
    case DEPatchUpgradeItemSubtypeTextStyleModel:
      return DEModelObjectsEqual(_textStyleModel_textStyleModel, other->_textStyleModel_textStyleModel);
    default:
      DEReportMustFix(@"Unknown DEPatchUpgradeItem subtype: %tu", static_cast<NSUInteger>(_subtype));
      return NO;
  }
}

- (NSUInteger)hash
{
  NSUInteger hash = DEModelHashCombine(0, static_cast<NSUInteger>(_subtype));
  switch (_subtype) {
    case DEPatchUpgradeItemSubtypeCategory:
      return DEModelHashCombine(hash, _category_category.hash);
    case DEPatchUpgradeItemSubtypePatchLibraryMain:
      return DEModelHashCombine(hash, _patchLibraryMain_patchLibraryMain.hash);
    case DEPatchUpgradeItemSubtypeStyledSystemInfo:
      hash = DEModelHashCombine(hash, _styledSystemInfo_styledSystemInfo.hash);
      return DEModelHashCombine(hash, _styledSystemInfo_system.hash);
    case DEPatchUpgradeItemSubtypeColorStyleModel:
      return DEModelHashCombine(hash, _colorStyleModel_colorStyleModel.hash);
    case DEPatchUpgradeItemSubtypeTextStyleModel:
      return DEModelHashCombine(hash, _textStyleModel_textStyleModel.hash);
    default:
      DEReportMustFix(@"Unknown DEPatchUpgradeItem subtype: %tu", static_cast<NSUInteger>(_subtype));
      return hash;
  }
}

- (NSString *)description
{
  switch (_subtype) {
    case DEPatchUpgradeItemSubtypeCategory:
      return
        [NSString stringWithFormat:@"%@ - category \n\t category: %@; \n", [super description], _category_category];
    case DEPatchUpgradeItemSubtypePatchLibraryMain:
      return [NSString stringWithFormat:@"%@ - patchLibraryMain \n\t patchLibraryMain: %@; \n",
                                        [super description],
                                        _patchLibraryMain_patchLibraryMain];
    case DEPatchUpgradeItemSubtypeStyledSystemInfo:
      return [NSString stringWithFormat:@"%@ - styledSystemInfo \n\t styledSystemInfo: %@; \n\t system: %@; \n",
                                        [super description],
                                        _styledSystemInfo_styledSystemInfo,
                                        _styledSystemInfo_system];
    case DEPatchUpgradeItemSubtypeColorStyleModel:
      return [NSString stringWithFormat:@"%@ - colorStyleModel \n\t colorStyleModel: %@; \n",
                                        [super description],
                                        _colorStyleModel_colorStyleModel];
    case DEPatchUpgradeItemSubtypeTextStyleModel:
      return [NSString stringWithFormat:@"%@ - textStyleModel \n\t textStyleModel: %@; \n",
                                        [super description],
                                        _textStyleModel_textStyleModel];
    default:
      DEReportMustFix(@"Unknown DEPatchUpgradeItem subtype: %tu", static_cast<NSUInteger>(_subtype));
      return [super description];
  }
}

- (void)matchCategory:(nullable NS_NOESCAPE DEPatchUpgradeItemCategoryMatchHandler)categoryMatchHandler
     patchLibraryMain:(nullable NS_NOESCAPE DEPatchUpgradeItemPatchLibraryMainMatchHandler)patchLibraryMainMatchHandler
     styledSystemInfo:(nullable NS_NOESCAPE DEPatchUpgradeItemStyledSystemInfoMatchHandler)styledSystemInfoMatchHandler
      colorStyleModel:(nullable NS_NOESCAPE DEPatchUpgradeItemColorStyleModelMatchHandler)colorStyleModelMatchHandler
       textStyleModel:(nullable NS_NOESCAPE DEPatchUpgradeItemTextStyleModelMatchHandler)textStyleModelMatchHandler
{
  switch (_subtype) {
    case DEPatchUpgradeItemSubtypeCategory:
      if (categoryMatchHandler) {
        categoryMatchHandler(_category_category);
      }
      return;
    case DEPatchUpgradeItemSubtypePatchLibraryMain:
      if (patchLibraryMainMatchHandler) {
        patchLibraryMainMatchHandler(_patchLibraryMain_patchLibraryMain);
      }
      return;
    case DEPatchUpgradeItemSubtypeStyledSystemInfo:
      if (styledSystemInfoMatchHandler) {
        styledSystemInfoMatchHandler(_styledSystemInfo_styledSystemInfo, _styledSystemInfo_system);
      }
      return;
    case DEPatchUpgradeItemSubtypeColorStyleModel:
      if (colorStyleModelMatchHandler) {
        colorStyleModelMatchHandler(_colorStyleModel_colorStyleModel);
      }
      return;
    case DEPatchUpgradeItemSubtypeTextStyleModel:
      if (textStyleModelMatchHandler) {
        textStyleModelMatchHandler(_textStyleModel_textStyleModel);
      }
      return;
    default:
      DEReportMustFix(@"Unknown DEPatchUpgradeItem subtype: %tu", static_cast<NSUInteger>(_subtype));
      return;
  }
}

@end

NS_ASSUME_NONNULL_END
