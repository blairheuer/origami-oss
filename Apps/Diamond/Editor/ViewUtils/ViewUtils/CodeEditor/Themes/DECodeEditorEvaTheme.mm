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

#import "DECodeEditorEvaTheme.h"

#import <AppKit/AppKit.h>

@implementation DECodeEditorEvaTheme {
  NSFont *_defaultFont;
}

- (void)setSuggestedFont:(NSFont *)font
{
  _defaultFont = font;
}

NS_INLINE BOOL IsDarkMode(NSAppearance *appearance)
{
  NSAppearanceName basicAppearance =
    [appearance bestMatchFromAppearancesWithNames:@[ NSAppearanceNameAqua, NSAppearanceNameDarkAqua ]];
  return [basicAppearance isEqualToString:NSAppearanceNameDarkAqua];
}

NS_INLINE NSColor *ThemeColor(NSColor *light, NSColor *dark)
{
  return [NSColor colorWithName:NSUUID.UUID.UUIDString
                dynamicProvider:^NSColor *_Nonnull(NSAppearance *app) {
                  if (IsDarkMode(app)) {
                    return dark;
                  }
                  return light;
                }];
}

- (NSColor *)backgroundColor
{
  return ThemeColor([NSColor colorWithRed:236.0 / 255.0 green:238.0 / 255.0 blue:244.0 / 255.0 alpha:1],
                    [NSColor colorWithRed:41.0 / 255.0 green:44.0 / 255.0 blue:51.0 / 255.0 alpha:1]);
}

- (NSColor *)lineNumberBackgroundColor
{
  return self.backgroundColor;
}

- (NSColor *)lineNumberTextColor
{
  return self.typingAttributes[NSForegroundColorAttributeName];
}

#pragma mark - Attributes

- (DECodeEditorAttributes *)typingAttributes
{
  return @{
    NSFontAttributeName : _defaultFont,
    NSForegroundColorAttributeName :
      ThemeColor([NSColor colorWithRed:93.0 / 255.0 green:93.0 / 255.0 blue:95.0 / 255.0 alpha:1],
                 [NSColor colorWithRed:177.0 / 255.0 green:183.0 / 255.0 blue:195.0 / 255.0 alpha:1])
  };
}

- (DECodeEditorAttributes *)valueAttributes
{
  return @{
    NSForegroundColorAttributeName :
      ThemeColor([NSColor colorWithRed:237.0 / 255.0 green:118.0 / 255.0 blue:51.0 / 255.0 alpha:1],
                 [NSColor colorWithRed:240.0 / 255.0 green:150.0 / 255.0 blue:119.0 / 255.0 alpha:1])
  };
}

- (DECodeEditorAttributes *)keywordAttributes
{
  return @{
    NSForegroundColorAttributeName :
      ThemeColor([NSColor colorWithRed:117.0 / 255.0 green:79.0 / 255.0 blue:246.0 / 255.0 alpha:1],
                 [NSColor colorWithRed:163.0 / 255.0 green:141.0 / 255.0 blue:243.0 / 255.0 alpha:1])
  };
}

- (DECodeEditorAttributes *)functionAttributes
{
  return @{
    NSForegroundColorAttributeName :
      ThemeColor([NSColor colorWithRed:80.0 / 255.0 green:121.0 / 255.0 blue:229.0 / 255.0 alpha:1],
                 [NSColor colorWithRed:111.0 / 255.0 green:148.0 / 255.0 blue:231.0 / 255.0 alpha:1])
  };
}

- (DECodeEditorAttributes *)builtinGlobalAttributes
{
  return @{
    NSForegroundColorAttributeName :
      ThemeColor([NSColor colorWithRed:1.0 / 255.0 green:132.0 / 255.0 blue:127.0 / 255.0 alpha:1],
                 [NSColor colorWithRed:78.0 / 255.0 green:191.0 / 255.0 blue:186.0 / 255.0 alpha:1])
  };
}

- (DECodeEditorAttributes *)commentAttributes
{
  return @{
    NSForegroundColorAttributeName :
      ThemeColor([NSColor colorWithRed:160.0 / 255.0 green:160.0 / 255.0 blue:161.0 / 255.0 alpha:1],
                 [NSColor colorWithRed:104.0 / 255.0 green:110.0 / 255.0 blue:146.0 / 255.0 alpha:1])
  };
}

@end
