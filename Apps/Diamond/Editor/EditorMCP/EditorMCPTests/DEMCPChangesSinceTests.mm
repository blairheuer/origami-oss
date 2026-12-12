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

#import <EditorLib/DEEditor.h>
#import <EditorLib/DEInsertionModel+Mutations.h>
#import <EditorLib/DEModelController.h>
#import <EditorLib/DEPortValuesManager.h>
#import <EditorMCP/DEMCPChangesSinceTool.h>
#import <EditorModel/DEInsertionModel.h>
#import <EditorTestInfra/DETestEditor.h>
#import <EditorTestInfra/DTComposition.h>
#import <EditorTestInfra/DTUtils.h>
#import <EditorUtils/DEUndoManager.h>
#import <Model/DECommonPorts.h>
#import <Model/DECompactIdentifierRegistry.h>
#import <Model/DEComposition.h>
#import <Model/DEPatchGraph.h>
#import <Model/DEPatchModel.h>
#import <Model/DEPatchModel+Search.h>
#import <Model/DEPortModel.h>
#import <Model/DEValue.h>

using namespace diamond::engine;

NS_ASSUME_NONNULL_BEGIN

@interface DEMCPChangesSinceTests : XCTestCase
@end

@implementation DEMCPChangesSinceTests {
  DETestEditor *_testEditor;
  DEModelController *_modelController;
  NSString *_componentPrototype;
}

- (void)setUp
{
  [super setUp];
  DTComposition c = DTComposition(1000)
                      .mainComponent(DTMainComponent("Comp", 5000).child(DTSplitter(Type::FLOAT, "Inner", 5100)))
                      .child(DTPatchComponentInstance("Comp", 6000))
                      .child(DTSplitter(Type::FLOAT, "Speed", 2000).input(Value(5.0)))
                      .child(DTSplitter(Type::FLOAT, "Copy", 3000))
                      .child(DTSplitter(Type::IMAGE, "First Image", 8000))
                      .child(DTSplitter(Type::IMAGE, "Second Image", 8100))
                      .child(DTScreen(4000));

  NSError *error = nil;
  _testEditor = [DETestEditor editorFromTestComposition:c test:self error:&error];
  XCTAssertNil(error, @"%@", error);
  _modelController = _testEditor.editor.modelController;
  _componentPrototype = _modelController.composition.documentComponents.anyObject.prototype;
  XCTAssertNotNil(_componentPrototype);
}

- (NSString *)_idOf:(DEIdentifier)identifier
{
  return [[_modelController compactIdentifierRegistryForContainer:_modelController.composition.root]
    compactStringForIdentifier:identifier];
}

- (DEIdentifier)_inputOfPatch:(DEIdentifier)patchID inContainer:(DEPatchContainer *)container
{
  return [container findPatchWithIdentifier:patchID].inputs.firstObject.identifier;
}

- (void)_writeValue:(DEValue *)value toPort:(DEIdentifier)portID
{
  DEEditor *const editor = _testEditor.editor;
  [editor.undoManager beginUndoGroupingWithIdentifier:kDEUndoGroupIdentifierDiscretePortChange];
  [_modelController.portValuesManager writeValue:value forPort:portID];
  [editor.undoManager endUndoGroupingWithIdentifier:kDEUndoGroupIdentifierDiscretePortChange];
}

/// Writes to a port in any container, not only the one shown in the editor.
- (void)_setValue:(DEValue *)value ofPort:(DEIdentifier)portID
{
  DEEditor *const editor = _testEditor.editor;
  [editor.undoManager beginUndoGroupingWithIdentifier:kDEUndoGroupIdentifierDiscretePortChange];
  [_modelController.portValuesManager updateWithPortChangeValues:@{@(portID) : value}
                                          portsWithRemovedValues:nil
                                                    registerUndo:YES
                                                breakConnections:NO];
  [editor.undoManager endUndoGroupingWithIdentifier:kDEUndoGroupIdentifierDiscretePortChange];
}

- (void)_removeValueOfPort:(DEIdentifier)portID
{
  DEEditor *const editor = _testEditor.editor;
  [editor.undoManager beginUndoGroupingWithIdentifier:kDEUndoGroupIdentifierDiscretePortChange];
  [_modelController.portValuesManager updateWithPortChangeValues:@{}
                                          portsWithRemovedValues:@[ @(portID) ]
                                                    registerUndo:YES
                                                breakConnections:NO];
  [editor.undoManager endUndoGroupingWithIdentifier:kDEUndoGroupIdentifierDiscretePortChange];
}

- (NSDictionary *)_changesSince:(uint64_t)revision components:(NSArray<NSString *> *)components
{
  return [DEMCPChangesSinceTool changesSinceRevision:revision components:components modelController:_modelController];
}

- (void)test_status_upToDateAtTheCurrentRevision_andResyncForANewerOne
{
  const uint64_t revision = _modelController.revision;
  XCTAssertEqualObjects([self _changesSince:revision components:@[ @"root" ]],
                        (@{@"status" : @"upToDate", @"revision" : @(revision)}));
  XCTAssertEqualObjects([self _changesSince:revision + 1 components:@[ @"root" ]],
                        (@{@"status" : @"resyncRequired", @"revision" : @(revision)}));
}

- (void)test_valueChanges_showOnlyTheChangedInputs_nullWhenBackToDefault_andNothingWhenChangedBack
{
  DERoot *const root = _modelController.composition.root;
  const DEIdentifier speedInput = [self _inputOfPatch:2000 inContainer:root];
  const DEIdentifier copyInput = [self _inputOfPatch:3000 inContainer:root];
  const uint64_t initialRevision = _modelController.revision;

  [self _writeValue:[DEValue valueWithFloat:7] toPort:copyInput];
  [self _removeValueOfPort:speedInput];

  NSDictionary *const changes = [self _changesSince:initialRevision components:@[ @"root" ]];
  XCTAssertEqualObjects(changes[@"status"], @"changes");
  XCTAssertEqualObjects(changes[@"fromRevision"], @(initialRevision));
  XCTAssertEqualObjects(changes[@"revision"], @(initialRevision + 2));
  NSArray *const changed = changes[@"containers"][@"root"][@"patches"][@"changed"];
  XCTAssertEqualObjects([NSSet setWithArray:changed], ([NSSet setWithArray:@[
                          @{@"id" : [self _idOf:2000], @"inputs" : @ {@"In[0]" : [NSNull null]}},
                          @{@"id" : [self _idOf:3000], @"inputs" : @ {@"In[0]" : @7}},
                        ]]));
  XCTAssertNil(changes[@"containers"][@"root"][@"patches"][@"added"]);
  XCTAssertNil(changes[@"otherChanges"]);

  // Changed back: the revision moves on, nothing to report.
  [self _writeValue:[DEValue valueWithFloat:5] toPort:speedInput];
  [self _removeValueOfPort:copyInput];
  NSDictionary *const changedBack = [self _changesSince:initialRevision components:@[ @"root" ]];
  XCTAssertEqualObjects(changedBack[@"revision"], @(initialRevision + 4));
  XCTAssertEqualObjects(changedBack[@"containers"], @{});
}

- (void)test_insertingALayer_isAnAddedEntry_andANewHierarchy
{
  const uint64_t initialRevision = _modelController.revision;
  DEEditor *const editor = _testEditor.editor;
  DEInsertionModel *const im = [[editor rootInsertionModel]
    insertInstanceFromLibrary:DTPatchConvertToLibraryInstance(_testEditor.patchLibrary, DTRectangle(7000))
                   mainLookup:_modelController.mainLookup];
  XCTAssertTrue([editor insertInsertionModel:im priorityRenderer:nil error:nil]);

  NSDictionary *const layers = [self _changesSince:initialRevision
                                        components:@[ @"root" ]][@"containers"][@"root"][@"layers"];
  XCTAssertEqualObjects([layers[@"added"] valueForKey:@"id"], (@[ [self _idOf:7000] ]));
  XCTAssertNil(layers[@"added"][0][@"children"]);
  XCTAssertTrue([[layers[@"hierarchy"] valueForKey:@"id"] containsObject:[self _idOf:7000]]);
}

- (void)test_aComponentNotKeptCurrent_isOnlyNamed_andAKeptOneGetsItsDelta
{
  DEComponent *const component = _modelController.composition.documentComponents.anyObject;
  const DEIdentifier innerInput = [self _inputOfPatch:5100 inContainer:component];
  const uint64_t initialRevision = _modelController.revision;

  [self _setValue:[DEValue valueWithFloat:3] ofPort:innerInput];

  NSDictionary *const rootOnly = [self _changesSince:initialRevision components:@[ @"root" ]];
  XCTAssertEqualObjects(rootOnly[@"containers"], @{});
  XCTAssertEqualObjects(rootOnly[@"otherChanges"], (@[ @{@"component" : _componentPrototype, @"name" : @"Comp"} ]));

  NSDictionary *const withComponent = [self _changesSince:initialRevision components:@[ @"root", _componentPrototype ]];
  XCTAssertNil(withComponent[@"otherChanges"]);
  NSString *const innerID =
    [[_modelController compactIdentifierRegistryForContainer:component] compactStringForIdentifier:5100];
  XCTAssertEqualObjects(withComponent[@"containers"][_componentPrototype][@"patches"][@"changed"],
                        (@[ @{@"id" : innerID, @"inputs" : @ {@"In[0]" : @3}} ]));
}

- (void)test_resourceHandlesThatGotLonger_areMapped_onlyIfTheAgentCouldHoldThem
{
  DERoot *const root = _modelController.composition.root;
  const uint64_t initialRevision = _modelController.revision;
  const DEOpaque first = 0xaaaaa00000000001;
  const DEOpaque second = 0xaaaaab0000000001;

  [self _setValue:[DEValue valueWithImage:first] ofPort:[self _inputOfPatch:8000 inContainer:root]];
  const uint64_t revisionWithFirstImage = _modelController.revision;
  NSString *const firstHandle =
    [[_modelController compactIdentifierRegistryForResources] compactStringForIdentifier:first];
  [self _setValue:[DEValue valueWithImage:second] ofPort:[self _inputOfPatch:8100 inContainer:root]];
  NSString *const firstHandleNow =
    [[_modelController compactIdentifierRegistryForResources] compactStringForIdentifier:first];
  XCTAssertNotEqualObjects(firstHandle, firstHandleNow, @"The second resource should lengthen the first one's handle");

  XCTAssertEqualObjects([self _changesSince:revisionWithFirstImage components:@[ @"root" ]][@"resourceHandles"],
                        (@{firstHandle : firstHandleNow}));
  // Before the first image, the agent could not hold its handle.
  XCTAssertNil([self _changesSince:initialRevision components:@[ @"root" ]][@"resourceHandles"]);
}

@end

NS_ASSUME_NONNULL_END
