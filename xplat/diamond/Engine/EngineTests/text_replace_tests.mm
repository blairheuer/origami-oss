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

#include "../Engine/builtins/TextReplacePatch.h"

#include "BuiltinTest.h"

using namespace diamond::engine;

@interface TextReplaceTest : BuiltinTest
@end

@implementation TextReplaceTest

- (Builtin)builtin {
  return Builtin::TEXT_REPLACE;
}

- (std::unique_ptr<PatchPrototype>)patchPrototypeImpl {
  return std::make_unique<TextReplacePatch>();
}

- (String)compare:(const String&)text
             find:(const String&)find
          replace:(const String&)replace
    caseSensitive:(Bool)caseSensitive {
  auto proto = TextReplacePatch();
  [self setInputValue:text forPortTag:TextReplacePatch::Ports::Text];
  [self setInputValue:find forPortTag:TextReplacePatch::Ports::Find];
  [self setInputValue:replace forPortTag:TextReplacePatch::Ports::Replace];
  [self setInputValue:caseSensitive
           forPortTag:TextReplacePatch::Ports::CaseSensitive];

  [self evaluate];
  Value output =
      [self getOutputValueForPortTag:TextReplacePatch::Ports::Result];

  return output.asType(Type::STRING);
}

- (void)testReturnsEmptyStringForEmptyStrings {
  String result = [self compare:"" find:"" replace:"" caseSensitive:true];
  XCTAssertEqual(result, "");
}

- (void)testReplacesAllOcurrences {
  String result = [self compare:"aca" find:"a" replace:"b" caseSensitive:true];
  XCTAssertEqual(result, "bcb");
}

- (void)testReturnsTheOriginalStringIfNoMatches {
  String result = [self compare:"a" find:"b" replace:"c" caseSensitive:true];
  XCTAssertEqual(result, "a");
}

- (void)testItCanBeCaseInsensitive {
  String result = [self compare:"abc"
                           find:"Ab"
                        replace:"d"
                  caseSensitive:false];
  XCTAssertEqual(result, "dc");
}

- (void)testWithSimpleEmojis {
  String result =
      [self compare:
                "\U0001F621\U0001F605\U0001F621\U0001F643\U0001F621\U0001F61C"
                   find:"\U0001F621"
                replace:"\U0001F975"
          caseSensitive:true];
  XCTAssertEqual(
      result, "\U0001F975\U0001F605\U0001F975\U0001F643\U0001F975\U0001F61C");
}

- (void)testWithEmojiClusters {
  // I think this is wrong... because emoji clusters should be considered as a
  // unit piece and in this case we are breaking them, which could potentially
  // leave odd states nevertheless this is what the Origami has as the regular
  // expectation.
  String result = [self compare:"\U0001F469\u200D\U0001F37C"
                           find:"\U0001F37C"
                        replace:"\U0001F373"
                  caseSensitive:true];
  XCTAssertEqual(result, "\U0001F469\u200D\U0001F373");
}

- (void)testByRemovingPartsOfEmojiCluster {
  String result =
      [self compare:
                "\U0001F468\u200D\U0001F37C\U0001F37C\U0001F468\u200D\U0001F37C"
                   find:"\U0001F37C"
                replace:""
          caseSensitive:true];
  XCTAssertEqual(result, "\U0001F468\u200D\U0001F468\u200D");
}

- (void)testWithMixedTextAndEmojis {
  String result =
      [self compare:
                "mixing text \U0001F468\u200D\u2764\uFE0F\u200D\U0001F468\uFE0E with emojis"
                   find:"\U0001F468\uFE0E w"
                replace:"\U0001F469 W"
          caseSensitive:false];
  XCTAssertEqual(
      result,
      "mixing text \U0001F468\u200D\u2764\uFE0F\u200D\U0001F469 With emojis");
}

- (void)testWithSpecialCharactersCaseSensitive {
  const std::string str = "ẞ + ᾈ + ε";
  String result = [self compare:str find:"ß" replace:"ss" caseSensitive:true];
  // no change in the original string.
  XCTAssertEqual(result, str);
}

- (void)testWithSpecialCharactersCaseInSensitive {
  const std::string str = "ẞ + ᾈ + ε";
  String result = [self compare:str find:"ß" replace:"ss" caseSensitive:false];
  XCTAssertEqual(result, "ss + ᾈ + ε");
}

- (void)testWithDiacritics {
  const std::string str = "Ĺo͂řȨm̅";
  String result = [self compare:str
                           find:"ĺo͂řȩm̅"
                        replace:""
                  caseSensitive:false];
  XCTAssertTrue(result.empty());
}

@end
