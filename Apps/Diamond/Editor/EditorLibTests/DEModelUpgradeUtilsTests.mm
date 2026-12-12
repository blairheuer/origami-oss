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
#import <Model/DEIdentifierMap.h>
#import <Model/DEModelUpgradeUtils.h>
#import <Model/DEValue.h>

using namespace diamond::engine;

@interface DEModelUpgradeUtilsTests : XCTestCase
@end

@implementation DEModelUpgradeUtilsTests

- (void)test_remapPortValues
{
  const DEIdentifier portUnstructuredTag = 100;
  const DEIdentifier portExistingLayerTag = 101;
  const DEIdentifier portMissingLayerTag = 102;

  const ID myComponentID = 1000;
  const Integer unstructuredNumber = 2000;
  const ID rectangleID = 3000;
  const ID missingLayerID = 4000;

  // Build a simple comp with one layer for testing
  DTComposition c = DTComposition(1000)
                      .mainComponent(DTMainComponent("My Component")
                                       .input(
                                         {
                                           .name = "Unstructured Not Layer",
                                           .tag = portUnstructuredTag,
                                           .type = Type::UNSTRUCTURED,
                                         },
                                         Value(Unstructured(unstructuredNumber)))
                                       .input(
                                         {
                                           .name = "Existing Layer",
                                           .tag = portExistingLayerTag,
                                           .type = Type::UNSTRUCTURED,
                                           .subtype = to_underlying(SubtypeUnstructured::LayerID),
                                         },
                                         Value(Unstructured(rectangleID)))
                                       .input(
                                         {
                                           .name = "Missing Layer",
                                           .tag = portMissingLayerTag,
                                           .type = Type::UNSTRUCTURED,
                                           .subtype = to_underlying(SubtypeUnstructured::LayerID),
                                         },
                                         Value(Unstructured(missingLayerID))))
                      .child(DTPatchComponentInstance("My Component", myComponentID))
                      .child(DTRectangle(rectangleID));

  NSError *error = nil;
  DETestEditor *testEditor = [DETestEditor editorFromTestComposition:c test:self error:&error];
  XCTAssertNil(error, @"error %@", error.description);

  DEPatchContainer *sourceContainer = testEditor.modelController.composition.root;

  DEComponentInstance *componentInstance = [sourceContainer findPatchWithIdentifier:myComponentID];
  XCTAssertNotNil(componentInstance, @"Could not find component instance for ports.");

  // Use a basic mapping function that just increments for easy testing.
  DEIdentifierMap identifierMap = ^(DEIdentifier key) {
    return key + 1;
  };

  {
    // Test arbitrary port gets remapped
    const DEIdentifier originalPortID = 10000; // Arbitrary
    const DEIdentifier remappedPortID = identifierMap(originalPortID);

    auto originalPortValues = [DIdentifierDictionary newWithSingleValue:[DEValue valueWithBool:YES]
                                                          forIdentifier:originalPortID];
    auto remappedPortValues = remapPortValuesWithPreviousPatchGraph(
      originalPortValues, sourceContainer.patchGraph, identifierMap, DEIdentifierInvalid, DEIdentifierInvalid);
    auto expectedPortValues = [DIdentifierDictionary newWithSingleValue:[DEValue valueWithBool:YES]
                                                          forIdentifier:remappedPortID];
    XCTAssertEqualObjects(
      expectedPortValues, remappedPortValues, @"Port identifier should have been remapped, but not port value.");
  }

  {
    // Test port with unstructured number value that does NOT exist as a layer is NOT remapped.
    const DEIdentifier originalPortID = [componentInstance findInputPortWithTag:portUnstructuredTag].identifier;
    const DEIdentifier remappedPortID = identifierMap(originalPortID);

    auto originalPortValues =
      [DIdentifierDictionary newWithSingleValue:[DEValue valueWithUnstructured:@(unstructuredNumber)]
                                  forIdentifier:originalPortID];
    auto remappedPortValues = remapPortValuesWithPreviousPatchGraph(
      originalPortValues, sourceContainer.patchGraph, identifierMap, DEIdentifierInvalid, DEIdentifierInvalid);
    auto expectedPortValues =
      [DIdentifierDictionary newWithSingleValue:[DEValue valueWithUnstructured:@(unstructuredNumber)]
                                  forIdentifier:remappedPortID];
    XCTAssertEqualObjects(
      expectedPortValues, remappedPortValues, @"Port identifier should have been remapped, but not port value.");
  }

  {
    // Test port with unstructured number value that DOES exist as a layer IS remapped.
    const DEIdentifier originalPortID = [componentInstance findInputPortWithTag:portExistingLayerTag].identifier;
    const DEIdentifier remappedPortID = identifierMap(originalPortID);

    auto originalPortValues = [DIdentifierDictionary newWithSingleValue:[DEValue valueWithUnstructured:@(rectangleID)]
                                                          forIdentifier:originalPortID];
    auto remappedPortValues = remapPortValuesWithPreviousPatchGraph(
      originalPortValues, sourceContainer.patchGraph, identifierMap, DEIdentifierInvalid, DEIdentifierInvalid);
    auto expectedPortValues =
      [DIdentifierDictionary newWithSingleValue:[DEValue valueWithUnstructured:@(identifierMap(rectangleID))]
                                  forIdentifier:remappedPortID];
    XCTAssertEqualObjects(
      expectedPortValues, remappedPortValues, @"Port identifier and port value should have been remapped.");
  }

  {
    // Test port with layer value that DOES NOT exist as a layer IS removed.
    const DEIdentifier originalPortID = [componentInstance findInputPortWithTag:portMissingLayerTag].identifier;
    const DEIdentifier remappedPortID = identifierMap(originalPortID);

    auto originalPortValues =
      [DIdentifierDictionary newWithSingleValue:[DEValue valueWithUnstructured:@(missingLayerID)]
                                  forIdentifier:originalPortID];
    auto remappedPortValues = remapPortValuesWithPreviousPatchGraph(
      originalPortValues, sourceContainer.patchGraph, identifierMap, DEIdentifierInvalid, DEIdentifierInvalid);
    auto expectedPortValues =
      [DIdentifierDictionary newWithSingleValue:[DEValue valueWithUnstructured:@(missingLayerID)]
                                  forIdentifier:remappedPortID];

    XCTAssertEqualObjects(expectedPortValues,
                          remappedPortValues,
                          @"Port identifier should stay the same, we keep the expectation of an invalid layer.");
  }
}

@end
