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

#import <EditorTestInfra/DETestEditor.h>
#import <EditorTestInfra/DTComposition.h>
#import <Engine/builtins/SpringConverterPatch.h>
#import <Engine/core/builtins.h>
#import <Model/DEPatchModel+Search.h>
#import <PreferencesEngine/Preferences.h>
#import <diamond/utils/math.h>

@interface SpringTests : XCTestCase
@end

@implementation SpringTests

- (void)setUp
{
  [super setUp];

#if DEBUG
  diamond::engine::resetSharedBuiltinRegistryForTesting();
#endif
}

- (void)testSpringAnimationPatch
{
  using namespace diamond::engine;

  const ID springPatchID = DEIdentifierCreate();

  DTComposition c =
    DTComposition().child(DTBuiltinPatch(Type::FLOAT, "Spring Animation", "builtin.springAnimation", springPatchID));

  NSError *error = nil;
  DETestEditor *testEditor = [DETestEditor editorFromTestComposition:c
                                                            settings:{.stepFirstFrame = NO}
                                                                test:self
                                                               error:&error];
  XCTAssertNil(error, @"error %@", error.description);

  const auto springPatch =
    [testEditor.modelController.composition.root.patchGraph findPatchWithIdentifier:springPatchID];
  const auto springOutput = springPatch.outputs.firstObject;
  const auto springInput = springPatch.inputs.firstObject;

  Float (^currentOutput)(void) = ^(void) {
    return testEditor.modelController.portValues[@(springOutput.identifier)].floatValue
      ?: springOutput.defaultValue.floatValue;
  };

  [testEditor evaluateAndWaitEditorUpdate:self];

  DEValue *startValue = [DEValue valueWithFloat:1.0];
  [testEditor.modelController.portValuesManager writeValue:startValue forPort:springInput.identifier];

  const Float tolerance = 0.000001;

  // Tests the first 6 frames of the Spring Animation Patch
  XCTAssertTrue(diamond::math::FloatsEqualWithTolerance(0.0, currentOutput(), tolerance));

  [testEditor evaluateAndWaitEditorUpdate:self];
  const auto v1 = preferences::useOptimizedSpringPatch() ? 0.017435 : 0.014521;
  XCTAssertTrue(diamond::math::FloatsEqualWithTolerance(v1, currentOutput(), tolerance));

  [testEditor evaluateAndWaitEditorUpdate:self];
  const auto v2 = preferences::useOptimizedSpringPatch() ? 0.060861 : 0.054614;
  XCTAssertTrue(diamond::math::FloatsEqualWithTolerance(v2, currentOutput(), tolerance));

  [testEditor evaluateAndWaitEditorUpdate:self];
  const auto v3 = preferences::useOptimizedSpringPatch() ? 0.121853 : 0.111012;
  XCTAssertTrue(diamond::math::FloatsEqualWithTolerance(v3, currentOutput(), tolerance));

  [testEditor evaluateAndWaitEditorUpdate:self];
  const auto v4 = preferences::useOptimizedSpringPatch() ? 0.193727 : 0.181261;
  XCTAssertTrue(diamond::math::FloatsEqualWithTolerance(v4, currentOutput(), tolerance));

  [testEditor evaluateAndWaitEditorUpdate:self];
  const auto v5 = preferences::useOptimizedSpringPatch() ? 0.271276 : 0.256393;
  XCTAssertTrue(diamond::math::FloatsEqualWithTolerance(v5, currentOutput(), tolerance));

  [testEditor evaluateAndWaitEditorUpdate:self];
  const auto v6 = preferences::useOptimizedSpringPatch() ? 0.350533 : 0.332247;
  XCTAssertTrue(diamond::math::FloatsEqualWithTolerance(v6, currentOutput(), tolerance));
}

- (void)testSpringAnimationPatchOriginal
{
  using namespace diamond::engine;

  // Save original preference setting
  bool originalOptimizedSetting = preferences::useOptimizedSpringPatch();

  // Force use of original SpringAnimationPatch (not optimized)
  preferences::setUseOptimizedSpringPatch(false);

  const ID springPatchID = DEIdentifierCreate();

  DTComposition c =
    DTComposition().child(DTBuiltinPatch(Type::FLOAT, "Spring Animation", "builtin.springAnimation", springPatchID));

  NSError *error = nil;
  DETestEditor *testEditor = [DETestEditor editorFromTestComposition:c
                                                            settings:{.stepFirstFrame = NO}
                                                                test:self
                                                               error:&error];
  XCTAssertNil(error, @"error %@", error.description);

  const auto springPatch =
    [testEditor.modelController.composition.root.patchGraph findPatchWithIdentifier:springPatchID];
  const auto springOutput = springPatch.outputs.firstObject;
  const auto springInput = springPatch.inputs.firstObject;

  Float (^currentOutput)(void) = ^(void) {
    return testEditor.modelController.portValues[@(springOutput.identifier)].floatValue
      ?: springOutput.defaultValue.floatValue;
  };

  [testEditor evaluateAndWaitEditorUpdate:self];

  DEValue *startValue = [DEValue valueWithFloat:1.0];
  [testEditor.modelController.portValuesManager writeValue:startValue forPort:springInput.identifier];

  const Float tolerance = 0.000001;

  // Tests the first 6 frames of the original Spring Animation Patch
  XCTAssertTrue(diamond::math::FloatsEqualWithTolerance(0.0, currentOutput(), tolerance));

  [testEditor evaluateAndWaitEditorUpdate:self];
  XCTAssertTrue(diamond::math::FloatsEqualWithTolerance(0.014521, currentOutput(), tolerance));

  [testEditor evaluateAndWaitEditorUpdate:self];
  XCTAssertTrue(diamond::math::FloatsEqualWithTolerance(0.054614, currentOutput(), tolerance));

  [testEditor evaluateAndWaitEditorUpdate:self];
  XCTAssertTrue(diamond::math::FloatsEqualWithTolerance(0.111012, currentOutput(), tolerance));

  [testEditor evaluateAndWaitEditorUpdate:self];
  XCTAssertTrue(diamond::math::FloatsEqualWithTolerance(0.181261, currentOutput(), tolerance));

  [testEditor evaluateAndWaitEditorUpdate:self];
  XCTAssertTrue(diamond::math::FloatsEqualWithTolerance(0.256393, currentOutput(), tolerance));

  [testEditor evaluateAndWaitEditorUpdate:self];
  XCTAssertTrue(diamond::math::FloatsEqualWithTolerance(0.332247, currentOutput(), tolerance));

  // Restore original preference setting
  preferences::setUseOptimizedSpringPatch(originalOptimizedSetting);
}

- (void)testSpringConverter
{
  using namespace diamond::engine;

  const ID springPatchID = DEIdentifierCreate();

  DTComposition c =
    DTComposition().child(DTBuiltinPatch(Type::FLOAT, "Spring Converter", "builtin.springConverter", springPatchID));

  NSError *error = nil;
  DETestEditor *testEditor = [DETestEditor editorFromTestComposition:c
                                                            settings:{.stepFirstFrame = NO}
                                                                test:self
                                                               error:&error];
  XCTAssertNil(error, @"error %@", error.description);

  const auto springPatch =
    [testEditor.modelController.composition.root.patchGraph findPatchWithIdentifier:springPatchID];

  // Get the ports
  const auto tensionOutput = [springPatch findOutputPortWithTag:SpringConverterPatch::Ports::Tension];
  XCTAssertNotNil(tensionOutput, "Could not found tension port");

  const auto frictionOutput = [springPatch findOutputPortWithTag:SpringConverterPatch::Ports::Friction];
  XCTAssertNotNil(frictionOutput, "Could not found friction port");

  const auto bouncinessOutput = [springPatch findOutputPortWithTag:SpringConverterPatch::Ports::Bounciness];
  XCTAssertNotNil(bouncinessOutput, "Could not found bounciness port");

  const auto speedOutput = [springPatch findOutputPortWithTag:SpringConverterPatch::Ports::Speed];
  XCTAssertNotNil(speedOutput, "Could not found speed port");

  const auto responseInput = [springPatch findInputPortWithTag:SpringConverterPatch::Ports::Response];
  XCTAssertNotNil(responseInput, "Could not found response port");

  [testEditor evaluateAndWaitEditorUpdate:self];

  DEValue *startValue = [DEValue valueWithFloat:0.45];
  [testEditor.modelController.portValuesManager writeValue:startValue forPort:responseInput.identifier];

  [testEditor evaluateAndWaitEditorUpdate:self];

  Float (^valueFromPort)(DEPortModel *port) = ^(DEPortModel *port) {
    return testEditor.modelController.portValues[@(port.identifier)].floatValue ?: port.defaultValue.floatValue;
  };

  const Float tolerance = 0.00001;

  XCTAssertTrue(diamond::math::FloatsEqualWithTolerance(194.95515, valueFromPort(tensionOutput), tolerance),
                @"Incorrect value for tension");

  XCTAssertTrue(diamond::math::FloatsEqualWithTolerance(23.03835, valueFromPort(frictionOutput), tolerance),
                @"Incorrect value for friction");

  XCTAssertTrue(diamond::math::FloatsEqualWithTolerance(3.268, valueFromPort(bouncinessOutput), tolerance),
                @"Incorrect value for bounciness");

  XCTAssertTrue(diamond::math::FloatsEqualWithTolerance(5.07254, valueFromPort(speedOutput), tolerance),
                @"Incorrect value for speed");
}

@end
