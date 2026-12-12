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
#import <EditorMCP/DEMCPRuntimeValuesTool.h>
#import <EditorTestInfra/DETestEditor.h>
#import <EditorTestInfra/DTComposition.h>
#import <MCPServer/DEMCPToolResult.h>
#import <Model/DECompactIdentifierRegistry.h>
#import <Model/DEComposition.h>
#import <Model/DEPatchModel.h>
#import <Utils/DESafeAccess.h>

using namespace diamond::engine;

NS_ASSUME_NONNULL_BEGIN

@interface DEMCPRuntimeValuesTests : XCTestCase
@end

@implementation DEMCPRuntimeValuesTests {
  DETestEditor *_testEditor;
  DEModelController *_modelController;
  DEComponent *_component;
}

- (void)setUp
{
  [super setUp];
  DTComposition c =
    DTComposition(1000)
      .mainComponent(DTMainComponent("Card", 5000).child(DTSplitter(Type::FLOAT, "Inner", 5100).input(Value(7.0))))
      .child(DTPatchComponentInstance("Card", 6000))
      .child(DTSplitter(Type::FLOAT, "Speed", 2000).input(Value(3.0)))
      .child(DTSplitter(Type::FLOAT, "Other", 2100).input(Value(1.0)))
      .child(DTScreen(4000).child(DTRectangle(4100)));

  NSError *error = nil;
  _testEditor = [DETestEditor editorFromTestComposition:c test:self error:&error];
  XCTAssertNil(error, @"%@", error);
  _modelController = _testEditor.editor.modelController;
  _component = _modelController.composition.documentComponents.anyObject;
  [_testEditor evaluateAndWaitEditorUpdate:self];
}

- (NSString *)_idOf:(DEIdentifier)identifier inContainer:(DEPatchContainer *)container
{
  return [[_modelController compactIdentifierRegistryForContainer:container] compactStringForIdentifier:identifier]
    ?: @"";
}

- (NSString *)_rootIDOf:(DEIdentifier)identifier
{
  return [self _idOf:identifier inContainer:_modelController.composition.root];
}

/// The result on success, or the error message under `error`, once the engine answered.
- (NSDictionary<NSString *, id> *)_runtimeValues:(NSDictionary<NSString *, id> *)arguments
{
  NSMutableArray<NSDictionary<NSString *, id> *> *const results = [NSMutableArray array];
  XCTestExpectation *const answered = [self expectationWithDescription:@"answered"];
  [DEMCPRuntimeValuesTool runtimeValuesWithArguments:arguments
                                     modelController:_modelController
                                          completion:^(DEMCPToolResult *result) {
                                            [results addObject:[result
                                                                 mapSuccess:^id(id JSONObject) {
                                                                   return DESafeDictionary(JSONObject) ?: @ {};
                                                                 }
                                                                 error:^id(NSString *message) {
                                                                   return @ {@"error" : message};
                                                                 }]];
                                            [answered fulfill];
                                          }];
  [self waitForExpectations:@[ answered ] timeout:10];
  return results.firstObject ?: @{};
}

- (void)test_theRoot_hasWhatEachPatchComputes_fromTheViewer
{
  NSDictionary<NSString *, id> *const values = [self _runtimeValues:@{@"container" : @"root"}];
  XCTAssertNil(values[@"error"]);
  XCTAssertEqualObjects(values[@"observing"], @"viewer");
  XCTAssertNotNil(values[@"frame"]);
  XCTAssertEqualObjects(values[@"patches"][[self _rootIDOf:2000]][@"outputs"], (@{@"Out[0]" : @3}));
  XCTAssertEqualObjects(values[@"patches"][[self _rootIDOf:2100]][@"outputs"], (@{@"Out[0]" : @1}));
}

- (void)test_aPath_readsThatInstance
{
  NSDictionary<NSString *, id> *const values = [self _runtimeValues:@{
    @"container" : _component.prototype,
    @"path" : @[ @{@"instance" : [self _rootIDOf:6000]} ],
  }];
  XCTAssertNil(values[@"error"]);
  XCTAssertEqualObjects(values[@"observing"], @"instance");
  XCTAssertEqualObjects(values[@"patches"][[self _idOf:5100 inContainer:_component]][@"outputs"], (@{@"Out[0]" : @7}));
}

- (void)test_patches_narrowsTheResult
{
  NSDictionary<NSString *, id> *const values =
    [self _runtimeValues:@{@"container" : @"root", @"patches" : @[ [self _rootIDOf:2000] ]}];
  XCTAssertEqualObjects([values[@"patches"] allKeys], @[ [self _rootIDOf:2000] ]);
}

- (void)test_aMainComponentNobodyRuns_isNotRunning
{
  NSDictionary<NSString *, id> *const values = [self _runtimeValues:@{@"container" : _component.prototype}];
  XCTAssertTrue([DESafeString(values[@"error"]) containsString:@"is not running"], @"%@", values);
}

- (void)test_unknownIdsAndPorts_areExplained
{
  NSDictionary<NSString *, id> *const values = [self _runtimeValues:@{
    @"container" : @"root",
    @"patches" : @[ @"zzzzz" ],
    @"fullLoops" : @[ [NSString stringWithFormat:@"%@.Nope", [self _rootIDOf:2000]] ],
  }];
  XCTAssertTrue([DESafeString(values[@"error"]) hasPrefix:@"Not in root"], @"%@", values);
  XCTAssertTrue([DESafeString(values[@"error"]) containsString:@"zzzzz"]);
  XCTAssertTrue([DESafeString(values[@"error"]) containsString:@".Nope"]);
}

@end

NS_ASSUME_NONNULL_END
