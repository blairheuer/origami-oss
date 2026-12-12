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

#import "DESoftKeyboardProps.h"

#import <DEReportObjC/DEReportObjC.h>
#import <ModelSupport/DEModelHash.h>

NS_ASSUME_NONNULL_BEGIN

@implementation DESoftKeyboardProps

- (instancetype)initWithKey:(NSString *)key
                       type:(NSString *)type
                    subtype:(NSString *)subtype
                orientation:(NSString *)orientation
                      theme:(NSString *)theme
        spellcheckBoxHeight:(CGFloat)spellcheckBoxHeight
                 deviceType:(DESoftKeyboardDeviceType)deviceType
{
  DEReportMustFixIfNil(key, @"Expected `key` to be non-nil");
  DEReportMustFixIfNil(type, @"Expected `type` to be non-nil");
  DEReportMustFixIfNil(subtype, @"Expected `subtype` to be non-nil");
  DEReportMustFixIfNil(orientation, @"Expected `orientation` to be non-nil");
  DEReportMustFixIfNil(theme, @"Expected `theme` to be non-nil");
  self = [super init];
  if (self) {
    _key = [key copy];
    _type = [type copy];
    _subtype = [subtype copy];
    _orientation = [orientation copy];
    _theme = [theme copy];
    _spellcheckBoxHeight = spellcheckBoxHeight;
    _deviceType = deviceType;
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
  if (![object isKindOfClass:[DESoftKeyboardProps class]]) {
    return NO;
  }
  DESoftKeyboardProps *other = object;
  return DEModelObjectsEqual(_key, other->_key) && DEModelObjectsEqual(_type, other->_type) &&
    DEModelObjectsEqual(_subtype, other->_subtype) && DEModelObjectsEqual(_orientation, other->_orientation) &&
    DEModelObjectsEqual(_theme, other->_theme) && _spellcheckBoxHeight == other->_spellcheckBoxHeight &&
    _deviceType == other->_deviceType;
}

- (NSUInteger)hash
{
  NSUInteger hash = DEModelHashCombine(0, _key.hash);
  hash = DEModelHashCombine(hash, _type.hash);
  hash = DEModelHashCombine(hash, _subtype.hash);
  hash = DEModelHashCombine(hash, _orientation.hash);
  hash = DEModelHashCombine(hash, _theme.hash);
  hash = DEModelHashCombine(hash, DEModelHashCGFloat(_spellcheckBoxHeight));
  return DEModelHashCombine(hash, _deviceType);
}

- (NSString *)description
{
  return [NSString
    stringWithFormat:
      @"%@ - \n\t key: %@; \n\t type: %@; \n\t subtype: %@; \n\t orientation: %@; \n\t theme: %@; \n\t spellcheckBoxHeight: %f; \n\t deviceType: %lu; \n",
      [super description],
      _key,
      _type,
      _subtype,
      _orientation,
      _theme,
      static_cast<double>(_spellcheckBoxHeight),
      static_cast<unsigned long>(_deviceType)];
}

@end

NS_ASSUME_NONNULL_END
