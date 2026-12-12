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

#import "DESystemSemanticVersionModel.h"

#import <ModelSupport/DEModelHash.h>

@implementation DESystemSemanticVersionModel

- (instancetype)initWithMajor:(NSUInteger)major minor:(NSUInteger)minor revision:(NSUInteger)revision
{
  self = [super init];
  if (self) {
    _major = major;
    _minor = minor;
    _revision = revision;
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
  if (![object isKindOfClass:[DESystemSemanticVersionModel class]]) {
    return NO;
  }
  DESystemSemanticVersionModel *other = object;
  return _major == other->_major && _minor == other->_minor && _revision == other->_revision;
}

- (NSUInteger)hash
{
  NSUInteger hash = DEModelHashCombine(0, _major);
  hash = DEModelHashCombine(hash, _minor);
  return DEModelHashCombine(hash, _revision);
}

- (NSString *)description
{
  return [NSString stringWithFormat:@"%@ - \n\t major: %lu; \n\t minor: %lu; \n\t revision: %lu; \n",
                                    [super description],
                                    static_cast<unsigned long>(_major),
                                    static_cast<unsigned long>(_minor),
                                    static_cast<unsigned long>(_revision)];
}

@end
