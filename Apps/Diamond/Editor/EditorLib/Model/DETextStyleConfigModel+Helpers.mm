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

#import "DETextStyleConfigModel+Helpers.h"

#import <diamond/text/DTParseFont.h>
#import <diamond/text/DTTextBuilder.h>

NS_ASSUME_NONNULL_BEGIN

@implementation DETextStyleConfigModel (Helpers)

- (NSFont *)font
{
  NSString *fontName = self.fontName;
  if (self.weight.length > 0) {
    fontName = [NSString stringWithFormat:@"%@-%@", fontName, self.weight, nil];
  }

  return DTParseFont(fontName, self.fontSize, self.platform);
}

- (NSAttributedString *)attributedStringWithText:(NSString *)text
{
  NSMutableDictionary *attributes = [@{
    NSFontAttributeName : [self font],
  } mutableCopy];

  // Char spacing
  if (self.characterSpacing != kDTTextAutoCharacterSpacingSentinelValue) {
    attributes[NSKernAttributeName] = @(self.characterSpacing);
  }

  return [[NSAttributedString alloc] initWithString:text attributes:attributes];
}

@end

NS_ASSUME_NONNULL_END
