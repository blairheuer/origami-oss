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

#import <EditorLib/DECommentMembership.h>
#import <EditorLib/DEEditor.h>
#import <EditorLib/DEModelController.h>
#import <EditorTestInfra/DETestEditor.h>
#import <EditorTestInfra/DTComposition.h>
#import <Model/DECommonPatches.h>
#import <Model/DECommonPorts.h>
#import <Model/DEComposition.h>
#import <Model/DEPatchGraph.h>
#import <Model/DEPatchModel+Mutations.h>
#import <Utils/NSArray+DAdditions.h>

using namespace diamond::engine;

NS_ASSUME_NONNULL_BEGIN

@interface CommentMembershipTests : XCTestCase
@end

@implementation CommentMembershipTests

- (void)test_commentMembership_isTheSmallestCommentThatFullyContainsEachPatch
{
  // Comment sizes are in grid columns and half rows (DECommentPatchViewLayout); positions in grid columns and rows.
  DTComposition c = DTComposition(1000)
                      .child(DTBuiltinPatch(Type::FLOAT, "Outer", diamond::fromNSString(DEPatchPrototypeComment), 2000)
                               .input(DECommentPortTagSize, Value(FloatVec2 {100.0, 100.0})))
                      .child(DTBuiltinPatch(Type::FLOAT, "Inner", diamond::fromNSString(DEPatchPrototypeComment), 3000)
                               .input(DECommentPortTagSize, Value(FloatVec2 {30.0, 20.0})))
                      .child(DTSplitter(Type::FLOAT, "In Inner", 4000))
                      .child(DTSplitter(Type::FLOAT, "In Outer", 5000))
                      .child(DTSplitter(Type::FLOAT, "Outside", 6000))
                      .child(DTSplitter(Type::FLOAT, "Across the Inner edge", 7000));

  NSError *error = nil;
  DETestEditor *const testEditor = [DETestEditor editorFromTestComposition:c test:self error:&error];
  XCTAssertNil(error, @"%@", error);
  DEModelController *const modelController = testEditor.editor.modelController;
  DERoot *const root = modelController.composition.root;

  NSDictionary<NSNumber *, NSValue *> *const positions = @{
    @2000 : [NSValue valueWithPoint:NSMakePoint(0, 0)],
    @3000 : [NSValue valueWithPoint:NSMakePoint(5, 5)],
    @4000 : [NSValue valueWithPoint:NSMakePoint(8, 8)],
    @5000 : [NSValue valueWithPoint:NSMakePoint(60, 30)],
    @6000 : [NSValue valueWithPoint:NSMakePoint(300, 300)],
    @7000 : [NSValue valueWithPoint:NSMakePoint(33, 8)],
  };
  NSArray<DEPatchInstance *> *const placed = [root.patchGraph.patches map:^id(DEPatchInstance *patch) {
    return [patch modelWithPosition:positions[@(patch.identifier)].pointValue];
  }];
  DERoot *const placedRoot = [root modelWithPatchGraph:[root.patchGraph modelWithPatches:placed]];

  DECommentMembership *const membership = [modelController commentMembershipForContainer:placedRoot];
  XCTAssertEqual([membership commentContainingPatch:3000], 2000u);
  XCTAssertEqual([membership commentContainingPatch:4000], 3000u);
  XCTAssertEqual([membership commentContainingPatch:5000], 2000u);
  XCTAssertEqual([membership commentContainingPatch:6000], DEIdentifierInvalid);
  // Only partly inside the inner comment, so it belongs to the outer one.
  XCTAssertEqual([membership commentContainingPatch:7000], 2000u);
  XCTAssertEqual([membership commentContainingPatch:2000], DEIdentifierInvalid);
  XCTAssertEqualObjects([membership patchesInComment:2000], (@[ @3000, @5000, @7000 ]));
  XCTAssertEqualObjects([membership patchesInComment:3000], (@[ @4000 ]));

  // Cached until the document changes.
  XCTAssertEqual([modelController commentMembershipForContainer:placedRoot], membership);
}

@end

NS_ASSUME_NONNULL_END
