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

#import "DEWelcomeWindowSidebarSectionItem.h"

#import <DEReportObjC/DEReportObjC.h>
#import <ModelSupport/DEModelHash.h>

NS_ASSUME_NONNULL_BEGIN

@implementation DEWelcomeWindowSidebarSectionItem

- (instancetype)initWithTitle:(NSString *)title
                  buttonTitle:(nullable NSString *)buttonTitle
                        items:(NSArray<DEWelcomeWindowSidebarItem *> *)items
                      section:(DEWelcomeWindowSection)section
{
  DEReportMustFixIfNil(title, @"Expected `title` to be non-nil");
  DEReportMustFixIfNil(items, @"Expected `items` to be non-nil");
  self = [super init];
  if (self) {
    _title = [title copy];
    _buttonTitle = [buttonTitle copy];
    _items = [items copy];
    _section = section;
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
  if (![object isKindOfClass:[DEWelcomeWindowSidebarSectionItem class]]) {
    return NO;
  }
  DEWelcomeWindowSidebarSectionItem *other = object;
  return DEModelObjectsEqual(_title, other->_title) && DEModelObjectsEqual(_buttonTitle, other->_buttonTitle) &&
    DEModelObjectsEqual(_items, other->_items) && _section == other->_section;
}

- (NSUInteger)hash
{
  NSUInteger hash = DEModelHashCombine(0, _title.hash);
  hash = DEModelHashCombine(hash, _buttonTitle.hash);
  hash = DEModelHashCombine(hash, _items.hash);
  return DEModelHashCombine(hash, static_cast<NSUInteger>(_section));
}

- (NSString *)description
{
  return [NSString stringWithFormat:@"%@ - \n\t title: %@; \n\t buttonTitle: %@; \n\t items: %@; \n\t section: %ld; \n",
                                    [super description],
                                    _title,
                                    _buttonTitle,
                                    _items,
                                    static_cast<long>(_section)];
}

@end

NS_ASSUME_NONNULL_END
