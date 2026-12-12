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

#include "../Engine/builtins/TextLengthPatch.h"

#include "BuiltinTest.h"

using namespace diamond::engine;

@interface TextLengthPatchTests : BuiltinTest
@end

@implementation TextLengthPatchTests

- (Builtin)builtin {
  return Builtin::TEXT_LENGTH;
}

- (std::unique_ptr<PatchPrototype>)patchPrototypeImpl {
  return std::make_unique<TextLengthPatch>();
}

- (void)testLengthOfString:(String)text expectedLength:(Integer)expectedLength {
  [self setInputValue:text forPortTag:TextLengthPatch::Ports::Text];
  [self evaluate];
  Integer length =
      [self getOutputValueForPortTag:TextLengthPatch::Ports::Length];
  XCTAssertEqual(expectedLength, length);
}

- (void)testEmpty {
  [self testLengthOfString:"" expectedLength:0];
}

- (void)testBasic {
  [self testLengthOfString:"hello" expectedLength:5];
}

- (void)testEmoji {
  // 3x smiley face
  [self testLengthOfString:reinterpret_cast<const char*>(
                               u8"\U0001F601\U0001F601\U0001F601")
            expectedLength:3];
  // 1x facepalm
  [self testLengthOfString:reinterpret_cast<const char*>(
                               u8"\U0001F926\U0001F3FC\u200D\u2642\uFE0F")
            expectedLength:1];
}

- (void)testMultibyteLanguage {
  // Hello in Chinese
  [self testLengthOfString:reinterpret_cast<const char*>(u8"\u4F60\u597D")
            expectedLength:2];
}

@end
