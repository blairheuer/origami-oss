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
#import <EditorMCP/DEMCPRenderTreeTool.h>
#import <EditorTestInfra/DETestEditor.h>
#import <EditorTestInfra/DTComposition.h>
#import <Model/DECompactIdentifierRegistry.h>
#import <Model/DEComposition.h>
#import <Model/DEPatchModel.h>
#import <Utils/DESafeAccess.h>
#import <Utils/NSArray+DAdditions.h>

NS_ASSUME_NONNULL_BEGIN

@interface DEMCPRenderTreeTests : XCTestCase
@end

@implementation DEMCPRenderTreeTests {
  DETestEditor *_testEditor;
  DEModelController *_modelController;
}

- (void)setUp
{
  [super setUp];
  DTComposition c = DTComposition(1000).child(DTScreen(4000).child(DTRectangle(4100)).child(DTRectangle(4200)));

  NSError *error = nil;
  _testEditor = [DETestEditor editorFromTestComposition:c test:self error:&error];
  XCTAssertNil(error, @"%@", error);
  _modelController = _testEditor.editor.modelController;
  [_testEditor evaluateAndWaitEditorUpdate:self];
}

- (NSString *)_rootIDOf:(DEIdentifier)identifier
{
  return [[_modelController compactIdentifierRegistryForContainer:_modelController.composition.root]
           compactStringForIdentifier:identifier]
    ?: @"";
}

- (NSDictionary<NSString *, id> *)_treeSince:(nullable NSNumber *)since frame:(int64_t)frame
{
  const diamond::engine::RenderState renderState = [_testEditor getRenderState];
  return [DEMCPRenderTreeTool treeForRenderState:renderState frame:frame since:since modelController:_modelController];
}

- (void)test_theTree_hasEachLayer_byReadIds_frontToBack_throughComponentInstances
{
  NSDictionary<NSString *, id> *const tree = [self _treeSince:nil frame:10];
  XCTAssertEqualObjects(tree[@"frame"], @10);
  XCTAssertNotNil(tree[@"root"][@"size"]);
  NSArray<NSDictionary<NSString *, id> *> *const layers = DESafeArray(tree[@"layers"]);
  XCTAssertEqual(layers.count, 1u);
  NSDictionary<NSString *, id> *const screen = layers.firstObject;
  XCTAssertEqualObjects(screen[@"id"], [self _rootIDOf:4000]);
  XCTAssertEqualObjects(screen[@"container"], @"root");

  // A Screen is a component: its children sit in its Sublayer Container, inside the instance.
  NSDictionary<NSString *, id> *const sublayerContainer = DESafeArray(screen[@"children"]).firstObject;
  XCTAssertEqualObjects(sublayerContainer[@"path"],
                        (@[ @{@"container" : @"root", @"instance" : [self _rootIDOf:4000], @"loopIndex" : @0} ]));
  NSArray<NSDictionary<NSString *, id> *> *const rectangles = DESafeArray(sublayerContainer[@"children"]);
  // Front to back, like read and the layer list (the test DSL lists layers top-down).
  XCTAssertEqualObjects([rectangles map:^id(NSDictionary<NSString *, id> *rectangle) {
                          return rectangle[@"id"];
                        }],
                        (@[ [self _rootIDOf:4100], [self _rootIDOf:4200] ]));
  XCTAssertEqualObjects(rectangles.firstObject[@"container"], @"root");
  XCTAssertEqualObjects(rectangles.firstObject[@"type"], @"standardShape");
  XCTAssertEqualObjects(rectangles.firstObject[@"size"], (@{@"W" : @300, @"H" : @300}));
}

- (void)test_since_returnsOnlyChangedLayers_orTheWholeTreeAfterARestart
{
  NSDictionary<NSString *, id> *const nothingChanged = [self _treeSince:@1000000 frame:2000000];
  XCTAssertEqualObjects(nothingChanged[@"changed"], @[]);
  XCTAssertNil(nothingChanged[@"layers"]);

  NSDictionary<NSString *, id> *const restarted = [self _treeSince:@50 frame:3];
  XCTAssertEqualObjects(restarted[@"restarted"], @YES);
  XCTAssertNotNil(restarted[@"layers"]);
}

@end

NS_ASSUME_NONNULL_END
