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

#import "DEPatchPlatformModel.h"

#import <DEReportObjC/DEReportObjC.h>
#import <ModelSupport/DEModelHash.h>

NS_ASSUME_NONNULL_BEGIN

@implementation DEPatchPlatformModel

- (instancetype)initWithPlatform:(NSString *)platform displayName:(NSString *)displayName
{
  DEReportMustFixIfNil(platform, @"Expected `platform` to be non-nil");
  DEReportMustFixIfNil(displayName, @"Expected `displayName` to be non-nil");
  self = [super init];
  if (self) {
    _platform = [platform copy];
    _displayName = [displayName copy];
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
  if (![object isKindOfClass:[DEPatchPlatformModel class]]) {
    return NO;
  }
  DEPatchPlatformModel *other = object;
  return DEModelObjectsEqual(_platform, other->_platform) && DEModelObjectsEqual(_displayName, other->_displayName);
}

- (NSUInteger)hash
{
  NSUInteger hash = DEModelHashCombine(0, _platform.hash);
  return DEModelHashCombine(hash, _displayName.hash);
}

- (NSString *)description
{
  return [NSString
    stringWithFormat:@"%@ - \n\t platform: %@; \n\t displayName: %@; \n", [super description], _platform, _displayName];
}

@end

NS_ASSUME_NONNULL_END
