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

#import "DEComponentUnlinkInfo.h"

#import <Model/DEPatchModel.h>
#import <ModelSupport/DEModelHash.h>

NS_ASSUME_NONNULL_BEGIN

@implementation DEComponentUnlinkInfo

- (instancetype)initWithInstance:(nullable DEComponentInstance *)instance
             containerToUnlinkIn:(nullable DEPatchContainer *)containerToUnlinkIn
{
  self = [super init];
  if (self) {
    _instance = [instance copy];
    _containerToUnlinkIn = [containerToUnlinkIn copy];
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
  if (![object isKindOfClass:[DEComponentUnlinkInfo class]]) {
    return NO;
  }
  DEComponentUnlinkInfo *other = object;
  return DEModelObjectsEqual(_instance, other->_instance) &&
    DEModelObjectsEqual(_containerToUnlinkIn, other->_containerToUnlinkIn);
}

- (NSUInteger)hash
{
  NSUInteger hash = DEModelHashCombine(0, _instance.hash);
  return DEModelHashCombine(hash, _containerToUnlinkIn.hash);
}

- (NSString *)description
{
  return [NSString stringWithFormat:@"%@ - \n\t instance: %@; \n\t containerToUnlinkIn: %@; \n",
                                    [super description],
                                    _instance,
                                    _containerToUnlinkIn];
}

@end

NS_ASSUME_NONNULL_END
