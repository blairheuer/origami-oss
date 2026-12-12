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

#import "DESelectedDevice.h"

#import <DEReportObjC/DEReportObjC.h>
#import <ModelSupport/DEModelHash.h>

NS_ASSUME_NONNULL_BEGIN

@implementation DESelectedDevice

- (instancetype)initWithKey:(NSString *)key
                 screenSize:(CGSize)screenSize
                screenScale:(CGFloat)screenScale
                   platform:(nullable NSString *)platform
                 deviceType:(nullable NSString *)deviceType
           deviceIdentifier:(nullable NSString *)deviceIdentifier
{
  DEReportMustFixIfNil(key, @"Expected `key` to be non-nil");
  self = [super init];
  if (self) {
    _key = [key copy];
    _screenSize = screenSize;
    _screenScale = screenScale;
    _platform = [platform copy];
    _deviceType = [deviceType copy];
    _deviceIdentifier = [deviceIdentifier copy];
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
  if (![object isKindOfClass:[DESelectedDevice class]]) {
    return NO;
  }
  DESelectedDevice *other = object;
  return DEModelObjectsEqual(_key, other->_key) && CGSizeEqualToSize(_screenSize, other->_screenSize) &&
    _screenScale == other->_screenScale && DEModelObjectsEqual(_platform, other->_platform) &&
    DEModelObjectsEqual(_deviceType, other->_deviceType) &&
    DEModelObjectsEqual(_deviceIdentifier, other->_deviceIdentifier);
}

- (NSUInteger)hash
{
  NSUInteger hash = DEModelHashCombine(0, _key.hash);
  hash = DEModelHashCombine(hash, DEModelHashSize(_screenSize));
  hash = DEModelHashCombine(hash, DEModelHashCGFloat(_screenScale));
  hash = DEModelHashCombine(hash, _platform.hash);
  hash = DEModelHashCombine(hash, _deviceType.hash);
  return DEModelHashCombine(hash, _deviceIdentifier.hash);
}

- (NSString *)description
{
  return [NSString
    stringWithFormat:
      @"%@ - \n\t key: %@; \n\t screenSize: {%g, %g}; \n\t screenScale: %g; \n\t platform: %@; \n\t deviceType: %@; \n\t deviceIdentifier: %@; \n",
      [super description],
      _key,
      static_cast<double>(_screenSize.width),
      static_cast<double>(_screenSize.height),
      static_cast<double>(_screenScale),
      _platform,
      _deviceType,
      _deviceIdentifier];
}

@end

NS_ASSUME_NONNULL_END
