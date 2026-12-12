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

#include <functional>

#include "../Engine/builtins/math_operators.h"
#include "../Engine/builtins/math_patch.h"
#include "../Engine/builtins/splitter.h"
#include "../Engine/evaluator/topological_sort.h"

#include "BuiltinTest.h"

using namespace diamond::engine;

static Port portT(ID id, PortTag tag) {
  return Port{
      .typeInfo = {Type::FLOAT},
      .tag = tag,
      .identifier = id,
  };
};

static Port port(ID id) {
  return Port{.typeInfo = {Type::FLOAT}, .identifier = id};
};

class DetectEval : public PatchPrototype {
 public:
  static Integer evalCount;

  enum Ports : PortTag {
    VALUE = 1,
    MINIMUM = 2,
    MAXIMUM = 3,
    CLIPPED = 100,
  };

  void evaluate(IPatchEvaluationContext& ctx) const override {
    evalCount++;
  }

  [[nodiscard]] Patch prototypePatch(void) const override {
    return Patch{
        .builtin = Builtin::ADDITION,
    };
  }
};

@interface EvaluatorTests : BuiltinTest
@end

@implementation EvaluatorTests

- (Builtin)builtin {
  return Builtin::SPLITTER;
}

- (std::unique_ptr<PatchPrototype>)patchPrototypeImpl {
  return std::make_unique<SplitterPatch>();
}

- (void)testRecursiveEvaluate {
  // TODO: This builds the component incorrectly such that the
  // output still has a readsFrom pointing to inside which it cannot read.
  // Fix it or maybe just delete it.
  return;

  // Put the splitter inside a macro

  /*

             +---------------------------------------+
             |               macro                   |
             6001+                                +6002
             |   |                                |  |
             |   |   +----------------------+     |  |
             |   |   |        splitter      |     |  |
             |   +---->1                  2+------+  |
             |       |                      |        |
             |       |                      |        |
             |       |                      |        |
             |       +----------------------+        |
             |                                       |
             |                                       |
             +---------------------------------------+


 */

  Patch splitter = self.getPatch;

  ID macroID = 6000;
  // Build a macro connecting the patch through
  Port inputPort = *self.getPatch.inputs.begin();
  Port outputPort = *self.getPatch.outputs.begin();

  ID macroInPortID = 6001;
  ID macroOutPortID = 6002;
  PortTag macroOutPortTag = 7002;

  const std::string prototype = "com.facebook.test.component";

  Patch macro = Patch{
      .identifier = macroID,
      .prototype = prototype,
      .inputs =
          {
              Port{
                  .typeInfo = inputPort.typeInfo,
                  .identifier = macroInPortID,
                  .name = "in",
              },
              Port{
                  .typeInfo = outputPort.typeInfo,
                  .identifier = macroOutPortID,
                  .tag = macroOutPortTag,
                  .name = "out",
              },
          },
      .subpatches =
          {
              splitter,
          },
      .connections =
          {
              Connection{
                  .fromPatch = macroID,
                  .fromPort = macroInPortID,
                  .toPatch = splitter.identifier,
                  .toPort = inputPort.identifier,
              },
              Connection{
                  .fromPatch = splitter.identifier,
                  .fromPort = outputPort.identifier,
                  .toPatch = macroID,
                  .toPort = macroOutPortID,
              },
          },
  };

  [self setPatchWithoutAddingIDs:macro asComponentWithPrototype:prototype];

  [self setInputValue:123.0 forPortID:macroInPortID];

  [self evaluate];

  Float output = [self getOutputValueForPortTag:macroOutPortTag
                                      onPatchID:macroID];

  XCTAssertEqual(123.0, output);
}

- (void)testDelayCycleEvaluate {
  // Test that we eliminate cycles and still evaluate correctly

  /*

               10               20              30
          +----------+     +----------+     +----------+
          |    +     |     |  split   |     |  split   |
     1.0 -->11     13+------>21    22+------->31    32+---+
      +---->12       |     |          |     |          |  |
      |   |          |     |          |     |          |  |
      |   +----------+     +----------+     +----------+  |
      |                                                   |
      |                                                   |
      +---------------------------------------------------+

   */

  using Math = MathPatch<plus_op>;
  using Splitter = SplitterPatch;

  // Register this builtin as well
  self.registry->registerBuiltin(
      std::unique_ptr<PatchPrototype>(
          new MathPatch<plus_op>(Builtin::ADDITION, "+")));

  Patch root = {
      .identifier = 1000,
      .name = "ROOT",
      .subpatches =
          {
              {
                  .identifier = 30,
                  .name = "Splitter 30",
                  .builtin = Builtin::SPLITTER,
                  .inputs = {portT(31, Splitter::Ports::INPUT)},
                  .outputs = {portT(32, Splitter::Ports::RESULT)},
              },
              {
                  .identifier = 20,
                  .name = "Splitter 20",
                  .builtin = Builtin::SPLITTER,
                  .inputs = {portT(21, Splitter::Ports::INPUT)},
                  .outputs = {portT(22, Splitter::Ports::RESULT)},
              },
              {
                  .identifier = 10,
                  .name = "Add 10",
                  .builtin = Builtin::ADDITION,
                  .inputs = {port(11), port(12)},
                  .outputs = {portT(13, Math::Ports::RESULT)},
              },
          },
      .connections = {
          {
              .fromPatch = 10,
              .toPatch = 20,
              .fromPort = 13,
              .toPort = 21,
          },
          {
              .fromPatch = 20,
              .toPatch = 30,
              .fromPort = 22,
              .toPort = 31,
          },
          {
              .fromPatch = 30,
              .toPatch = 10,
              .fromPort = 32,
              .toPort = 12,
          }}};

  [self setPatchWithoutAddingIDs:root asRoot:YES];

  [self setInputValue:1.0 forPortID:11];

  XCTAssertEqual(Value(1.0), [self getInputValueForPortID:11 onPatchID:10]);
  XCTAssertEqual(Value(0.0), [self getInputValueForPortID:12 onPatchID:10]);
  XCTAssertEqual(Value(0.0), [self getInputValueForPortID:21 onPatchID:20]);
  XCTAssertEqual(Value(0.0), [self getInputValueForPortID:31 onPatchID:30]);

  // TODO: test backwards edges in sort

  [self evaluate];

  XCTAssertEqual(Value(0.0), [self getInputValueForPortID:12 onPatchID:10]);
  XCTAssertEqual(Value(1.0), [self getInputValueForPortID:21 onPatchID:20]);
  XCTAssertEqual(Value(1.0), [self getInputValueForPortID:31 onPatchID:30]);

  [self evaluate];

  XCTAssertEqual(Value(1.0), [self getInputValueForPortID:12 onPatchID:10]);
  XCTAssertEqual(Value(2.0), [self getInputValueForPortID:21 onPatchID:20]);
  XCTAssertEqual(Value(2.0), [self getInputValueForPortID:31 onPatchID:30]);

  [self evaluate];

  XCTAssertEqual(Value(2.0), [self getInputValueForPortID:12 onPatchID:10]);
  XCTAssertEqual(Value(3.0), [self getInputValueForPortID:21 onPatchID:20]);
  XCTAssertEqual(Value(3.0), [self getInputValueForPortID:31 onPatchID:30]);

  // Etc
}

- (void)testPortChangedDefaultValue {
  Patch root = {
      .identifier = 1000,
      .inputs =
          {
              Port{
                  .identifier = 10,
                  .typeInfo = {Type::FLOAT},
                  .defaultValue = 22.0,
              },
          },
      .outputs = {port(20)},
  };

  [self setPatchWithoutAddingIDs:root asRoot:YES];

  [self evaluate];
  XCTAssertEqual(Value(22.0), [self getInputValueForPortID:10]);

  Patch root2 = {
      .identifier = 1000,
      .inputs =
          {
              Port{
                  .identifier = 10,
                  .typeInfo = {Type::FLOAT},
                  .defaultValue = 42.5,
              },
          },
      .outputs = {port(20)},
  };
  [self setPatchWithoutAddingIDs:root2 asRoot:YES];
  [self evaluate];

  XCTAssertEqual(Value(42.5), [self getInputValueForPortID:10]);
}

- (void)testSourcePortRemapped {
  // Register this builtin as well
  self.registry->registerBuiltin(
      std::unique_ptr<PatchPrototype>(
          new MathPatch<plus_op>(Builtin::ADDITION, "+")));

  // Start: Add 10 hooked up to splitter.
  Patch root = {
      .identifier = 1000,
      .name = "ROOT",
      .subpatches =
          {
              {
                  .identifier = 20,
                  .name = "Splitter 20",
                  .builtin = Builtin::SPLITTER,
                  .inputs = {portT(21, SplitterPatch::Ports::INPUT)},
                  .outputs = {portT(22, SplitterPatch::Ports::RESULT)},
              },
              {
                  .identifier = 15,
                  .name = "Add 15",
                  .builtin = Builtin::ADDITION,
                  .inputs =
                      {port(16),
                       Port{
                           .identifier = 17,
                           .typeInfo = {Type::FLOAT},
                       }},
                  .outputs = {portT(18, MathPatch<plus_op>::Ports::RESULT)},
              },
              {
                  .identifier = 10,
                  .name = "Add 10",
                  .builtin = Builtin::ADDITION,
                  .inputs = {port(11), port(12)},
                  .outputs = {portT(13, MathPatch<plus_op>::Ports::RESULT)},
              },
          },
      .connections = {
          {
              .fromPatch = 10,
              .toPatch = 20,
              .fromPort = 13,
              .toPort = 21,
          },
      }};

  [self setPatchWithoutAddingIDs:root asRoot:YES];

  [self setInputValue:1.0 forPortID:17];
  [self evaluate];
  XCTAssertEqual(Value(0.0), [self getInputValueForPortID:21 onPatchID:20]);

  // Remap: Add 15 hooked up to splitter.
  Patch root2 = {
      .identifier = 1000,
      .name = "ROOT",
      .subpatches =
          {
              {
                  .identifier = 20,
                  .name = "Splitter 20",
                  .builtin = Builtin::SPLITTER,
                  .inputs = {portT(21, SplitterPatch::Ports::INPUT)},
                  .outputs = {portT(22, SplitterPatch::Ports::RESULT)},
              },
              {
                  .identifier = 15,
                  .name = "Add 15",
                  .builtin = Builtin::ADDITION,
                  .inputs =
                      {port(16),
                       Port{
                           .identifier = 17,
                           .typeInfo = {Type::FLOAT},
                           .defaultValue = 23.0, // <-- value of add 15 changed!
                       }},
                  .outputs = {portT(18, MathPatch<plus_op>::Ports::RESULT)},
              },
              {
                  .identifier = 10,
                  .name = "Add 10",
                  .builtin = Builtin::ADDITION,
                  .inputs = {port(11), port(12)},
                  .outputs = {portT(13, MathPatch<plus_op>::Ports::RESULT)},
              },
          },
      .connections = {
          {
              .fromPatch = 15,
              .toPatch = 20,
              .fromPort = 18,
              .toPort = 21,
          },
      }};

  [self setPatchWithoutAddingIDs:root2 asRoot:YES];

  // Port value should update
  [self setInputValue:23.0 forPortID:17];
  [self evaluate];
  XCTAssertEqual(Value(23.0), [self getOutputValueForPortID:18 onPatchID:15]);
  XCTAssertEqual(Value(23.0), [self getInputValueForPortID:21 onPatchID:20]);
}

- (void)testPortChangedType {
  Patch root = {
      .identifier = 1000,
      .inputs =
          {
              Port{
                  .identifier = 10,
                  .typeInfo = {Type::FLOAT},
                  .defaultValue = 22.0,
              },
          },
      .outputs = {port(20)},
  };

  [self setPatchWithoutAddingIDs:root asRoot:YES];

  [self evaluate];
  XCTAssertEqual(Value(22.0), [self getInputValueForPortID:10]);

  Patch root2 = {
      .identifier = 1000,
      .inputs =
          {
              Port{
                  .identifier = 10,
                  .typeInfo = {Type::STRING},
                  .defaultValue = Value("potato"),
              },
          },
      .outputs = {port(20)},
  };
  [self setPatchWithoutAddingIDs:root2 asRoot:YES];

  [self evaluate];

  XCTAssertEqual(Value("potato"), [self getInputValueForPortID:10]);
}

Integer DetectEval::evalCount;

- (void)testNothingChangedNoEval {
  self.registry->registerBuiltin(std::make_unique<DetectEval>());

  Patch root = {
      .identifier = 1000,
      .subpatches =
          {
              Patch{
                  .identifier = 1001,
                  .name = "ABCD",
                  .builtin = Builtin::ADDITION,
                  .inputs =
                      {
                          port(20),
                      },
                  .outputs =
                      {
                          port(21),
                      },
                  .editorData = {},
              },
          },
  };

  Patch root2 = {
      .identifier = 1000,
      .subpatches =
          {
              Patch{
                  .identifier = 1001,
                  .name = "ABCD",
                  .builtin = Builtin::ADDITION,
                  .inputs =
                      {
                          port(20),
                      },
                  .outputs =
                      {
                          port(21),
                      },
                  .editorData = {{"someKey", ""}},
              },
          },
  };

  [self setPatchWithoutAddingIDs:root asRoot:YES];

  DetectEval::evalCount = 0;
  [self evaluate];

  XCTAssertEqual(1, DetectEval::evalCount);

  // Shouldn't eval with no update
  [self evaluate];
  XCTAssertEqual(1, DetectEval::evalCount);

  // Shouldn't eval after update that doesn't trigger dirty
  [self setPatchWithoutAddingIDs:root2 asRoot:YES];

  [self evaluate];

  XCTAssertEqual(1, DetectEval::evalCount);
}

@end
