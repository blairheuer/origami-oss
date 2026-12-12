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

#import "DETableStylePickerItem.h"

@implementation DETableStylePickerItem

- (instancetype)initWithIdentifier:(NSString *)identifier
               collectionItemClass:(Class)collectionItemClass
            itemConfigurationBlock:(ItemConfigurationBlock)itemConfigurationBlock
                   itemSizingBlock:(ItemSizingBlock)itemSizingBlock
                 initiallySelected:(BOOL)initiallySelected
{
  self = [super init];
  if (!self) {
    return nil;
  }

  _identifier = [identifier copy];
  _collectionItemClass = collectionItemClass;
  _itemConfigurationBlock = itemConfigurationBlock;
  _itemSizingBlock = itemSizingBlock;
  _cachedHeight = -1;
  _initiallySelected = initiallySelected;

  return self;
}

@end
