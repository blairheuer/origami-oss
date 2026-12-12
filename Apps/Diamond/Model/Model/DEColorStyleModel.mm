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

#import "DEColorStyleModel.h"

#import <DEReportObjC/DEReportObjC.h>
#import <ModelSupport/DEModelHash.h>

NS_ASSUME_NONNULL_BEGIN

@implementation DEColorStyleModel

- (instancetype)initWithIdentifier:(NSString *)identifier
                             title:(NSString *)title
                               hex:(NSString *)hex
                          redColor:(CGFloat)redColor
                        greenColor:(CGFloat)greenColor
                         blueColor:(CGFloat)blueColor
                             alpha:(CGFloat)alpha
{
  DEReportMustFixIfNil(identifier, @"Expected `identifier` to be non-nil");
  DEReportMustFixIfNil(title, @"Expected `title` to be non-nil");
  DEReportMustFixIfNil(hex, @"Expected `hex` to be non-nil");
  self = [super init];
  if (self) {
    _identifier = [identifier copy];
    _title = [title copy];
    _hex = [hex copy];
    _redColor = redColor;
    _greenColor = greenColor;
    _blueColor = blueColor;
    _alpha = alpha;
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
  if (![object isKindOfClass:[DEColorStyleModel class]]) {
    return NO;
  }
  DEColorStyleModel *other = object;
  return DEModelObjectsEqual(_identifier, other->_identifier) && DEModelObjectsEqual(_title, other->_title) &&
    DEModelObjectsEqual(_hex, other->_hex) && _redColor == other->_redColor && _greenColor == other->_greenColor &&
    _blueColor == other->_blueColor && _alpha == other->_alpha;
}

- (NSUInteger)hash
{
  NSUInteger hash = DEModelHashCombine(0, _identifier.hash);
  hash = DEModelHashCombine(hash, _title.hash);
  hash = DEModelHashCombine(hash, _hex.hash);
  hash = DEModelHashCombine(hash, DEModelHashCGFloat(_redColor));
  hash = DEModelHashCombine(hash, DEModelHashCGFloat(_greenColor));
  hash = DEModelHashCombine(hash, DEModelHashCGFloat(_blueColor));
  return DEModelHashCombine(hash, DEModelHashCGFloat(_alpha));
}

- (NSString *)description
{
  return [NSString
    stringWithFormat:
      @"%@ - \n\t identifier: %@; \n\t title: %@; \n\t hex: %@; \n\t redColor: %f; \n\t greenColor: %f; \n\t blueColor: %f; \n\t alpha: %f; \n",
      [super description],
      _identifier,
      _title,
      _hex,
      _redColor,
      _greenColor,
      _blueColor,
      _alpha];
}

@end

NS_ASSUME_NONNULL_END
