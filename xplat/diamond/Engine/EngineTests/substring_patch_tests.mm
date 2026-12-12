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

#include "../Engine/builtins/TextSubstringPatch.h"

#include "BuiltinTest.h"

using namespace diamond::engine;

@interface TextSubstringPatchTests : BuiltinTest
@end

@implementation TextSubstringPatchTests

- (Builtin)builtin {
  return Builtin::TEXT_SUBSTRING;
}

- (std::unique_ptr<PatchPrototype>)patchPrototypeImpl {
  return std::make_unique<TextSubstringPatch>();
}

- (void)testSubstring:(const String&)text
             position:(const Integer)position
               length:(const Integer)length
    expectedSubstring:(const String&)expectedSubstring {
  [self setInputValue:text forPortTag:TextSubstringPatch::Ports::TEXT];
  [self setInputValue:position forPortTag:TextSubstringPatch::Ports::POSITION];
  [self setInputValue:length forPortTag:TextSubstringPatch::Ports::LENGTH];

  [self evaluate];
  String substring =
      [self getOutputValueForPortTag:TextSubstringPatch::Ports::SUBSTRING];

  XCTAssertEqual(expectedSubstring, substring);
}

- (void)testValidParameters {
  [self testSubstring:"hello" position:1 length:3 expectedSubstring:"ell"];
}

- (void)testNegativePosition {
  [self testSubstring:"hello" position:-1 length:3 expectedSubstring:"hel"];
}

- (void)testNegativeLength {
  [self testSubstring:"hello" position:1 length:-3 expectedSubstring:""];
}

- (void)testNegativePositionAndLength {
  [self testSubstring:"hello" position:-1 length:-3 expectedSubstring:""];
}

- (void)testExceedingPosition {
  [self testSubstring:"hello" position:10 length:3 expectedSubstring:""];
}

- (void)testExceedingLength {
  [self testSubstring:"hello" position:3 length:10 expectedSubstring:"lo"];
}

- (void)testEmoji {
  // smiley face, facepalm, pizza
  const std::string emoji = reinterpret_cast<const char*>(
      u8"\U0001F601\U0001F926\U0001F3FC\u200D\u2642\uFE0F\U0001F355");

  // smiley face
  [self testSubstring:emoji
               position:0
                 length:1
      expectedSubstring:reinterpret_cast<const char*>(u8"\U0001F601")];
  // facepalm
  [self testSubstring:emoji
               position:1
                 length:1
      expectedSubstring:reinterpret_cast<const char*>(
                            u8"\U0001F926\U0001F3FC\u200D\u2642\uFE0F")];
  // pizza
  [self testSubstring:emoji
               position:0
                 length:1
      expectedSubstring:reinterpret_cast<const char*>(u8"\U0001F601")];
}

- (void)testMultibyteLanguage {
  // Hello in Chinese
  const std::string text = reinterpret_cast<const char*>(u8"\u4F60\u597D");

  [self testSubstring:text
               position:0
                 length:1
      expectedSubstring:reinterpret_cast<const char*>(u8"\u4F60")];
  [self testSubstring:text
               position:1
                 length:1
      expectedSubstring:reinterpret_cast<const char*>(u8"\u597D")];
}

@end
