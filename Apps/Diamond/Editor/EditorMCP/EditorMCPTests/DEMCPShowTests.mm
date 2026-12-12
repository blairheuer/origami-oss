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
#import <EditorLib/DEModelController.h>
#import <EditorMCP/DEMCPShowTool.h>
#import <EditorTestInfra/DETestEditor.h>
#import <EditorTestInfra/DTComposition.h>
#import <MCPServer/DEMCPToolResult.h>
#import <Model/DECanvasStateModel.h>
#import <Model/DECompactIdentifierRegistry.h>
#import <Model/DEComposition.h>
#import <Model/DEPatchModel.h>
#import <Utils/DESafeAccess.h>
#import <Utils/NSArray+DAdditions.h>

using namespace diamond::engine;

NS_ASSUME_NONNULL_BEGIN

@interface DEMCPShowTests : XCTestCase
@end

@implementation DEMCPShowTests {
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
  [_testEditor evaluateAndWaitEditorUpdate:self];
}

- (NSString *)_idOf:(DEIdentifier)identifier inContainer:(DEPatchContainer *)container
{
  return [[_modelController compactIdentifierRegistryForContainer:container] compactStringForIdentifier:identifier];
}

- (NSString *)_rootIDOf:(DEIdentifier)identifier
{
  return [self _idOf:identifier inContainer:_modelController.composition.root];
}

/// The state on success, or the error message under `error`.
- (NSDictionary<NSString *, id> *)_show:(NSDictionary<NSString *, id> *)arguments
{
  return [[DEMCPShowTool showWithArguments:arguments editor:_editor modelController:_modelController]
    mapSuccess:^id(id JSONObject) {
      return DESafeDictionary(JSONObject) ?: @ {};
    }
    error:^id(NSString *message) {
      return @ {@"error" : message};
    }];
}

- (void)test_aMixOfPatchesAndLayers_isSelectedTogether_inTheRootFromAComponent_andFramed
{
  [_editor editMainComponentAndPushOnStack:_component observingInstance:DEIdentifierInvalid];

  NSDictionary<NSString *, id> *const state =
    [self _show:@{@"container" : @"root", @"ids" : @[ [self _rootIDOf:2000], [self _rootIDOf:4100] ]}];
  XCTAssertNil(state[@"error"]);
  XCTAssertEqualObjects(state[@"container"], @"root");
  XCTAssertEqualObjects(state[@"focus"], @"patchEditor");
  XCTAssertEqualObjects(state[@"selection"],
                        (@{@"patches" : @[ [self _rootIDOf:2000] ], @"layers" : @[ [self _rootIDOf:4100] ]}));
  XCTAssertEqualObjects(_testEditor.revealedPatches, (@[ @2000, @4100 ]));
  DECanvasStateModel *const screenState = [_modelController.composition.canvasStates
    de_firstObjectPassingTest:^BOOL(DECanvasStateModel *canvasState, NSUInteger idx, BOOL *stop) {
      return canvasState.patchID == 4000;
    }];
  XCTAssertEqual(_editor.selectedRenderer, screenState.stateID);
}

- (void)test_onlyLayers_putTheKeyboardInTheLayerList
{
  NSDictionary<NSString *, id> *const state =
    [self _show:@{@"container" : @"root", @"ids" : @[ [self _rootIDOf:4100] ]}];
  XCTAssertEqualObjects(state[@"focus"], @"layers");
  XCTAssertEqualObjects(state[@"selection"], (@{@"patches" : @[], @"layers" : @[ [self _rootIDOf:4100] ]}));
}

- (void)test_aPath_entersThatInstance_andSelectsInIt
{
  NSString *const innerID = [self _idOf:5100 inContainer:_component];
  NSDictionary<NSString *, id> *const state = [self _show:@{
    @"container" : _component.prototype,
    @"ids" : @[ innerID ],
    @"path" : @[ @{@"instance" : [self _rootIDOf:6000]} ],
  }];
  XCTAssertNil(state[@"error"]);
  XCTAssertEqualObjects(state[@"container"], _component.prototype);
  XCTAssertEqualObjects(state[@"observing"], @"instance");
  XCTAssertEqualObjects(state[@"path"],
                        (@[ @{@"container" : @"root", @"instance" : [self _rootIDOf:6000], @"loopIndex" : @0} ]));
  XCTAssertEqualObjects(state[@"selection"], (@{@"patches" : @[ innerID ], @"layers" : @[]}));
  XCTAssertNil(state[@"note"]);
}

- (void)test_withoutAPath_aComponentOpensAsItsMainComponent
{
  NSDictionary<NSString *, id> *const state = [self _show:@{@"container" : _component.prototype}];
  XCTAssertEqualObjects(state[@"container"], _component.prototype);
  XCTAssertEqualObjects(state[@"observing"], @"defaults");
  XCTAssertNil(state[@"path"]);
  XCTAssertTrue(
    [DESafeString(state[@"note"]) containsString:@"Card has 1 instance in this document"], @"%@", state[@"note"]);
}

- (void)test_aLoopIndexBeyondTheLoopCount_stopsInTheContainerThatHoldsTheInstance
{
  NSDictionary<NSString *, id> *const state = [self _show:@{
    @"container" : _component.prototype,
    @"path" : @[ @{@"instance" : [self _rootIDOf:6000], @"loopIndex" : @3} ],
  }];
  XCTAssertTrue([DESafeString(state[@"error"]) hasPrefix:@"Stopped in root"], @"%@", state);
  XCTAssertTrue(_editor.currentContainer.isRoot);
}

- (void)test_mistakes_areExplained_andLeaveTheEditorWhereItWas
{
  XCTAssertTrue([DESafeString([self _show:@{@"container" : @"root", @"ids" : @[ @"zzzzz" ]}][@"error"])
    hasPrefix:@"Not patches or layers of root: zzzzz"]);
  XCTAssertTrue([DESafeString([self _show:@{@"container" : @"nope"}][@"error"]) hasPrefix:@"Unknown component: nope"]);
  XCTAssertTrue([DESafeString(
    [self _show:@{@"container" : @"root", @"path" : @[ @{@"instance" : [self _rootIDOf:6000]} ]}][@"error"])
    hasPrefix:@"`path` leads to"]);
  XCTAssertTrue([DESafeString([self
    _show:@{@"container" : _component.prototype, @"path" : @[ @{@"instance" : [self _rootIDOf:2000]} ]}][@"error"])
    hasPrefix:@"`path` step"]);
  XCTAssertTrue(_editor.currentContainer.isRoot);
}

@end

NS_ASSUME_NONNULL_END
