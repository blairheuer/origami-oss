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
#import <EditorLib/DEEditorFocus+Constructors.h>
#import <EditorLib/DEModelController.h>
#import <EditorMCP/DEMCPEditorStateTool.h>
#import <EditorTestInfra/DETestEditor.h>
#import <EditorTestInfra/DTComposition.h>
#import <Model/DECompactIdentifierRegistry.h>
#import <Model/DEComposition.h>
#import <Model/DEPatchModel.h>

using namespace diamond::engine;

NS_ASSUME_NONNULL_BEGIN

@interface DEMCPEditorStateTests : XCTestCase
@end

@implementation DEMCPEditorStateTests {
  DETestEditor *_testEditor;
  DEEditor *_editor;
  DEModelController *_modelController;
  DEComponent *_component;
}

- (void)setUp
{
  [super setUp];
  DTComposition c = DTComposition(1000)
                      .mainComponent(DTMainComponent("Card", 5000).child(DTSplitter(Type::FLOAT, "Inner", 5100)))
                      .child(DTPatchComponentInstance("Card", 6000))
                      .child(DTSplitter(Type::FLOAT, "Speed", 2000))
                      .child(DTScreen(4000).child(DTRectangle(4100)));

  NSError *error = nil;
  _testEditor = [DETestEditor editorFromTestComposition:c test:self error:&error];
  XCTAssertNil(error, @"%@", error);
  _editor = _testEditor.editor;
  _modelController = _editor.modelController;
  _component = _modelController.composition.documentComponents.anyObject;
  XCTAssertNotNil(_component);
}

- (NSString *)_rootIDOf:(DEIdentifier)identifier
{
  return [[_modelController compactIdentifierRegistryForContainer:_modelController.composition.root]
    compactStringForIdentifier:identifier];
}

- (NSDictionary<NSString *, id> *)_state
{
  return [DEMCPEditorStateTool stateOfEditor:_editor modelController:_modelController];
}

- (void)test_atTheRoot_reportsTheViewer_andSplitsTheSelectionIntoPatchesAndLayers
{
  _editor.focus = [DEEditorFocus graphPatches:@[ @2000, @4100 ]];

  NSDictionary<NSString *, id> *const state = [self _state];
  XCTAssertEqualObjects(state[@"container"], @"root");
  XCTAssertNil(state[@"name"]);
  XCTAssertNil(state[@"path"]);
  XCTAssertEqualObjects(state[@"observing"], @"viewer");
  XCTAssertEqualObjects(state[@"focus"], @"patchEditor");
  XCTAssertEqualObjects(state[@"selection"],
                        (@{@"patches" : @[ [self _rootIDOf:2000] ], @"layers" : @[ [self _rootIDOf:4100] ]}));
}

- (void)test_insideAnInstance_reportsThePathFromTheRoot
{
  [_editor editMainComponentAndPushOnStack:_component observingInstance:6000];
  [_testEditor evaluateAndWaitEditorUpdate:self];

  NSDictionary<NSString *, id> *const state = [self _state];
  XCTAssertEqualObjects(state[@"container"], _component.prototype);
  XCTAssertEqualObjects(state[@"name"], @"Card");
  XCTAssertEqualObjects(state[@"path"],
                        (@[ @{@"container" : @"root", @"instance" : [self _rootIDOf:6000], @"loopIndex" : @0} ]));
  XCTAssertEqualObjects(state[@"observing"], @"instance");
  XCTAssertNil(state[@"loop"]);
}

- (void)test_aComponentEditedDirectly_showsItsDefaults_withoutAPath
{
  [_editor editMainComponentAndPushOnStack:_component observingInstance:DEIdentifierInvalid];
  [_testEditor evaluateAndWaitEditorUpdate:self];

  NSDictionary<NSString *, id> *const state = [self _state];
  XCTAssertEqualObjects(state[@"container"], _component.prototype);
  XCTAssertNil(state[@"path"]);
  XCTAssertEqualObjects(state[@"observing"], @"defaults");
}

@end

NS_ASSUME_NONNULL_END
