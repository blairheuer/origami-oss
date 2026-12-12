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

#import "DEMigrationsMainLookup.h"

NS_ASSUME_NONNULL_BEGIN

@implementation DEMigrationsMainLookup {
  DEComposition *_composition;
  DIdentifierDictionary<DEValue *> *_staticValues;
  DIdentifierDictionary<DEResourceInfo *> *_resources;
}

- (instancetype)initWithComposition:(DEComposition *)composition
                       staticValues:(DIdentifierDictionary<DEValue *> *)staticValues
                          resources:(DIdentifierDictionary<DEResourceInfo *> *)resources
{
  self = [super init];
  if (!self) {
    return nil;
  }

  _composition = composition;
  _staticValues = staticValues;
  _resources = resources;

  return self;
}

- (nullable DEComponentAndValues *)documentComponentAndValuesForPrototype:(NSString *)prototype
{
  return [_composition documentComponentAndValuesForPrototype:prototype
                                            changedPortValues:@{}
                                           portValuesToRemove:nil
                                  basePortValuesBeforeChanges:_staticValues
                                              resourceHandler:^DEResourceInfo *_Nonnull(DEIdentifier resourceId) {
                                                return self->_resources[resourceId];
                                              }];
}

#pragma mark - MainLookup

- (nullable DEComponentAndValues *)componentAndValuesForInstance:(DEComponentInstance *)componentInstance
{
  if ([_composition documentComponentWithPrototype:componentInstance.prototype]) {
    return [self documentComponentAndValuesForPrototype:componentInstance.prototype];
  }
  return [_composition externalComponentWithPrototype:componentInstance.prototype];
}

- (nullable DEComponent *)componentForInstance:(nonnull DEComponentInstance *)componentInstance
{
  return [_composition documentComponentWithPrototype:componentInstance.prototype]
    ?: [_composition externalComponentWithPrototype:componentInstance.prototype].component;
}

@end

NS_ASSUME_NONNULL_END
