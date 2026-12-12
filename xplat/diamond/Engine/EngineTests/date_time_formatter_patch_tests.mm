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

#include "../Engine/builtins/DateTimeFormatterPatch.h"

#include "BuiltinTest.h"

using namespace diamond::engine;

@interface DateTimeFormatterTest : BuiltinTest
@end

@implementation DateTimeFormatterTest

- (Builtin)builtin {
  return Builtin::DATE_TIME_FORMATTER;
}

- (std::unique_ptr<PatchPrototype>)patchPrototypeImpl {
  return std::make_unique<DateTimeFormatterPatch>();
}

- (void)testMinimumSupportedValue {
  [self setInputValue:Value(0) forPortTag:DateTimeFormatterPatch::Ports::TIME];
  [self setInputValue:Value(9)
           forPortTag:DateTimeFormatterPatch::Ports::PRESET_FORMAT];
  [self evaluate];
  Value output =
      [self getOutputValueForPortTag:DateTimeFormatterPatch::Ports::FORMATTED];
  XCTAssertEqual("January 1, 1970", to_string(output));
}

- (void)testMaximumSupportedValue {
  [self setInputValue:Value(INT_MAX)
           forPortTag:DateTimeFormatterPatch::Ports::TIME];
  [self setInputValue:Value(9)
           forPortTag:DateTimeFormatterPatch::Ports::PRESET_FORMAT];
  [self evaluate];
  Value output =
      [self getOutputValueForPortTag:DateTimeFormatterPatch::Ports::FORMATTED];
  XCTAssertEqual("January 19, 2038", to_string(output));
}

- (void)testLargeNegativeTimeValuesDoNotCrash {
  [self setInputValue:Value(INT_MIN)
           forPortTag:DateTimeFormatterPatch::Ports::TIME];
  [self setInputValue:Value(9)
           forPortTag:DateTimeFormatterPatch::Ports::PRESET_FORMAT];
  [self evaluate];
  Value output =
      [self getOutputValueForPortTag:DateTimeFormatterPatch::Ports::FORMATTED];
  XCTAssertEqual("January 1, 1970", to_string(output));
}

- (void)testLargePositiveTimeValuesDoNotCrash {
  [self setInputValue:Value(UINT_MAX)
           forPortTag:DateTimeFormatterPatch::Ports::TIME];
  [self setInputValue:Value(9)
           forPortTag:DateTimeFormatterPatch::Ports::PRESET_FORMAT];
  [self evaluate];
  Value output =
      [self getOutputValueForPortTag:DateTimeFormatterPatch::Ports::FORMATTED];
  XCTAssertEqual("January 19, 2038", to_string(output));
}

@end
