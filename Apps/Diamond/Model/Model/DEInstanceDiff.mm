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

#import "DEInstanceDiff.h"

#import <Model/DEPatchModel.h>

NS_ASSUME_NONNULL_BEGIN

@implementation DEInstanceDiff

+ (nullable instancetype)diffChangesFromInstance:(DEPatchInstance *)oldInstance
                                      toInstance:(DEPatchInstance *)updatedInstance
{
  if (oldInstance && oldInstance.identifier != updatedInstance.identifier) {
    // We can't diff two instances that aren't actually the same
    return nil;
  }

  DEInstanceDiff *diff = [[self alloc] initWithChangesFromInstance:oldInstance toInstance:updatedInstance];
  return diff;
}

- (nullable instancetype)initWithChangesFromInstance:(DEPatchInstance *)oldInstance
                                          toInstance:(DEPatchInstance *)updatedInstance
{
  self = [super init];
  if (!self) {
    return nil;
  }

  _oldInstance = [oldInstance copy];
  _updatedInstance = [updatedInstance copy];
  _didAnythingChange = ![oldInstance isEqual:updatedInstance];

  return self;
}

- (instancetype)copyWithZone:(nullable NSZone *)zone
{
  return self;
}

@end

NS_ASSUME_NONNULL_END
