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

#import "DETextStyleModel.h"

#import <DEReportObjC/DEReportObjC.h>
#import <Model/DETextStyleConfigModel.h>
#import <ModelSupport/DEModelHash.h>

NS_ASSUME_NONNULL_BEGIN

@implementation DETextStyleModel

- (instancetype)initWithIdentifier:(NSString *)identifier
                             title:(NSString *)title
                   supportedColors:(NSArray<NSString *> *)supportedColors
                    platformStyles:(NSDictionary<NSString *, DETextStyleConfigModel *> *)platformStyles
{
  DEReportMustFixIfNil(identifier, @"Expected `identifier` to be non-nil");
  DEReportMustFixIfNil(title, @"Expected `title` to be non-nil");
  DEReportMustFixIfNil(supportedColors, @"Expected `supportedColors` to be non-nil");
  DEReportMustFixIfNil(platformStyles, @"Expected `platformStyles` to be non-nil");
  self = [super init];
  if (self) {
    _identifier = [identifier copy];
    _title = [title copy];
    _supportedColors = [supportedColors copy];
    _platformStyles = [platformStyles copy];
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
  if (![object isKindOfClass:[DETextStyleModel class]]) {
    return NO;
  }
  DETextStyleModel *other = object;
  return DEModelObjectsEqual(_identifier, other->_identifier) && DEModelObjectsEqual(_title, other->_title) &&
    DEModelObjectsEqual(_supportedColors, other->_supportedColors) &&
    DEModelObjectsEqual(_platformStyles, other->_platformStyles);
}

- (NSUInteger)hash
{
  NSUInteger hash = DEModelHashCombine(0, _identifier.hash);
  hash = DEModelHashCombine(hash, _title.hash);
  hash = DEModelHashCombine(hash, _supportedColors.hash);
  return DEModelHashCombine(hash, _platformStyles.hash);
}

- (NSString *)description
{
  return [NSString
    stringWithFormat:@"%@ - \n\t identifier: %@; \n\t title: %@; \n\t supportedColors: %@; \n\t platformStyles: %@; \n",
                     [super description],
                     _identifier,
                     _title,
                     _supportedColors,
                     _platformStyles];
}

@end

NS_ASSUME_NONNULL_END
