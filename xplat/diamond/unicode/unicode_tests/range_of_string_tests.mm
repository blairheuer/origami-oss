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

#import <iostream>
#import <string>

#import <XCTest/XCTest.h>

#import <diamond/unicode/text_utils.h>
#import <diamond/unicode/u32_utils.h>

using namespace diamond;
@interface RangeOfStringTests : XCTestCase
@end

@implementation RangeOfStringTests

- (void)test_simpleRangeFound {
  const std::string string = "Hello World";
  const std::string substr = "orl";
  const auto range = unicode::range_of_string(string, substr);
  XCTAssertTrue(range.has_value());
  XCTAssertEqual(*range, Range(7, 3));
}

- (void)test_simpleRangeNotFound {
  const std::string string = "Hello World";
  const std::string substr = "Helm";
  const auto range = unicode::range_of_string(string, substr);
  XCTAssertFalse(range.has_value());
}

- (void)test_rangeWithDifferentStartingPosition {
  const std::string string = "ABBAABABABABABBAAB";
  const std::string substr = "AAB";
  const auto range1 = unicode::range_of_string(string, substr, 10);
  XCTAssertEqual(*range1, Range(15, 3));
  const auto range2 = unicode::range_of_string(string, substr, 16);
  XCTAssertFalse(range2.has_value());
}

- (void)test_rangeOfSpecialCharacters {
  const std::u32string string = unicode::toU32String("ẞ + ᾈ + ε");
  const std::u32string substr = unicode::toU32String("ß");
  const auto range1 = unicode::range_of_string(string, substr);
  // Shouldn't be able to find it when case sensitive enabled.
  XCTAssertFalse(range1.has_value());
  // When case sensitive is disabled it should have a match.
  const auto range2 = unicode::range_of_string(string, substr, 0, false);
  XCTAssertEqual(*range2, Range(0, 1));
}

- (void)test_rangeOfDiacriticsCaseInsensitive {
  const std::u32string string = unicode::toU32String("Ĺo͂řȨm̅");
  const std::u32string substr = unicode::toU32String("ĺo͂řȩm̅");
  const auto range = unicode::range_of_string(string, substr, 0, false);
  XCTAssertEqual(*range, Range(0, string.length()));
}

- (void)test_rangeOfEmojis {
  const std::u32string string =
      unicode::toU32String("\U0001F469\u200D\U0001F37C");
  const std::u32string substr = unicode::toU32String("\U0001F37C");
  const auto range = unicode::range_of_string(string, substr);
  XCTAssertEqual(*range, Range(2, 1));
}

@end
