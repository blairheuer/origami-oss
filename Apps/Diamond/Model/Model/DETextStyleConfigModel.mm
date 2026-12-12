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

#import "DETextStyleConfigModel.h"

#import <DEReportObjC/DEReportObjC.h>
#import <ModelSupport/DEModelHash.h>

NS_ASSUME_NONNULL_BEGIN

@implementation DETextStyleConfigModel

- (instancetype)initWithIdentifier:(NSString *)identifier
                          platform:(NSString *)platform
                             title:(NSString *)title
                          fontName:(NSString *)fontName
                            weight:(NSString *)weight
                          fontSize:(CGFloat)fontSize
                       lineSpacing:(CGFloat)lineSpacing
                  characterSpacing:(CGFloat)characterSpacing
           overrideSupportedColors:(NSArray<NSString *> *)overrideSupportedColors
{
  DEReportMustFixIfNil(identifier, @"Expected `identifier` to be non-nil");
  DEReportMustFixIfNil(platform, @"Expected `platform` to be non-nil");
  DEReportMustFixIfNil(title, @"Expected `title` to be non-nil");
  DEReportMustFixIfNil(fontName, @"Expected `fontName` to be non-nil");
  DEReportMustFixIfNil(weight, @"Expected `weight` to be non-nil");
  DEReportMustFixIfNil(overrideSupportedColors, @"Expected `overrideSupportedColors` to be non-nil");
  self = [super init];
  if (self) {
    _identifier = [identifier copy];
    _platform = [platform copy];
    _title = [title copy];
    _fontName = [fontName copy];
    _weight = [weight copy];
    _fontSize = fontSize;
    _lineSpacing = lineSpacing;
    _characterSpacing = characterSpacing;
    _overrideSupportedColors = [overrideSupportedColors copy];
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
  if (![object isKindOfClass:[DETextStyleConfigModel class]]) {
    return NO;
  }
  DETextStyleConfigModel *other = object;
  return DEModelObjectsEqual(_identifier, other->_identifier) && DEModelObjectsEqual(_platform, other->_platform) &&
    DEModelObjectsEqual(_title, other->_title) && DEModelObjectsEqual(_fontName, other->_fontName) &&
    DEModelObjectsEqual(_weight, other->_weight) && _fontSize == other->_fontSize &&
    _lineSpacing == other->_lineSpacing && _characterSpacing == other->_characterSpacing &&
    DEModelObjectsEqual(_overrideSupportedColors, other->_overrideSupportedColors);
}

- (NSUInteger)hash
{
  NSUInteger hash = DEModelHashCombine(0, _identifier.hash);
  hash = DEModelHashCombine(hash, _platform.hash);
  hash = DEModelHashCombine(hash, _title.hash);
  hash = DEModelHashCombine(hash, _fontName.hash);
  hash = DEModelHashCombine(hash, _weight.hash);
  hash = DEModelHashCombine(hash, DEModelHashCGFloat(_fontSize));
  hash = DEModelHashCombine(hash, DEModelHashCGFloat(_lineSpacing));
  hash = DEModelHashCombine(hash, DEModelHashCGFloat(_characterSpacing));
  return DEModelHashCombine(hash, _overrideSupportedColors.hash);
}

- (NSString *)description
{
  return [NSString
    stringWithFormat:
      @"%@ - \n\t identifier: %@; \n\t platform: %@; \n\t title: %@; \n\t fontName: %@; \n\t weight: %@; \n\t fontSize: %f; \n\t lineSpacing: %f; \n\t characterSpacing: %f; \n\t overrideSupportedColors: %@; \n",
      [super description],
      _identifier,
      _platform,
      _title,
      _fontName,
      _weight,
      _fontSize,
      _lineSpacing,
      _characterSpacing,
      _overrideSupportedColors];
}

@end

NS_ASSUME_NONNULL_END
