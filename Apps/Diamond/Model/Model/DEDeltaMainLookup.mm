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

#import "DEDeltaMainLookup.h"

#import <Model/DEPatchModel.h>

NS_ASSUME_NONNULL_BEGIN

@implementation DEDeltaMainLookup {
  id<DEMainLookup> _baseMainLookup;
  NSDictionary<NSString *, DEComponentAndValues *> *_insertedComponents;
  NSDictionary<NSString *, DEComponent *> *_changedComponents;
  NSDictionary<NSString *, DEExternalComponent *> *_changedExternalComponents;
  NSSet<NSString *> *_deletedComponents;
}

- (instancetype)initWithBaseMainLookup:(id<DEMainLookup>)baseMainLookup
                    insertedComponents:(NSDictionary<NSString *, DEComponentAndValues *> *)insertedComponents
                     changedComponents:(NSDictionary<NSString *, DEComponent *> *)changedComponents
             changedExternalComponents:(NSDictionary<NSString *, DEExternalComponent *> *)changedExternalComponents
                     deletedComponents:(NSSet<NSString *> *)deletedComponents
{
  self = [super init];
  if (self) {
    _baseMainLookup = baseMainLookup;
    _insertedComponents = insertedComponents;
    _changedComponents = changedComponents;
    _changedExternalComponents = changedExternalComponents;
    _deletedComponents = deletedComponents;
  }
  return self;
}

- (nullable DEComponent *)componentForInstance:(DEComponentInstance *)componentInstance
{
  NSString *const prototype = componentInstance.prototype;
  if ([_deletedComponents containsObject:prototype]) {
    return nil;
  }
  return _changedExternalComponents[prototype].component ?: _insertedComponents[prototype].component ?: [_baseMainLookup componentForInstance:componentInstance];
}

- (nullable DEComponentAndValues *)componentAndValuesForInstance:(DEComponentInstance *)componentInstance
{
  NSString *const prototype = componentInstance.prototype;
  if ([_deletedComponents containsObject:prototype]) {
    return nil;
  }
  return _changedExternalComponents[prototype] ?: _insertedComponents[prototype] ?: [_baseMainLookup componentAndValuesForInstance:componentInstance];
}

@end

NS_ASSUME_NONNULL_END
