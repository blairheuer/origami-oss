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
#import <EditorLib/DEValueSetter.h>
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
#import <diamond/utils/math.h>

@interface DEValueSetterTestDelegate : NSObject <DEValueSetterDelegate>
@property (nonatomic, copy) void (^onValueSetCalled)(DEValue *value, DEPortModel *port);
@end

@implementation DEValueSetterTestDelegate

- (instancetype)init
{
  self = [super init];
  if (!self) {
    return nil;
  }

  return self;
}

- (void)valueSetter:(DEValueSetter *)setter
        writePortValue:(DEValue *)value
                  port:(DEPortModel *)port
                 patch:(nonnull DEPatchInstance *)patch
  editingPortComponent:(NSUInteger)editingPortComponent
                 range:(NSRange)range
{
  _onValueSetCalled(value, port);
}

- (DIdentifierDictionary<DEValue *> *)staticPortValues
{
  return [DIdentifierDictionary new];
}

@end

@interface DEValueSetterTests : XCTestCase {
  DEMockDocumentTestUtils *_mockDocumentBuilder;
}
@end

@implementation DEValueSetterTests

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

- (void)testValueSetterResolvesToLayerPortWithNoBinding
{
  XCTestExpectation *expectation = [[XCTestExpectation alloc] initWithDescription:@"SetValue"];
  DEValueSetterTestDelegate *testDelegate = [DEValueSetterTestDelegate new];
  DEValue *toSet = [DEValue valueWithFloat:.4];

  DEMockDocumentInfo info = [_mockDocumentBuilder simplePatchModelWithNonBoundLayer];
  DEPortModel *p = [info.firstSublayer findInputPortWithTag:DELayerPortTag::Opacity];

  [testDelegate setOnValueSetCalled:^(DEValue *value, DEPortModel *port) {
    XCTAssertEqualObjects(port, p, @"Expected to write to layer port");
    XCTAssertEqualObjects(value, toSet, @"Expected to pass the correct value");
    [expectation fulfill];
  }];

  DEValueSetter *writer = [DEValueSetter
    setterWithDelegate:testDelegate
            targetPort:p
                 patch:info.firstSublayer
             component:NSNotFound
        wholePortValue:[DEValue valueWithFloat:.8]
           canvasState:DEIdentifierInvalid
          bindingModel:[info.bindingsState bindingForLayerPort:p.identifier onPatch:info.firstSublayer.identifier]];

  [writer setValue:toSet range:NSMakeRange(0, 0)];
  [self waitForExpectations:@[ expectation ] timeout:10];
}

- (void)testValueSetterResolvesToBindingInputForSingleStateBindingOnWholePort
{
  XCTestExpectation *expectation = [[XCTestExpectation alloc] initWithDescription:@"SetValue"];
  DEValueSetterTestDelegate *testDelegate = [DEValueSetterTestDelegate new];

  DEValue *toSet = [DEValue valueWithFloat:.4];
  DEIdentifier portTag = DELayerPortTag::Opacity;

  DEMockDocumentInfo info = [_mockDocumentBuilder simplePatchModelWithPortBound:portTag];
  DEPortModel *p = [info.firstSublayer findInputPortWithTag:portTag];

  [testDelegate setOnValueSetCalled:^(DEValue *value, DEPortModel *port) {
    // This should set on the input of the binding patch.
    DEPatchInstance *binding =
      [info.currentContainer findFirstInstancePassingTest:^BOOL(DEPatchInstance *_Nonnull subpatch) {
        return [subpatch isLayerBindingOrCombiner];
      }];
    XCTAssertNotNil(binding, @"Expected to get a binding patch");
    XCTAssertNotEqualObjects(port, p, @"Didn't expect to set this on the layer port");
    XCTAssertEqualObjects(port, binding.firstVisibleInputPort, @"Expected to write to the binding input port");
    XCTAssertEqualObjects(value, toSet, @"Expected to pass the correct value");
    [expectation fulfill];
  }];

  DEValueSetter *writer = [DEValueSetter
    setterWithDelegate:testDelegate
            targetPort:p
                 patch:info.firstSublayer
             component:NSNotFound
        wholePortValue:[DEValue valueWithFloat:.6]
           canvasState:DEIdentifierInvalid
          bindingModel:[info.bindingsState bindingForLayerPort:p.identifier onPatch:info.firstSublayer.identifier]];

  [writer setValue:toSet range:NSMakeRange(0, 0)];
  [self waitForExpectations:@[ expectation ] timeout:10];
}

- (void)testValueSetterResolvesToTheBindingWhenSettingABoundComponent
{
  XCTestExpectation *expectation = [[XCTestExpectation alloc] initWithDescription:@"SetValue"];
  DEValueSetterTestDelegate *testDelegate = [DEValueSetterTestDelegate new];

  DEValue *toSet = [DEValue valueWithFloat:100.];
  DEIdentifier portTag = DELayerPortTag::Position;
  NSUInteger component = 1; /* Y binding */

  DEMockDocumentInfo info = [_mockDocumentBuilder simplePatchModelWithPortBound:portTag component:component];
  DEPortModel *p = [info.firstSublayer findInputPortWithTag:portTag];
  DEPortBindingModel *bindingModel = [info.bindingsState bindingForLayerPort:p.identifier
                                                                     onPatch:info.firstSublayer.identifier];

  [testDelegate setOnValueSetCalled:^(DEValue *value, DEPortModel *port) {
    // This should set on the input of the binding patch.
    DEPatchInstance *binding =
      [info.currentContainer findFirstInstancePassingTest:^BOOL(DEPatchInstance *_Nonnull subpatch) {
        return [subpatch isLayerBindingOrCombiner];
      }];
    XCTAssertNotNil(binding, @"Expected to get a binding patch");
    XCTAssertNotEqualObjects(port, p, @"Didn't expect to set this on the layer port");
    XCTAssertEqualObjects(port, binding.firstVisibleInputPort, @"Expected to write to the binding input port");
    [expectation fulfill];
  }];

  DEValueSetter *writer = [DEValueSetter setterWithDelegate:testDelegate
                                                 targetPort:p
                                                      patch:info.firstSublayer
                                                  component:component
                                             wholePortValue:[DEValue valueWithFloatVec3:{0, 0, 0}]
                                                canvasState:DEIdentifierInvalid
                                               bindingModel:bindingModel];

  [writer setValue:toSet range:NSMakeRange(0, 0)];
  [self waitForExpectations:@[ expectation ] timeout:10];
}

- (void)testValueSetterResolvesToVectorInputWhenSettingAComponentThatsNotBound
{
  XCTestExpectation *expectation = [[XCTestExpectation alloc] initWithDescription:@"SetValue"];
  DEValueSetterTestDelegate *testDelegate = [DEValueSetterTestDelegate new];

  DEValue *toSet = [DEValue valueWithFloat:100.];
  DEIdentifier portTag = DELayerPortTag::Position;
  NSUInteger component = 0; // We will write to X but bind to Y

  DEMockDocumentInfo info = [_mockDocumentBuilder simplePatchModelWithPortBound:portTag component:1];
  DEPortModel *p = [info.firstSublayer findInputPortWithTag:portTag];
  DEPortBindingModel *bindingModel = [info.bindingsState bindingForLayerPort:p.identifier
                                                                     onPatch:info.firstSublayer.identifier];

  [testDelegate setOnValueSetCalled:^(DEValue *value, DEPortModel *port) {
    // This should set on the input of the binding patch.
    DEPatchInstance *vector = bindingModel.hiddenVectorPatch;
    XCTAssertNotNil(vector, @"Expected this binding to have a hidden vector patch");
    XCTAssertEqualObjects(port, vector.inputs[component], @"Expected to write to the vector patch input");
    [expectation fulfill];
  }];

  DEValueSetter *writer = [DEValueSetter setterWithDelegate:testDelegate
                                                 targetPort:p
                                                      patch:info.firstSublayer
                                                  component:component
                                             wholePortValue:[DEValue valueWithFloatVec3:{0, 0, 0}]
                                                canvasState:DEIdentifierInvalid
                                               bindingModel:bindingModel];

  [writer setValue:toSet range:NSMakeRange(0, 0)];
  [self waitForExpectations:@[ expectation ] timeout:10];
}

@end
