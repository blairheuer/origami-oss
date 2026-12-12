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
#import <Model/DETypeInfo.h>

@interface DEPortBindingReadWriteInfoTests : XCTestCase
@end

@implementation DEPortBindingReadWriteInfoTests {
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

#pragma mark - Tests

- (void)testMappingForWholePortBindingInStartState
{
  DEMockDocumentInfo info = [_mockDocumentBuilder simplePatchModelWithPortBound:DELayerPortTag::Enable];
  DEPortBindingModel *model = [info.bindingsState bindingsForLayerPatch:info.firstSublayer.identifier].firstObject;
  XCTAssertNotNil(model, @"Expected to get a valid binding model");

  DEPortBindingReadWriteInfo *readWriteInfo = [model readWriteInfoModel];
  XCTAssertNotNil(readWriteInfo, @"Expected to get read write info for this state");

  const auto &mapping = [readWriteInfo portMappingForPortsRepresentingLayerPort];
  XCTAssertEqual(mapping.size(), 1, @"Expected a single mapping as this is a whole port binding");

  XCTAssertEqualObjects(mapping.at(0).portRepresentingOriginalPort,
                        [[model patchRepresentingBindingForEntirePort] startValuePortForBindingPatchOrCombiner],
                        @"Expected the layer port to be represented by the binding port");
}

- (void)testMappingForComponentInStartState
{
  NSUInteger component = 1; /* Y binding */
  DEMockDocumentInfo info = [_mockDocumentBuilder simplePatchModelWithPortBound:DELayerPortTag::Position
                                                                      component:component];
  DEPortBindingModel *model = [info.bindingsState bindingsForLayerPatch:info.firstSublayer.identifier].firstObject;
  XCTAssertNotNil(model, @"Expected to get a valid binding model");

  DEPortBindingReadWriteInfo *readWriteInfo = [model readWriteInfoModel];
  XCTAssertNotNil(readWriteInfo, @"Expected to get read write info for this state");

  const auto &mapping = [readWriteInfo portMappingForPortsRepresentingLayerPort];
  NSUInteger expectedCount =
    DEValueTypeNumberOfComponents([info.firstSublayer findInputPortWithTag:DELayerPortTag::Position].typeInfo.type);
  XCTAssertEqual(mapping.size(), expectedCount, @"Expected this to match the component count for the layer port type");

  for (NSUInteger i = 0; i < expectedCount; i++) {
    if (i == component) {
      // Because this is the home state our binding will fake a 'legacy' binding by hiding certain ports. In these cases we want to write to the Value port, not the start value port
      XCTAssertEqualObjects(mapping.at(i).portRepresentingOriginalPort,
                            [[model patchRepresentingBindingForPortComponent:i] valuePortForBindingPatchOrCombiner],
                            @"Expected the layer port to be represented by the binding port");
    } else {
      XCTAssertEqualObjects(mapping.at(i).portRepresentingOriginalPort,
                            model.hiddenVectorPatch.inputs[i],
                            @"Expected the layer port to be represented by an input on the vector patch");
    }
  }
}

@end
