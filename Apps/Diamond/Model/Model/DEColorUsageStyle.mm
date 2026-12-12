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

#import "DEColorUsageStyle.h"

#import <DEReportObjC/DEReportObjC.h>
#import <ModelSupport/DEModelHash.h>

NS_ASSUME_NONNULL_BEGIN

@implementation DEColorUsageStyle

- (instancetype)initWithIdentifier:(NSString *)identifier
                              name:(NSString *)name
                   colorIdentifier:(NSString *)colorIdentifier
{
  DEReportMustFixIfNil(identifier, @"Expected `identifier` to be non-nil");
  DEReportMustFixIfNil(name, @"Expected `name` to be non-nil");
  DEReportMustFixIfNil(colorIdentifier, @"Expected `colorIdentifier` to be non-nil");
  self = [super init];
  if (self) {
    _identifier = [identifier copy];
    _name = [name copy];
    _colorIdentifier = [colorIdentifier copy];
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
  if (![object isKindOfClass:[DEColorUsageStyle class]]) {
    return NO;
  }
  DEColorUsageStyle *other = object;
  return DEModelObjectsEqual(_identifier, other->_identifier) && DEModelObjectsEqual(_name, other->_name) &&
    DEModelObjectsEqual(_colorIdentifier, other->_colorIdentifier);
}

- (NSUInteger)hash
{
  NSUInteger hash = DEModelHashCombine(0, _identifier.hash);
  hash = DEModelHashCombine(hash, _name.hash);
  return DEModelHashCombine(hash, _colorIdentifier.hash);
}

- (NSString *)description
{
  return [NSString stringWithFormat:@"%@ - \n\t identifier: %@; \n\t name: %@; \n\t colorIdentifier: %@; \n",
                                    [super description],
                                    _identifier,
                                    _name,
                                    _colorIdentifier];
}

@end

NS_ASSUME_NONNULL_END
