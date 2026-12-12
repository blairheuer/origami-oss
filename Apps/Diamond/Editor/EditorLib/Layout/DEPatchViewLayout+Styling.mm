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

#import <DEPatchViewLayout+Styling.h>

#import <EditorLib/DEStyle.h>
#import <OrigamiStyles/DEColor.h>
#import <OrigamiStyles/NSColor+DEColors.h>
#import <OrigamiStyles/NSFont+DEFonts.h>

NS_ASSUME_NONNULL_BEGIN

const CGFloat kPatchComponentSpacingAbovePorts = ceil(deGrid * 0.3);

@implementation DEPatchViewLayout (Styling)

+ (NSTextAlignment)commentTextFieldAlignment
{
  return NSTextAlignmentLeft;
}

+ (NSLineBreakMode)commentTextFieldLineBreakMode
{
  return NSLineBreakByWordWrapping;
}

+ (NSFont *)commentTextFieldFont
{
  return [NSFont fbeGraphCommentFont];
}

+ (NSColor *)commentTextFieldTextColor
{
  return [NSColor fbeGraphCommentTextColor];
}

+ (NSDictionary<NSAttributedStringKey, id> *)commentTextFieldAttributes
{
  static NSDictionary<NSAttributedStringKey, id> *attributes;
  static dispatch_once_t onceToken;
  dispatch_once(&onceToken, ^{
    NSMutableParagraphStyle *style = [NSMutableParagraphStyle new];
    style.alignment = [self commentTextFieldAlignment];
    style.lineBreakMode = [self commentTextFieldLineBreakMode];
    attributes = @ {
      NSForegroundColorAttributeName : [self commentTextFieldTextColor],
      NSFontAttributeName : [self commentTextFieldFont],
      NSParagraphStyleAttributeName : style
    };
  });
  return attributes;
}

+ (NSFont *)mediaAssetNameFont
{
  return [NSFont fbePatchPortFont];
}

+ (NSColor *)mediaAssetNameTextColor
{
  return [NSColor whiteColor];
}

+ (NSDictionary<NSAttributedStringKey, id> *)mediaAssetNameAttributes
{
  static NSDictionary<NSAttributedStringKey, id> *attributes;
  static dispatch_once_t onceToken;
  dispatch_once(&onceToken, ^{
    attributes = @ {
      NSFontAttributeName : [self mediaAssetNameFont],
      NSForegroundColorAttributeName : [self mediaAssetNameTextColor],
    };
  });
  return attributes;
}

+ (NSFont *)debugTextFont
{
  return [NSFont fbeNodeTitleFont];
}

+ (NSColor *)debugTextColor
{
  return [NSColor whiteColor];
}

+ (NSDictionary<NSAttributedStringKey, id> *)debugTextAttributes
{
  static NSDictionary<NSAttributedStringKey, id> *attributes;
  static dispatch_once_t onceToken;
  dispatch_once(&onceToken, ^{
    attributes = @ {
      NSFontAttributeName : [self debugTextFont],
      NSForegroundColorAttributeName : [self debugTextColor],
    };
  });
  return attributes;
}

+ (NSFont *)mediaAssetFileNameFont
{
  return [NSFont fbePatchFileNameFont];
}

+ (NSColor *)mediaAssetFileNameColor
{
  return [NSColor deUIWhite50];
}

+ (NSDictionary<NSAttributedStringKey, id> *)mediaAssetFileNameAttributes
{
  static NSDictionary<NSAttributedStringKey, id> *attributes;
  static dispatch_once_t onceToken;
  dispatch_once(&onceToken, ^{
    attributes = @ {
      NSFontAttributeName : [self mediaAssetFileNameFont],
      NSForegroundColorAttributeName : [self mediaAssetFileNameColor],
    };
  });
  return attributes;
}

+ (NSTextAlignment)defaultTitleAlignment
{
  return deColorEnabled() ? NSTextAlignmentLeft : NSTextAlignmentCenter;
}

+ (NSLineBreakMode)defaultTitleLineBreakMode
{
  return NSLineBreakByTruncatingTail;
}

+ (NSFont *)defaultTitleFont
{
  return [NSFont fbeNodeTitleFont];
}

+ (NSColor *)defaultTitleTextColor
{
  return [NSColor fbeForeground];
}

+ (NSDictionary<NSAttributedStringKey, id> *)defaultTitleAttributes
{
  static NSDictionary<NSAttributedStringKey, id> *attributes;
  static dispatch_once_t onceToken;
  dispatch_once(&onceToken, ^{
    NSMutableParagraphStyle *style = [NSMutableParagraphStyle new];
    style.alignment = [self defaultTitleAlignment];
    style.lineBreakMode = [self defaultTitleLineBreakMode];
    attributes = @ {
      NSFontAttributeName : [self defaultTitleFont],
      NSForegroundColorAttributeName : [self defaultTitleTextColor],
      NSParagraphStyleAttributeName : [style copy],
    };
  });
  return attributes;
}

+ (NSTextAlignment)defaultSubtitleAlignment
{
  return deColorEnabled() ? NSTextAlignmentLeft : NSTextAlignmentCenter;
}

+ (NSLineBreakMode)defaultSubtitleLineBreakMode
{
  return NSLineBreakByTruncatingTail;
}

+ (NSFont *)defaultSubtitleFont
{
  return [NSFont fbeNodeSubtitleFont];
}

+ (NSColor *)defaultSubtitleTextColor
{
  return [NSColor fbeNodeSubtitleTextColor];
}

+ (NSDictionary<NSAttributedStringKey, id> *)defaultSubtitleAttributes
{
  static NSDictionary<NSAttributedStringKey, id> *attributes = nil;
  static dispatch_once_t onceToken;
  dispatch_once(&onceToken, ^{
    NSMutableParagraphStyle *style = [NSMutableParagraphStyle new];
    style.alignment = [self defaultSubtitleAlignment];
    style.lineBreakMode = [self defaultSubtitleLineBreakMode];
    attributes = @ {
      NSFontAttributeName : [self defaultSubtitleFont],
      NSForegroundColorAttributeName : [self defaultSubtitleTextColor],
      NSParagraphStyleAttributeName : [style copy],
    };
  });
  return attributes;
}

@end

NS_ASSUME_NONNULL_END
