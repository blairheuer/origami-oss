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

#include "../Engine/builtins/TextPrefixPatch.h"

#include "BuiltinTest.h"

using namespace diamond::engine;

@interface TextPrefixTest : BuiltinTest
@end

@implementation TextPrefixTest

- (Builtin)builtin {
  return Builtin::TEXT_PREFIX;
}

- (std::unique_ptr<PatchPrototype>)patchPrototypeImpl {
  return std::make_unique<TextPrefixPatch>();
}

- (Bool)compare:(const String&)text prefix:(const String&)prefix {
  auto proto = TextPrefixPatch();
  [self setInputValue:text forPortTag:TextPrefixPatch::Ports::Text];
  [self setInputValue:prefix forPortTag:TextPrefixPatch::Ports::Prefix];

  [self evaluate];
  Value output = [self getOutputValueForPortTag:TextPrefixPatch::Ports::Result];

  return output.asType(Type::BOOLEAN);
}

- (void)testReturnsFalseForEmptyStrings {
  Bool result = [self compare:"" prefix:""];
  XCTAssertEqual(result, (Bool) false);
}

- (void)testReturnsTrueForSameStrings {
  Bool result = [self compare:"a" prefix:"a"];
  XCTAssertEqual(result, (Bool) true);
}

- (void)testReturnsFalseForDifferentStrings {
  Bool result = [self compare:"a" prefix:"b"];
  XCTAssertEqual(result, (Bool) false);
}

- (void)tetsReturnsTrueForPrefix {
  Bool result = [self compare:"abc" prefix:"ab"];
  XCTAssertEqual(result, (Bool) true);
}

- (void)testReturnsFalseForSuffix {
  Bool result = [self compare:"abc" prefix:"bc"];
  XCTAssertEqual(result, (Bool) false);
}

@end
