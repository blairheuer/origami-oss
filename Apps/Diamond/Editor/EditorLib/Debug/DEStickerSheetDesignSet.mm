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

#import "DEStickerSheetDesignSet.h"

@implementation DEStickerSheetDesignSet

+ (instancetype)newWithName:(NSString *)name components:(NSArray<DEStickerSheetComponent *> *)components
{
  DEStickerSheetDesignSet *const system = [[self alloc] init];
  system->_name = name;
  system->_components = components;
  return system;
}

- (id)copyWithZone:(NSZone *)zone
{
  // We render design systems in different contexts side by side
  // so we need to be able to make copies to have multiple view/component instances.
  return [self.class newWithName:_name components:[[NSArray alloc] initWithArray:_components copyItems:YES]];
}

@end
