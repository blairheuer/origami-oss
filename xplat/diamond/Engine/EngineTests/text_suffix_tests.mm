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

#include "../Engine/builtins/TextSuffixPatch.h"

#include "BuiltinTest.h"

using namespace diamond::engine;

@interface TextSuffixTest : BuiltinTest
@end

@implementation TextSuffixTest

- (Builtin)builtin {
  return Builtin::TEXT_SUFFIX;
}

- (std::unique_ptr<PatchPrototype>)patchPrototypeImpl {
  return std::make_unique<TextSuffixPatch>();
}

- (Bool)compare:(const String&)text suffix:(const String&)suffix {
  auto proto = TextSuffixPatch();
  [self setInputValue:text forPortTag:TextSuffixPatch::Ports::Text];
  [self setInputValue:suffix forPortTag:TextSuffixPatch::Ports::Suffix];

  [self evaluate];
  Value output = [self getOutputValueForPortTag:TextSuffixPatch::Ports::Result];

  return output.asType(Type::BOOLEAN);
}

- (void)testReturnsFalseForEmptyStrings {
  Bool result = [self compare:"" suffix:""];
  XCTAssertEqual(result, (Bool) false);
}

- (void)testReturnsTrueForSameStrings {
  Bool result = [self compare:"a" suffix:"a"];
  XCTAssertEqual(result, (Bool) true);
}

- (void)testReturnsFalseForDifferentStrings {
  Bool result = [self compare:"a" suffix:"b"];
  XCTAssertEqual(result, (Bool) false);
}

- (void)testReturnsTrueForSuffix {
  Bool result = [self compare:"abc" suffix:"bc"];
  XCTAssertEqual(result, (Bool) true);
}

- (void)testReturnsFalseForPrefix {
  Bool result = [self compare:"abc" suffix:"ab"];
  XCTAssertEqual(result, (Bool) false);
}

@end
