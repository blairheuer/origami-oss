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

#import "DEComponentDetailsRowItem.h"

#import <ModelSupport/DEModelHash.h>
#import <ViewUtils/DEComponentDetailSection.h>

NS_ASSUME_NONNULL_BEGIN

@implementation DEComponentDetailsRowItem

- (instancetype)initWithIdentifier:(NSUInteger)identifier
                           rowType:(DEDetailsRowType)rowType
                   flattenChildren:(BOOL)flattenChildren
                           section:(nullable DEComponentDetailSection *)section
                              item:(nullable id)item
                itemIndexInSection:(NSUInteger)itemIndexInSection
                              rows:(nullable NSArray<DEComponentDetailsRowItem *> *)rows
{
  self = [super init];
  if (self) {
    _identifier = identifier;
    _rowType = rowType;
    _flattenChildren = flattenChildren;
    _section = [section copy];
    _item = [item copy];
    _itemIndexInSection = itemIndexInSection;
    _rows = [rows copy];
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
  if (![object isKindOfClass:[DEComponentDetailsRowItem class]]) {
    return NO;
  }
  DEComponentDetailsRowItem *other = object;
  return _identifier == other->_identifier && _rowType == other->_rowType &&
    _flattenChildren == other->_flattenChildren && DEModelObjectsEqual(_section, other->_section) &&
    DEModelObjectsEqual(_item, other->_item) && _itemIndexInSection == other->_itemIndexInSection &&
    DEModelObjectsEqual(_rows, other->_rows);
}

- (NSUInteger)hash
{
  NSUInteger hash = DEModelHashCombine(0, _identifier);
  hash = DEModelHashCombine(hash, static_cast<NSUInteger>(_rowType));
  hash = DEModelHashCombine(hash, _flattenChildren);
  hash = DEModelHashCombine(hash, _section.hash);
  hash = DEModelHashCombine(hash, [_item hash]);
  hash = DEModelHashCombine(hash, _itemIndexInSection);
  return DEModelHashCombine(hash, _rows.hash);
}

- (NSString *)description
{
  return [NSString
    stringWithFormat:
      @"%@ - \n\t identifier: %lu; \n\t rowType: %ld; \n\t flattenChildren: %d; \n\t section: %@; \n\t item: %@; \n\t itemIndexInSection: %lu; \n\t rows: %@; \n",
      [super description],
      static_cast<unsigned long>(_identifier),
      static_cast<long>(_rowType),
      _flattenChildren,
      _section,
      _item,
      static_cast<unsigned long>(_itemIndexInSection),
      _rows];
}

@end

NS_ASSUME_NONNULL_END
