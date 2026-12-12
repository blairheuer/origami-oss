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

#import "DETypeKitModel.h"

#import <DEReportObjC/DEReportObjC.h>
#import <Model/DETextStyleCategory.h>
#import <Model/DETextStyleModel.h>
#import <ModelSupport/DEModelHash.h>

NS_ASSUME_NONNULL_BEGIN

@implementation DETypeKitModel

- (instancetype)initWithVersion:(NSUInteger)version
            textStyleCategories:(NSArray<DETextStyleCategory *> *)textStyleCategories
                     textStyles:(NSDictionary<NSString *, DETextStyleModel *> *)textStyles
             supportedPlatforms:(NSSet<NSString *> *)supportedPlatforms
{
  DEReportMustFixIfNil(textStyleCategories, @"Expected `textStyleCategories` to be non-nil");
  DEReportMustFixIfNil(textStyles, @"Expected `textStyles` to be non-nil");
  DEReportMustFixIfNil(supportedPlatforms, @"Expected `supportedPlatforms` to be non-nil");
  self = [super init];
  if (self) {
    _version = version;
    _textStyleCategories = [textStyleCategories copy];
    _textStyles = [textStyles copy];
    _supportedPlatforms = [supportedPlatforms copy];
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
  if (![object isKindOfClass:[DETypeKitModel class]]) {
    return NO;
  }
  DETypeKitModel *other = object;
  return _version == other->_version && DEModelObjectsEqual(_textStyleCategories, other->_textStyleCategories) &&
    DEModelObjectsEqual(_textStyles, other->_textStyles) &&
    DEModelObjectsEqual(_supportedPlatforms, other->_supportedPlatforms);
}

- (NSUInteger)hash
{
  NSUInteger hash = DEModelHashCombine(0, _version);
  hash = DEModelHashCombine(hash, _textStyleCategories.hash);
  hash = DEModelHashCombine(hash, _textStyles.hash);
  return DEModelHashCombine(hash, _supportedPlatforms.hash);
}

- (NSString *)description
{
  return [NSString
    stringWithFormat:
      @"%@ - \n\t version: %tu; \n\t textStyleCategories: %@; \n\t textStyles: %@; \n\t supportedPlatforms: %@; \n",
      [super description],
      _version,
      _textStyleCategories,
      _textStyles,
      _supportedPlatforms];
}

@end

NS_ASSUME_NONNULL_END
