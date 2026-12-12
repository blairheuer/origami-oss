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

#import <string>

#import <XCTest/XCTest.h>

#import <diamond/unicode/text_segmentation.h>
#import <diamond/unicode/u32_utils.h>

using namespace diamond;
@interface TextSegmentationTests : XCTestCase

@end

@implementation TextSegmentationTests

- (void)test_countLatinCharacters {
  const std::string s = "Hello World";
  const auto count = unicode::segmentation::count(s);
  XCTAssertTrue(count == s.length());
  XCTAssertTrue(count == 11);
}

- (void)test_countEmojis {
  // Three emoji => smiley face + facepalm + pizza
  const std::string emoji1 =
      "\U0001F601\U0001F926\U0001F3FC\u200D\u2642\uFE0F\U0001F355";
  // Should be 7 UTF32 Characters but only 3 grapheme clusters.
  XCTAssertEqual(7, unicode::toU32String(emoji1).length());
  XCTAssertEqual(3, unicode::segmentation::count(emoji1));

  // Only one emoji => family: man, man, boy
  const std::string emoji2 = "\U0001F468\u200D\U0001F468\u200D\U0001F466";
  // Should be 5 UTF32 Characters but only 1 grapheme clusters.
  XCTAssertEqual(5, unicode::toU32String(emoji2).length());
  XCTAssertEqual(1, unicode::segmentation::count(emoji2));
}

- (void)test_countOtherLanguages {
  // hindi text:
  const std::string h = "\u0905\u0928\u0941\u091A\u094D\u091B\u0947\u0926";
  XCTAssertEqual(5, unicode::segmentation::count(h));

  // individual Korean characters
  const std::string k = "뎌쉐";
  XCTAssertEqual(2, unicode::segmentation::count(k));

  // Hello in Chinese
  const std::string c = "\u4F60\u597D";
  XCTAssertEqual(2, unicode::segmentation::count(c));
}

- (void)test_splitDiacritics {
  const std::string s = "Ĺo͂řȩm̅";
  const std::vector<std::string> ex = {"Ĺ", "o͂", "ř", "ȩ", "m̅"};
  XCTAssertEqual(unicode::segmentation::split(s), ex);
}

- (void)test_splitEmoji {
  // Three emoji => smiley face + (man facepalming: medium-light skin tone) +
  // pizza
  const std::string emoji =
      "\U0001F601\U0001F926\U0001F3FC\u200D\u2642\uFE0F\U0001F355";
  const std::vector<std::string> ex = {
      "\U0001F601", "\U0001F926\U0001F3FC\u200D\u2642\uFE0F", "\U0001F355"};
  XCTAssertEqual(unicode::segmentation::split(emoji), ex);
}

- (void)test_substringLatinCharacters {
  const std::string hello = "hello world";
  const auto res = unicode::segmentation::substring(hello, 6, 5);
  XCTAssertTrue(res == "world");
}

- (void)test_substringEmoji {
  const std::string emoji =
      "\U0001F601\U0001F926\U0001F3FC\u200D\u2642\uFE0F\U0001F355";
  const auto res = unicode::segmentation::substring(emoji, 1, 2);
  const std::string ex = "\U0001F926\U0001F3FC\u200D\u2642\uFE0F\U0001F355";
  XCTAssertEqual(res, ex);
}

- (void)test_countEmojisUnicode14 {
  // Two emoji => kiss: woman, man, medium-dark skin tone + rainbow flag
  const std::string emoji1 =
      "\U0001F469\U0001F3FE\u200D\u2764\uFE0F\u200D\U0001F48B\u200D\U0001F468\U0001F3FE\U0001F3F3\uFE0F\u200D\U0001F308";
  // Should be 14 UTF32 Characters but only 2 grapheme clusters.
  XCTAssertEqual(14, unicode::toU32String(emoji1).length());
  XCTAssertEqual(2, diamond::unicode::segmentation::count(emoji1));

  // Men caring baby
  const std::string men_caring_baby = "\U0001F468\u200D\U0001F37C";
  XCTAssertEqual(1, diamond::unicode::segmentation::count(men_caring_baby));

  // Pregnant woman medium  dark skin tone
  const std::string pregnant_woman_med_dark_skin = "\U0001F930\U0001F3FE";
  XCTAssertEqual(
      1, diamond::unicode::segmentation::count(pregnant_woman_med_dark_skin));

  // Flag Mexico
  const std::string mexican_flag = "\U0001F1F2\U0001F1FD";
  XCTAssertEqual(1, diamond::unicode::segmentation::count(mexican_flag));

  // family: man, woman, boy, boy
  const std::string family =
      "\U0001F468\u200D\U0001F469\u200D\U0001F466\u200D\U0001F466";
  XCTAssertEqual(1, diamond::unicode::segmentation::count(family));

  // kiss: man, man, light skin tone, dark skin tone
  const std::string kiss_man_light_skin_dark_skin =
      "\U0001F468\U0001F3FB\u200D\u2764\uFE0F\u200D\U0001F48B\u200D\U0001F468\U0001F3FF";
  XCTAssertEqual(
      1, diamond::unicode::segmentation::count(kiss_man_light_skin_dark_skin));

  // handshake: dark skin tone, medium-dark skin tone
  const std::string handshake_dark_skin_medium =
      "\U0001FAF1\U0001F3FF\u200D\U0001FAF2\U0001F3FE";
  XCTAssertEqual(
      1, diamond::unicode::segmentation::count(handshake_dark_skin_medium));

  // person: dark skin tone, beard + heart hands: light skin tone
  const std::string emoji2 = "\U0001F9D4\U0001F3FB\U0001FAF6\U0001F3FB";
  XCTAssertEqual(2, diamond::unicode::segmentation::count(emoji2));
}

@end
