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

#import <CoreText/CoreText.h>
#import <XCTest/XCTest.h>

#import <diamond/text/DTParseFont.h>
#import <diamond/text/DTTextBuilder.h>

NS_ASSUME_NONNULL_BEGIN

@interface DTParseFontTests : XCTestCase
@end

@implementation DTParseFontTests

- (void)testTextBuilderPreservesMediumItalic {
  DTTextBuilder* builder = [DTTextBuilder new];
  builder.platformName = @"iOS";
  diamond::engine::TextSettings settings;
  settings.text = "Hello my Friend";
  settings.fontName = "SFPro-MediumItalic";
  settings.fontSize = 24;
  [builder applyTextSettings:settings];
  NSAttributedString* string = builder.attributedString;
  XCTAssertEqualObjects(string.string, @"Hello my Friend");
  DRFont* font = [string attribute:NSFontAttributeName
                           atIndex:0
                    effectiveRange:nullptr];
  XCTAssertNotNil(font);
  CTFontRef ctFont = (__bridge CTFontRef)font;
  XCTAssertTrue(
      CTFontGetSymbolicTraits(ctFont) & kCTFontItalicTrait, @"%@", font);
  XCTAssertNotEqual(CTFontGetSlantAngle(ctFont), 0, @"%@", font);
}

- (void)testSFProMediumItalic {
  for (NSString* family in @[
         @"SFProDisplay",
         @"SFProText",
         @"SFPro",
         @"System",
         @"OrigamiMissingFont"
       ]) {
    NSString* name = [family stringByAppendingString:@"-MediumItalic"];
    DRFont* font = DTParseFont(name, 24, @"iOS");
    XCTAssertNotNil(font, @"%@", name);
    CTFontRef ctFont = (__bridge CTFontRef)font;
    XCTAssertTrue(
        CTFontGetSymbolicTraits(ctFont) & kCTFontItalicTrait,
        @"%@ resolved to %@",
        name,
        font);
    XCTAssertNotEqual(
        CTFontGetSlantAngle(ctFont), 0, @"%@ resolved to %@", name, font);
    NSDictionary* traits =
        (__bridge_transfer NSDictionary*)CTFontCopyTraits(ctFont);
    XCTAssertEqualWithAccuracy(
        [traits[(__bridge NSString*)kCTFontWeightTrait] doubleValue],
        DRFontWeightMedium,
        0.05,
        @"%@ resolved to %@",
        name,
        font);
    XCTAssertEqual(font.pointSize, 24);
  }
}

- (void)testSFProUltralight {
  for (NSString* name in @[
         @"SFProDisplay-Ultralight",
         @"SFProText-Ultralight",
         @"System-UltraLight"
       ]) {
    DRFont* font = DTParseFont(name, 24, @"iOS");
    XCTAssertNotNil(font, @"%@", name);
    CTFontRef ctFont = (__bridge CTFontRef)font;
    XCTAssertFalse(
        CTFontGetSymbolicTraits(ctFont) & kCTFontItalicTrait, @"%@", name);
    NSDictionary* traits =
        (__bridge_transfer NSDictionary*)CTFontCopyTraits(ctFont);
    CGFloat expectedWeight = DRFontWeightUltraLight;
#if TARGET_OS_OSX
    DRFont* namedFont = [DRFont fontWithName:name size:24];
    if (namedFont) {
      NSDictionary* namedTraits =
          (__bridge_transfer NSDictionary*)CTFontCopyTraits(
              (__bridge CTFontRef)namedFont);
      expectedWeight =
          [namedTraits[(__bridge NSString*)kCTFontWeightTrait] doubleValue];
    }
#endif
    XCTAssertEqualWithAccuracy(
        [traits[(__bridge NSString*)kCTFontWeightTrait] doubleValue],
        expectedWeight,
        0.05,
        @"%@ resolved to %@",
        name,
        font);
    XCTAssertEqual(font.pointSize, 24);
  }
}

@end

NS_ASSUME_NONNULL_END
