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

#import <OCMock/OCMock.h>
#import <XCTest/XCTest.h>

#import <ComponentInfoLib/DEComponentPopoverMutationController.h>
#import <ComponentInfoLib/DEComponentPopoverPortDetailsViewController.h>
#import <ComponentInfoLib/DEEditableComponentWrapper.h>
#import <EditorLib/DEExternalMediaCoordinator.h>
#import <EditorLib/DEResourceManager.h>
#import <EditorLib/DEStyleLibrary.h>
#import <EditorModel/DEInsertionModel.h>
#import <Model/DEPortEditorData.h>
#import <Model/DEPortModel.h>
#import <Model/DETypeInfo+Factories.h>
#import <Model/DEValue.h>
#import <Model/DEValueFormatter.h>
#import <Model/DEValueType.h>
#import <ViewUtils/DEEnumEditorView.h>
#import <ViewUtils/DEFormDropdownField.h>

#pragma mark - Expose Private Interface for Testing

@interface DEComponentPopoverPortDetailsViewController (Testing) <DEComponentPopoverMutationObserver,
                                                                  DEEnumEditorViewDelegate>
@end

#pragma mark - Test Class

@interface DEComponentPopoverPortDetailsViewControllerTests : XCTestCase
@end

@implementation DEComponentPopoverPortDetailsViewControllerTests {
  id _mockMutationController;
  id _mockComponent;
  id _mockValueFormatter;
  id _mockResourceManager;
  id _mockMediaCoordinator;
  id _mockStyleLibrary;
  DEPortModel *_port;
}

#pragma mark - Helpers

- (DEPortModel *)_portWithIdentifier:(DEIdentifier)identifier typeInfo:(DETypeInfo *)typeInfo
{
  return [[DEPortModel alloc] initWithName:@"TestPort"
                                identifier:identifier
                                       tag:1
                                  typeInfo:typeInfo
                              defaultValue:[DEValue valueWithFloat:0]
                                editorData:[DEPortEditorData defaultEditorData]
                              loopBehavior:DEPortLoopBehavior::Default
                             virtualPortID:DEIdentifierInvalid];
}

- (DEComponentPopoverPortDetailsViewController *)_createViewControllerWithPort:(DEPortModel *)port isInput:(BOOL)isInput
{
  DESelectedPortsProvider provider = ^NSArray<DEPortModel *> *
  {
    return @[ port ];
  };

  return [[DEComponentPopoverPortDetailsViewController alloc] initWithPort:port
                                                     selectedPortsProvider:provider
                                                                   isInput:isInput
                                                        mutationController:_mockMutationController
                                                            valueFormatter:_mockValueFormatter
                                                           resourceManager:_mockResourceManager
                                                          mediaCoordinator:_mockMediaCoordinator
                                                              styleLibrary:_mockStyleLibrary];
}

#pragma mark - Setup / Teardown

- (void)setUp
{
  [super setUp];
  _mockMutationController = OCMClassMock([DEComponentPopoverMutationController class]);
  _mockComponent = OCMClassMock([DEEditableComponentWrapper class]);
  _mockValueFormatter = OCMClassMock([DEValueFormatter class]);
  _mockResourceManager = OCMClassMock([DEResourceManager class]);
  _mockMediaCoordinator = OCMProtocolMock(@protocol(DEExternalMediaCoordinator));
  _mockStyleLibrary = OCMClassMock([DEStyleLibrary class]);

  DETypeInfo *typeInfo = [DETypeInfo typeInfoWithType:DEValueType::FLOAT];
  _port = [self _portWithIdentifier:1001 typeInfo:typeInfo];
}

- (void)tearDown
{
  [_mockMutationController stopMocking];
  [_mockComponent stopMocking];
  [_mockValueFormatter stopMocking];
  [_mockResourceManager stopMocking];
  [_mockMediaCoordinator stopMocking];
  [_mockStyleLibrary stopMocking];
  [super tearDown];
}

#pragma mark - componentPopoverDidUpdatePortAfterMutations — Identity Check

- (void)testUpdatePort_WhenPortIdentifierDoesNotMatch_IgnoresUpdate
{
  DEComponentPopoverPortDetailsViewController *vc = [self _createViewControllerWithPort:_port isInput:YES];
  [vc loadView];

  id mockView = OCMPartialMock(vc.view);

  // Set up reject BEFORE the action
  OCMReject([mockView setNeedsLayout:YES]);

  // Create a port with a different identifier but different type
  DETypeInfo *differentType = [DETypeInfo typeInfoWithType:DEValueType::STRING];
  DEPortModel *differentPort = [self _portWithIdentifier:9999 typeInfo:differentType];

  // Even though the type is different, the identifier doesn't match so no reload should happen
  id observer = vc;
  [observer componentPopoverDidUpdatePortAfterMutations:differentPort];

  [mockView stopMocking];
}

#pragma mark - componentPopoverDidUpdatePortAfterMutations — Type Change Detection

- (void)testUpdatePort_WhenTypeChanges_TriggersFormReload
{
  DEComponentPopoverPortDetailsViewController *vc = [self _createViewControllerWithPort:_port isInput:YES];
  [vc loadView];

  id mockView = OCMPartialMock(vc.view);

  // Create a port with the same identifier but different type (FLOAT -> STRING)
  DETypeInfo *stringType = [DETypeInfo typeInfoWithType:DEValueType::STRING];
  DEPortModel *updatedPort = [self _portWithIdentifier:1001 typeInfo:stringType];

  id observer = vc;
  [observer componentPopoverDidUpdatePortAfterMutations:updatedPort];

  OCMVerify([mockView setNeedsLayout:YES]);

  [mockView stopMocking];
}

- (void)testUpdatePort_WhenSameType_DoesNotTriggerFormReload
{
  DEComponentPopoverPortDetailsViewController *vc = [self _createViewControllerWithPort:_port isInput:YES];
  [vc loadView];

  id mockView = OCMPartialMock(vc.view);

  // Set up reject BEFORE the action
  OCMReject([mockView setNeedsLayout:YES]);

  // Create a port with the same identifier and same type (FLOAT -> FLOAT)
  DETypeInfo *sameType = [DETypeInfo typeInfoWithType:DEValueType::FLOAT];
  DEPortModel *updatedPort = [self _portWithIdentifier:1001 typeInfo:sameType];

  id observer = vc;
  [observer componentPopoverDidUpdatePortAfterMutations:updatedPort];

  [mockView stopMocking];
}

- (void)testUpdatePort_WhenSubtypeChanges_TriggersFormReload
{
  // Start with a FLOAT port with generic subtype
  DETypeInfo *floatGeneric = [DETypeInfo typeInfoWithType:DEValueType::FLOAT subtype:(DEValueSubtype) {.raw = 0}];
  DEPortModel *port = [self _portWithIdentifier:1001 typeInfo:floatGeneric];
  DEComponentPopoverPortDetailsViewController *vc = [self _createViewControllerWithPort:port isInput:YES];
  [vc loadView];

  id mockView = OCMPartialMock(vc.view);

  // Create a port with the same type but different subtype
  DETypeInfo *floatDifferentSubtype = [DETypeInfo typeInfoWithType:DEValueType::FLOAT
                                                           subtype:(DEValueSubtype) {.raw = 42}];
  DEPortModel *updatedPort = [self _portWithIdentifier:1001 typeInfo:floatDifferentSubtype];

  id observer = vc;
  [observer componentPopoverDidUpdatePortAfterMutations:updatedPort];

  OCMVerify([mockView setNeedsLayout:YES]);

  [mockView stopMocking];
}

#pragma mark - componentPopoverDidUpdatePortAfterMutations — Min/Max Change Detection

- (void)testUpdatePort_WhenMinValueChanges_TriggersFormReload
{
  DEComponentPopoverPortDetailsViewController *vc = [self _createViewControllerWithPort:_port isInput:YES];
  [vc loadView];

  id mockView = OCMPartialMock(vc.view);

  // Create a port with the same type but with a min value constraint
  DETypeInfo *typeWithMin = [DETypeInfo typeInfoWithType:DEValueType::FLOAT
                                                 subtype:(DEValueSubtype) {.raw = 0}
                                            minimumValue:[DEValue valueWithFloat:0]
                                            maximumValue:nil];
  DEPortModel *updatedPort = [self _portWithIdentifier:1001 typeInfo:typeWithMin];

  id observer = vc;
  [observer componentPopoverDidUpdatePortAfterMutations:updatedPort];

  OCMVerify([mockView setNeedsLayout:YES]);

  [mockView stopMocking];
}

- (void)testUpdatePort_WhenMaxValueChanges_TriggersFormReload
{
  DEComponentPopoverPortDetailsViewController *vc = [self _createViewControllerWithPort:_port isInput:YES];
  [vc loadView];

  id mockView = OCMPartialMock(vc.view);

  // Create a port with the same type but with a max value constraint
  DETypeInfo *typeWithMax = [DETypeInfo typeInfoWithType:DEValueType::FLOAT
                                                 subtype:(DEValueSubtype) {.raw = 0}
                                            minimumValue:nil
                                            maximumValue:[DEValue valueWithFloat:100]];
  DEPortModel *updatedPort = [self _portWithIdentifier:1001 typeInfo:typeWithMax];

  id observer = vc;
  [observer componentPopoverDidUpdatePortAfterMutations:updatedPort];

  OCMVerify([mockView setNeedsLayout:YES]);

  [mockView stopMocking];
}

#pragma mark - componentPopoverDidMutateComponent

- (void)testDidMutateComponent_WhenCalled_ViewModelRemainsConsistentForSubsequentUpdates
{
  DEComponentPopoverPortDetailsViewController *vc = [self _createViewControllerWithPort:_port isInput:YES];
  [vc loadView];

  // Mutate the component — this should update the internal view model
  id observer = vc;
  id mockInsertionModel = OCMClassMock([DEInsertionModel class]);
  [observer componentPopoverDidMutateComponent:_mockComponent insertionModel:mockInsertionModel];
  [mockInsertionModel stopMocking];

  // Now verify the VC still correctly detects type changes after the mutation
  id mockView = OCMPartialMock(vc.view);

  DETypeInfo *stringType = [DETypeInfo typeInfoWithType:DEValueType::STRING];
  DEPortModel *updatedPort = [self _portWithIdentifier:1001 typeInfo:stringType];

  [observer componentPopoverDidUpdatePortAfterMutations:updatedPort];

  OCMVerify([mockView setNeedsLayout:YES]);

  [mockView stopMocking];
}

#pragma mark - Enum Editor — itemsChanged

- (void)testEnumItemsChanged_WhenCalled_MutatesPortWithNewOptions
{
  DEComponentPopoverPortDetailsViewController *vc = [self _createViewControllerWithPort:_port isInput:YES];

  NSArray<NSString *> *newOptions = @[ @"Option A", @"Option B", @"Option C" ];

  id delegate = vc;
  [delegate enumEditorView:nil itemsChanged:newOptions];

  OCMVerify([_mockMutationController mutatePort:_port byUpdatingEnumOptions:newOptions]);
}

- (void)testEnumItemsChanged_WhenCalledWithEmptyOptions_MutatesPortWithEmptyArray
{
  DEComponentPopoverPortDetailsViewController *vc = [self _createViewControllerWithPort:_port isInput:YES];

  NSArray<NSString *> *emptyOptions = @[];

  id delegate = vc;
  [delegate enumEditorView:nil itemsChanged:emptyOptions];

  OCMVerify([_mockMutationController mutatePort:_port byUpdatingEnumOptions:emptyOptions]);
}

@end
