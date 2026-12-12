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

#import <EditorLib/DEEditorConnectionManager.h>
#import <EditorLib/DEEditorCreateBindingIntent.h>
#import <EditorLib/DEPortValuesManager.h>
#import <EditorModel/DEInsertionModel.h>
#import <EditorRemodel/DEEditorFocus.h>
#import <EditorTestInfra/DEMockDocumentTestUtils.h>
#import <EditorTestInfra/DEPatchLibrary+TestUtils.h>
#import <Model/DECanvasStateModel.h>
#import <Model/DECommonPorts.h>
#import <Model/DEPatchAndValuesModel.h>
#import <Model/DEPatchEditorData.h>
#import <Model/DEPatchModel+Classifications.h>
#import <Model/DEPatchModel+Mutations.h>
#import <Model/DEPatchModel+Search.h>
#import <Model/DEPortBindingModel.h>
#import <Model/DEPortBindingReadWriteInfo.h>
#import <Model/DEPortBindingsState.h>
#import <Model/DEPortModel.h>

@interface DEPortBindingModelTests : XCTestCase
@end

@implementation DEPortBindingModelTests {
  DEMockDocumentTestUtils *_mockDocumentBuilder;
}

- (void)setUp
{
  [super setUp];

  _mockDocumentBuilder = [[DEMockDocumentTestUtils alloc]
    initWithPatchLibrary:[DEPatchLibrary readOnlyTestPatchLibrary]
       connectionManager:[[DEEditorConnectionManager alloc]
                           initWithPortValuesManager:[[DEPortValuesManager alloc] initWithDataSource:nil
                                                                                          mainLookup:nil
                                                                                            delegate:nil]]];
}

#pragma mark - Start/Artboard Binding Tests

- (void)testBindingModelShouldBeNilForNoBindings
{
  DEMockDocumentInfo info = [_mockDocumentBuilder simplePatchModelWithNonBoundLayer];
  XCTAssertEqual([info.bindingsState bindingsForLayerPatch:info.firstSublayer.identifier].count,
                 0,
                 @"Expected No bindings for this layer!");
}

- (void)testInfoFromWholePortBinding
{
  DEIdentifier portTag = DELayerPortTag::Opacity;
  DEMockDocumentInfo info = [_mockDocumentBuilder simplePatchModelWithPortBound:portTag];
  DEPortModel *opacityPort = [info.firstSublayer findInputPortWithTag:portTag];
  XCTAssertNotNil(opacityPort, @"Expected to find an opacity port on this layer");

  // Are we bound?
  DEPortBindingModel *model = [info.bindingsState bindingForLayerPort:opacityPort.identifier
                                                              onPatch:info.firstSublayer.identifier];
  XCTAssertNotNil(model, @"Expected to get a binding model for the opacity port");
  XCTAssertTrue(model.isBoundToEntirePort, @"Expected this to be bound to the entire port");
  const auto targetInfo = [model targetPortAndPatchForComponent:NSNotFound];
  XCTAssertTrue(targetInfo);
  XCTAssertEqualObjects(targetInfo->port, opacityPort, @"Expected the target port to be the layer port here");

  // Did we get a valid patch?
  DEBuiltinInstance *bindingPatch = [model patchRepresentingBindingForEntirePort];
  XCTAssertNotNil(bindingPatch, @"Expected to get a binding patch");
  XCTAssertTrue(bindingPatch.isLayerBindingOrCombiner, @"Expected this patch to be a layer binding patch");

  // Ensure whole port binding only
  for (NSUInteger i = 0; i < DEMaxComponentCount; i++) {
    XCTAssertFalse([model componentBound:i], @"Didn't expect any components to be bound for a whole port");
  }
}

- (void)testBindingWithSingleComponent
{
  DEIdentifier portTag = DELayerPortTag::Position;
  NSUInteger component = 1; /* Y port */
  DEMockDocumentInfo info = [_mockDocumentBuilder simplePatchModelWithPortBound:portTag component:component];
  DEPortModel *positionPort = [info.firstSublayer findInputPortWithTag:portTag];
  XCTAssertNotNil(positionPort, @"Expected to find a position port on this layer");

  // Are we bound?
  DEPortBindingModel *model = [info.bindingsState bindingForLayerPort:positionPort.identifier
                                                              onPatch:info.firstSublayer.identifier];
  XCTAssertNotNil(model, @"Expected to get a binding model for the position port");

  // Make sure only one component is bound
  for (NSUInteger i = 0; i < DEMaxComponentCount; i++) {
    if (i == component) {
      XCTAssertTrue([model componentBound:i], @"Expected component %lu to be bound", i);
    } else {
      XCTAssertFalse([model componentBound:i], @"Didn't expect component %lu to be bound", i);
    }
  }

  // Did we get a valid patch?
  DEBuiltinInstance *bindingPatch = [model patchRepresentingBindingForPortComponent:component];
  XCTAssertNotNil(bindingPatch, @"Expected to get a binding patch");
  XCTAssertTrue(bindingPatch.isLayerBindingOrCombiner, @"Expected this patch to be a layer binding patch");

  // Ensure we get a valid hidden vector patch
  DEPatchInstance *vector = model.hiddenVectorPatch;
  XCTAssertNotNil(vector, @"Expected this binding to have a hidden vector patch");
  const auto targetInfo = [model targetPortAndPatchForComponent:component];
  XCTAssertTrue(targetInfo);
  XCTAssertEqualObjects(
    targetInfo->port, vector.inputs[component], @"Expected the target port to be an input on the vector patch");

  // Ensure not a whole port binding
  XCTAssertFalse(model.isBoundToEntirePort, @"Expected this to be bound to components");
}

@end
