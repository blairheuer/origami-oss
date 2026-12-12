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

#include <diamond/foundation/path_builder.h>
#include <diamond/utils/dflags.h>
#include "../Engine/builtins/splitter.h"

#include "BuiltinTest.h"

using namespace diamond::engine;

@interface SplitterTest : BuiltinTest
@property(nonatomic, readwrite, assign) Value inputValue;
@property(nonatomic, readonly, assign) Value outputValue;
@end

@implementation SplitterTest

- (Builtin)builtin {
  return Builtin::SPLITTER;
}

- (std::unique_ptr<PatchPrototype>)patchPrototypeImpl {
  return std::make_unique<SplitterPatch>();
}

#pragma mark - Helpers

- (Value)inputValue {
  return [self getInputValueForPortID:self.getPatch.inputs[0].identifier];
}

- (void)setInputValue:(Value)inputValue {
  [self setInputValue:inputValue forPortTag:SplitterPatch::Ports::INPUT];
}

- (Value)outputValue {
  return [self getOutputValueForPortTag:SplitterPatch::Ports::RESULT];
}

// Updates the prototype being used to match the type/subtype if possible.
- (bool)usePatchPrototypeWithType:(const Type&)type
                          subtype:(const Subtype&)subtype {
  if (PatchPrototype* const patchPrototoype = self.patchPrototype) {
    for (const auto& patch : patchPrototoype->patches()) {
      const auto& typeInfo = patch.inputs[0].typeInfo;
      if (typeInfo.type == type && typeInfo.subtype == subtype) {
        [self setPatch:patch];
        return true;
      }
    }
  }
  return false;
}

#pragma mark - Tests

- (void)testSplitterPropagatesValues {
  [self setInputValue:Value(1.0) forPortTag:SplitterPatch::Ports::INPUT];

  [self evaluate];
  Value outputValue =
      [self getOutputValueForPortTag:SplitterPatch::Ports::RESULT];

  XCTAssertEqual(1.0, (Float)outputValue);
}

- (void)testSplitterValueCasting {
  const Value floatValue = Value(1.);
  const Value integerValue = Value(1);
  const Value pathValue =
      PathBuilder().moveTo({0, 0}).lineTo({10, 10}).build(34567);
  const Value patchIndexPathValue = PatchIndexPath(12345, LoopIndexAny);
  const Value imageValue = Value::Image(23456);

  // Test a Float splitter
  if ([self usePatchPrototypeWithType:Type::FLOAT subtype:SubtypeGeneric]) {
    // Float stays Float
    self.inputValue = floatValue;
    [self evaluate];
    XCTAssertEqual(floatValue, self.outputValue);

    // Integer becomes Float
    self.inputValue = integerValue;
    [self evaluate];
    XCTAssertEqual(floatValue, self.outputValue);

    // Image stays Image
    self.inputValue = imageValue;
    [self evaluate];
    XCTAssertEqual(imageValue, self.outputValue);

    // Path stays Path
    self.inputValue = pathValue;
    [self evaluate];
    XCTAssertEqual(pathValue, self.outputValue);

    // PatchIndexPath stays PatchIndexPath
    self.inputValue = patchIndexPathValue;
    [self evaluate];
    XCTAssertEqual(patchIndexPathValue, self.outputValue);
  } else {
    XCTFail(@"Unable to get a Float splitter.");
  }

  // Test an Integer splitter
  if ([self usePatchPrototypeWithType:Type::INTEGER subtype:SubtypeGeneric]) {
    // Float becomes Integer
    self.inputValue = floatValue;
    [self evaluate];
    XCTAssertEqual(integerValue, self.outputValue);

    // Integer stays Integer
    self.inputValue = integerValue;
    [self evaluate];
    XCTAssertEqual(integerValue, self.outputValue);

    // Image stays Image
    self.inputValue = imageValue;
    [self evaluate];
    XCTAssertEqual(imageValue, self.outputValue);

    // Path stays Path
    self.inputValue = pathValue;
    [self evaluate];
    XCTAssertEqual(pathValue, self.outputValue);

    // PatchIndexPath stays PatchIndexPath
    self.inputValue = patchIndexPathValue;
    [self evaluate];
    XCTAssertEqual(patchIndexPathValue, self.outputValue);
  } else {
    XCTFail(@"Unable to get a Image splitter.");
  }

  // Test an Image splitter
  if ([self usePatchPrototypeWithType:Type::IMAGE subtype:SubtypeGeneric]) {
    const Value imageValueInvalid = Value::Image(IDInvalid);

    // Float becomes invalid Image
    self.inputValue = floatValue;
    [self evaluate];
    XCTAssertEqual(imageValueInvalid, self.outputValue);

    // Integer becomes invalid Image
    self.inputValue = integerValue;
    [self evaluate];
    XCTAssertEqual(imageValueInvalid, self.outputValue);

    // Image stays Image
    self.inputValue = imageValue;
    [self evaluate];
    XCTAssertEqual(imageValue, self.outputValue);

    // Path stays Path
    self.inputValue = pathValue;
    [self evaluate];
    XCTAssertEqual(pathValue, self.outputValue);

    // PatchIndexPath stays PatchIndexPath
    self.inputValue = patchIndexPathValue;
    [self evaluate];
    XCTAssertEqual(patchIndexPathValue, self.outputValue);
  } else {
    XCTFail(@"Unable to get a Image splitter.");
  }

  // Test a Path splitter
  if ([self usePatchPrototypeWithType:Type::PATH subtype:SubtypeGeneric]) {
    const Value pathValueInvalid = Value(Path());

    // Float becomes invalid Image
    self.inputValue = floatValue;
    [self evaluate];
    XCTAssertEqual(pathValueInvalid, self.outputValue);

    // Integer becomes invalid Image
    self.inputValue = integerValue;
    [self evaluate];
    XCTAssertEqual(pathValueInvalid, self.outputValue);

    // Image stays Image
    self.inputValue = imageValue;
    [self evaluate];
    XCTAssertEqual(imageValue, self.outputValue);

    // Path stays Path
    self.inputValue = pathValue;
    [self evaluate];
    XCTAssertEqual(pathValue, self.outputValue);

    // PatchIndexPath stays PatchIndexPath
    self.inputValue = patchIndexPathValue;
    [self evaluate];
    XCTAssertEqual(patchIndexPathValue, self.outputValue);
  } else {
    XCTFail(@"Unable to get a Path splitter.");
  }

  // Test an Unstructured LayerID splitter
  if ([self usePatchPrototypeWithType:Type::UNSTRUCTURED
                              subtype:to_underlying(
                                          SubtypeUnstructured::LayerID)]) {
    // Other types will be cast to an empty PatchIndexPath.
    const Value patchIndexPathInvalid = emptyPatchIndexPath();

    // Float becomes invalid PatchIndexPath
    self.inputValue = floatValue;
    [self evaluate];
    XCTAssertEqual(patchIndexPathInvalid, self.outputValue);

    // Integer becomes PatchIndexPath with integer value and LoopIndexAny
    // NOTE: This is odd and should probably be an empty PatchIndexPath.
    self.inputValue = integerValue;
    [self evaluate];
    XCTAssertEqual(
        Value(PatchIndexPath((ID)integerValue, LoopIndexAny)),
        self.outputValue);

    // Image becomes PatchIndexPath with Image ID and LoopIndexAny
    // NOTE: This is odd and should probably be an empty PatchIndexPath.
    self.inputValue = imageValue;
    [self evaluate];
    XCTAssertEqual(
        Value(PatchIndexPath((ID)imageValue, LoopIndexAny)), self.outputValue);

    // Path becomes invalid PatchIndexPath
    self.inputValue = pathValue;
    [self evaluate];
    XCTAssertEqual(patchIndexPathInvalid, self.outputValue);

    // PatchIndexPath stays PatchIndexPath
    self.inputValue = patchIndexPathValue;
    [self evaluate];
    XCTAssertEqual(patchIndexPathValue, self.outputValue);

    // Unstructured identifier becomes PatchIndexPath
    self.inputValue = Value(Unstructured((ID)12345));
    [self evaluate];
    XCTAssertEqual(patchIndexPathValue, self.outputValue);
  } else {
    XCTFail(@"Unable to get an Unstructured splitter.");
  }
}

- (void)testSplitterSourcePortID {
  // Only test where source ports are enabled.
  if (!diamond::flags::trackValueSourcePorts()) {
    return;
  }

  const PortID customSourcePortID = 12345;
  const PortID inputPortID = self.getPatch.inputs[0].identifier;
  const PortID outputPortID = self.getPatch.outputs[0].identifier;

  // Test a Float splitter
  if ([self usePatchPrototypeWithType:Type::FLOAT subtype:SubtypeGeneric]) {
    {
      // Default should get source port of splitter input port from default
      // value
      [self evaluate];
      Value outputValue = self.outputValue;
      XCTAssertEqual(Type::FLOAT, outputValue.type());
      XCTAssertEqual((Float)outputValue, 0.0);
      XCTAssertEqual(inputPortID, self.outputValue.sourcePortID());
    }

    {
      // Set Float value without source should persist input port to output
      // value
      Value inputValue = Value(1.0);
      XCTAssertEqual(Type::FLOAT, inputValue.type());
      XCTAssertEqual(IDInvalid, inputValue.sourcePortID());
      self.inputValue = inputValue;
      [self evaluate];
      Value outputValue = self.outputValue;
      XCTAssertEqual(Type::FLOAT, outputValue.type());
      XCTAssertEqual((Float)outputValue, 1.0);
      XCTAssertEqual(inputPortID, self.outputValue.sourcePortID());
    }

    {
      // Set Float value with source should persist source port to output value
      Value inputValue = Value(1.0);
      XCTAssertEqual(Type::FLOAT, inputValue.type());
      inputValue.setSourcePortIDIfNotSet(customSourcePortID);
      XCTAssertEqual(customSourcePortID, inputValue.sourcePortID());
      self.inputValue = inputValue;
      [self evaluate];
      Value outputValue = self.outputValue;
      XCTAssertEqual(Type::FLOAT, outputValue.type());
      XCTAssertEqual((Float)outputValue, 1.0);
      XCTAssertEqual(customSourcePortID, self.outputValue.sourcePortID());
    }

    {
      // Set Integer value should set source port as output port on output value
      // due to casting to Float
      Value inputValue = Value((Integer)2);
      XCTAssertEqual(Type::INTEGER, inputValue.type());
      inputValue.setSourcePortIDIfNotSet(customSourcePortID);
      XCTAssertEqual(customSourcePortID, inputValue.sourcePortID());
      self.inputValue = inputValue;
      [self evaluate];
      Value outputValue = self.outputValue;
      XCTAssertEqual(Type::FLOAT, outputValue.type());
      XCTAssertEqual((Integer)outputValue, 2);
      XCTAssertEqual(outputPortID, self.outputValue.sourcePortID());
    }
  } else {
    XCTFail(@"Unable to get an Float splitter.");
  }
}

@end
