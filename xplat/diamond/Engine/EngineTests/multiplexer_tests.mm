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

#include "../Engine/builtins/OptionPickerPatch.h"

#include "BuiltinTest.h"

using namespace diamond::engine;

@interface OptionPickerTest : BuiltinTest
@end

@implementation OptionPickerTest

- (Builtin)builtin {
  return Builtin::OPTION_PICKER;
}

- (std::unique_ptr<PatchPrototype>)patchPrototypeImpl {
  return std::make_unique<OptionPickerPatch>();
}

- (void)testOptionPickerPropagatesValues {
  for (size_t index = 0; index < self.getPatch.inputs.size() - 1; index++) {
    [self setInputValue:Value(static_cast<Float>(index))
         forPortAtIndex:index + 1];
  }

  for (size_t index = 0; index < self.getPatch.inputs.size() - 1; index++) {
    [self setInputValue:Value(static_cast<Integer>(index))
             forPortTag:OptionPickerPatch::Ports::OPTION];

    [self evaluate];
    Value outputValue =
        [self getOutputValueForPortTag:OptionPickerPatch::Ports::VALUE];

    XCTAssertEqual(static_cast<Float>(index), (Float)outputValue);
  }
}

@end
