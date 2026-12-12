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

#import <XCTest/XCTest.h>

#include "../Engine/builtins/BuiltinRegistry.h"
#include "../Engine/builtins/prototype.h"

using namespace diamond::engine;

class DummyPrototype : public PatchPrototype {
 public:
  DummyPrototype(const Builtin builtin, std::string name)
      : builtin_(builtin), name_(std::move(name)) {}

  [[nodiscard]] PatchEvaluationCondition evaluationCondition(
      void) const override {
    return PatchEvaluationCondition::Always;
  }

  void evaluate(IPatchEvaluationContext& ctx) const override {}

  [[nodiscard]] Patch prototypePatch(void) const override {
    return Patch{
        .name = name_,
        .builtin = builtin_,
    };
  }

 private:
  Builtin builtin_;
  std::string name_;
};

@interface BuiltinRegistryTests : XCTestCase

@end

@implementation BuiltinRegistryTests

- (void)testName {
  BuiltinRegistry registry;
  registry.registerBuiltin(
      std::unique_ptr<PatchPrototype>(
          new DummyPrototype(Builtin::ADDITION, "ADDITION")));
  registry.registerBuiltin(
      std::unique_ptr<PatchPrototype>(
          new DummyPrototype(Builtin::SUBTRACTION, "SUBTRACTION")));

  XCTAssertEqual(2, registry.builtinCount());

  const PatchPrototype* addition = registry.builtin(Builtin::ADDITION);
  XCTAssertFalse(addition == nullptr);
  if (addition) {
    XCTAssertEqual("ADDITION", addition->patches().front().name);
  }

  const PatchPrototype* subtraction = registry.builtin(Builtin::SUBTRACTION);
  XCTAssertFalse(subtraction == nullptr);
  if (subtraction) {
    XCTAssertEqual("SUBTRACTION", subtraction->patches().front().name);
  }
}

@end
