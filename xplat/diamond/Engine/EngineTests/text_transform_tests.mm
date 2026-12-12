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

#include "../Engine/builtins/TextTransformPatch.h"

#include "BuiltinTest.h"

using namespace diamond::engine;

@interface TextTransformTest : BuiltinTest
@end

@implementation TextTransformTest

- (Builtin)builtin {
  return Builtin::TEXT_TRANSFORM;
}

- (std::unique_ptr<PatchPrototype>)patchPrototypeImpl {
  return std::make_unique<TextTransformPatch>();
}

- (void)testConvertsToLowercase {
  [self setInputValue:"HELLO WORLD" forPortTag:TextTransformPatch::Ports::Text];
  [self setInputValue:TextTransformPatch::Transform::Lowercase
           forPortTag:TextTransformPatch::Ports::Transform];
  [self evaluate];
  Value output =
      [self getOutputValueForPortTag:TextTransformPatch::Ports::Result];
  String result = output.asType(Type::STRING);
  XCTAssertEqual(result, "hello world");
}

- (void)testConvertsToUppercase {
  [self setInputValue:"hello world" forPortTag:TextTransformPatch::Ports::Text];
  [self setInputValue:TextTransformPatch::Transform::Uppercase
           forPortTag:TextTransformPatch::Ports::Transform];
  [self evaluate];
  Value output =
      [self getOutputValueForPortTag:TextTransformPatch::Ports::Result];
  String result = output.asType(Type::STRING);
  XCTAssertEqual(result, "HELLO WORLD");
}

- (void)testConvertsToCaptials {
  [self setInputValue:"hello world" forPortTag:TextTransformPatch::Ports::Text];
  [self setInputValue:TextTransformPatch::Transform::Capitalize
           forPortTag:TextTransformPatch::Ports::Transform];
  [self evaluate];
  Value output =
      [self getOutputValueForPortTag:TextTransformPatch::Ports::Result];
  String result = output.asType(Type::STRING);
  XCTAssertEqual(result, "Hello World");
}

- (void)testConvertsDiacritics {
  [self setInputValue:"Ĺo͂řȩm̅" forPortTag:TextTransformPatch::Ports::Text];
  [self setInputValue:TextTransformPatch::Transform::Uppercase
           forPortTag:TextTransformPatch::Ports::Transform];
  [self evaluate];
  Value output =
      [self getOutputValueForPortTag:TextTransformPatch::Ports::Result];
  String result = output.asType(Type::STRING);
  XCTAssertEqual(result, "ĹO͂ŘȨM̅");
}

- (void)testConvertsUppercaseWithEmoji {
  [self setInputValue:"\U0001F1F2\U0001F1FD M\u00E9xico"
           forPortTag:TextTransformPatch::Ports::Text];
  [self setInputValue:TextTransformPatch::Transform::Uppercase
           forPortTag:TextTransformPatch::Ports::Transform];
  [self evaluate];
  Value output =
      [self getOutputValueForPortTag:TextTransformPatch::Ports::Result];
  String result = output.asType(Type::STRING);
  XCTAssertEqual(result, "\U0001F1F2\U0001F1FD MÉXICO");
}

- (void)testConvertsLowercaseWithEmoji {
  [self
      setInputValue:
          "A \U0001F468\uFE0E Taking Care Of A \U0001F476 Is: \U0001F468\u200D\U0001F37C\uFE0E"
         forPortTag:TextTransformPatch::Ports::Text];
  [self setInputValue:TextTransformPatch::Transform::Lowercase
           forPortTag:TextTransformPatch::Ports::Transform];
  [self evaluate];
  Value output =
      [self getOutputValueForPortTag:TextTransformPatch::Ports::Result];
  String result = output.asType(Type::STRING);
  XCTAssertEqual(
      result,
      "a \U0001F468\uFE0E taking care of a \U0001F476 is: \U0001F468\u200D\U0001F37C\uFE0E");
}

- (void)testCapitalizeComplexText {
  [self
      setInputValue:
          "text with  two spaces\nbut also a line break\tand a tab.\ntext_with_underscore\nhypened-text\njane.doe@example.com\n¿qué significa este \U0001F3F3\uFE0F\u200D\U0001F308 emoji?"
         forPortTag:TextTransformPatch::Ports::Text];
  [self setInputValue:TextTransformPatch::Transform::Capitalize
           forPortTag:TextTransformPatch::Ports::Transform];
  [self evaluate];
  Value output =
      [self getOutputValueForPortTag:TextTransformPatch::Ports::Result];
  String result = output.asType(Type::STRING);
  XCTAssertEqual(
      result,
      "Text With  Two Spaces\nBut Also A Line Break\tAnd A Tab.\nText_With_Underscore\nHypened-Text\nJane.Doe@Example.Com\n¿Qué Significa Este \U0001F3F3\uFE0F\u200D\U0001F308 Emoji?");
}

- (void)testConvertsLowercaseSpecialCases {
  [self setInputValue:"ẞ + ᾈ" forPortTag:TextTransformPatch::Ports::Text];
  [self setInputValue:TextTransformPatch::Transform::Lowercase
           forPortTag:TextTransformPatch::Ports::Transform];
  [self evaluate];
  Value output =
      [self getOutputValueForPortTag:TextTransformPatch::Ports::Result];
  String result = output.asType(Type::STRING);
  XCTAssertEqual(result, "ß + ᾀ");
}

@end
