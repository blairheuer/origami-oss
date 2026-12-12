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

#import <set>
#import <vector>

#import <diamond/foundation/PatchIndexPath.h>

using namespace diamond::engine;

@interface PatchIndexPathTests : XCTestCase

@end

@implementation PatchIndexPathTests

const PatchID patchIDA = 1000;
const PatchID patchIDB = 2002;
const PatchID patchIDC = 3333;
const LoopIndex loopIndexA = 0;
const LoopIndex loopIndexB = 1;
const LoopIndex loopIndexC = 4;

- (void)testConstructor {
  PatchIndexPath patchIndexPath(patchIDA, loopIndexA);
  XCTAssertEqual(patchIndexPath.depth(), 1);
  XCTAssertEqual(patchIndexPath.lastPatchID(), patchIDA);
  XCTAssertEqual(patchIndexPath.lastLoopIndex(), loopIndexA);
}

- (void)testEqualityOperatorSingleStepPath {
  PatchIndexPath patchIndexPath1(patchIDA, loopIndexA);
  PatchIndexPath patchIndexPath2(patchIDA, loopIndexA);
  XCTAssertTrue(
      patchIndexPath1 == patchIndexPath2,
      @"Same patch ID and same loop index should be equal.");
  PatchIndexPath patchIndexPath3(patchIDB, loopIndexA);
  XCTAssertFalse(
      patchIndexPath2 == patchIndexPath3,
      @"Different patch id and same loop index should not be equal.");
  PatchIndexPath patchIndexPath4(patchIDB, loopIndexB);
  XCTAssertFalse(
      patchIndexPath3 == patchIndexPath4,
      @"Same patch id and different loop index should not be equal.");
  XCTAssertFalse(
      patchIndexPath1 == patchIndexPath4,
      @"Different patch id and different loop index should not be equal.");
}

- (void)testEqualityOperatorMultiStepPath {
  PatchIndexPath patchIndexPath1(patchIDA, loopIndexA);
  PatchIndexPath patchIndexPath2(patchIDA, loopIndexA);
  patchIndexPath1 = patchIndexPath1.child(patchIDB, loopIndexB);
  patchIndexPath2 = patchIndexPath2.child(patchIDB, loopIndexB);
  XCTAssertTrue(
      patchIndexPath1 == patchIndexPath2,
      @"Two 2-step paths with same steps should be equal.");
  PatchIndexPath patchIndexPath3 = patchIndexPath1.child(patchIDB, loopIndexB);
  PatchIndexPath patchIndexPath4 = patchIndexPath1.child(patchIDC, loopIndexB);
  XCTAssertFalse(
      patchIndexPath3 == patchIndexPath4,
      @"Two 2-step paths with the second step having a different patch ID should not be equal.");
  PatchIndexPath patchIndexPath5 = patchIndexPath2.child(patchIDC, loopIndexC);
  PatchIndexPath patchIndexPath6 = patchIndexPath2.child(patchIDC, loopIndexB);
  XCTAssertFalse(
      patchIndexPath5 == patchIndexPath6,
      @"Two 2-step paths with the second step having a different loop index should not be equal.");
  PatchIndexPath patchIndexPath7 = patchIndexPath1.child(patchIDA, loopIndexC);
  PatchIndexPath patchIndexPath8 = patchIndexPath1.child(patchIDB, loopIndexB);
  XCTAssertFalse(
      patchIndexPath7 == patchIndexPath8,
      @"Two 2-step paths with the second step having a different patch id and a different loop index should not be equal.");
  XCTAssertFalse(
      patchIndexPath1 == patchIndexPath6,
      @"A 2-step path and a 3-step path should not be equal");
}

- (void)testPartialParentMatch {
  PatchIndexPath parent =
      PatchIndexPath(patchIDA, loopIndexA).child(patchIDB, loopIndexB);
  PatchIndexPath child = PatchIndexPath(patchIDA, loopIndexA)
                             .child(patchIDB, loopIndexB)
                             .child(patchIDC, loopIndexC);

  XCTAssertTrue(child.isDirectChildOf(parent));
  XCTAssertTrue(child.matchesParentAndPatchID(parent, patchIDC));

  XCTAssertFalse(
      child.matchesParentAndPatchID(parent, patchIDA),
      @"The patch ID shouldn't match");
  XCTAssertFalse(
      child.matchesParentAndPatchID(child, patchIDC),
      @"The parent shouldn't match");
  XCTAssertFalse(
      child.isDirectChildOf(child),
      @"A path shouldn't match as a parent of itself");
  XCTAssertFalse(
      parent.isDirectChildOf(child),
      @"Parent and child are swapped and shouldn't pass");

  PatchIndexPath single(patchIDA, loopIndexA);
  PatchIndexPath empty = {};
  XCTAssertTrue(
      single.isDirectChildOf(empty),
      @"The empty path should match as the parent");
  XCTAssertTrue(
      single.matchesParentAndPatchID(empty, patchIDA),
      @"The empty path should match as the parent");

  XCTAssertFalse(
      single.isDirectChildOf(single),
      @"Single element shouldn't be parent of itself");
  XCTAssertFalse(
      empty.isDirectChildOf(empty),
      @"Empty isn't a child of anything, not even itself");

  const int veryLongPathLastIndex = 47;
  PatchIndexPath veryLongPath = {};
  PatchIndexPath veryLongPathParent = {};
  for (int index = 0; index <= veryLongPathLastIndex; index++) {
    veryLongPath = veryLongPath.child(index, index * 10);
    if (index != veryLongPathLastIndex) {
      veryLongPathParent = veryLongPathParent.child(index, index * 10);
    }
  }

  XCTAssertTrue(veryLongPath.isDirectChildOf(veryLongPathParent));
  XCTAssertTrue(veryLongPath.isDirectChildOf(*veryLongPath.parent()));
  XCTAssertTrue(veryLongPath.matchesParentAndPatchID(
      veryLongPathParent, veryLongPathLastIndex));

  const auto grandparent = *veryLongPathParent.parent();
  XCTAssertTrue(veryLongPathParent.isDirectChildOf(grandparent));
  XCTAssertFalse(veryLongPath.isDirectChildOf(grandparent));
}

- (void)testHashOperator {
  PatchIndexPath patchIndexPath1(patchIDA, loopIndexA);
  PatchIndexPath patchIndexPath2(patchIDA, loopIndexA);
  PatchIndexPath patchIndexPath3(patchIDA, loopIndexB);
  PatchIndexPath patchIndexPath4(patchIDB, loopIndexA);
  XCTAssertEqual(
      std::hash<diamond::engine::PatchIndexPath>{}(patchIndexPath1),
      std::hash<diamond::engine::PatchIndexPath>{}(patchIndexPath2));
  XCTAssertNotEqual(
      std::hash<diamond::engine::PatchIndexPath>{}(patchIndexPath1),
      std::hash<diamond::engine::PatchIndexPath>{}(patchIndexPath3));
  XCTAssertNotEqual(
      std::hash<diamond::engine::PatchIndexPath>{}(patchIndexPath1),
      std::hash<diamond::engine::PatchIndexPath>{}(patchIndexPath4));
  XCTAssertNotEqual(
      std::hash<diamond::engine::PatchIndexPath>{}(patchIndexPath3),
      std::hash<diamond::engine::PatchIndexPath>{}(patchIndexPath4));
}

- (void)testChild {
  const PatchIndexPath parentPatchIndexPath(patchIDA, loopIndexA);
  const PatchIndexPath childPatchIndexPath =
      parentPatchIndexPath.child(patchIDB, loopIndexB);
  XCTAssertTrue(childPatchIndexPath.depth() == 2);
  XCTAssertEqual(childPatchIndexPath.lastPatchID(), patchIDB);
  XCTAssertEqual(childPatchIndexPath.lastLoopIndex(), loopIndexB);

  const auto returnedParentPatchIndexPath = childPatchIndexPath.parent();
  if (returnedParentPatchIndexPath.has_value()) {
    XCTAssertEqual(*returnedParentPatchIndexPath, parentPatchIndexPath);
  } else {
    XCTFail(@"Child path should have a parent path.");
  }
}

- (void)testParent {
  const PatchIndexPath& patchIndexPathZeroStep = emptyPatchIndexPath();
  const auto patchIndexPathZeroStepParent = patchIndexPathZeroStep.parent();
  XCTAssertFalse(
      patchIndexPathZeroStepParent.has_value(),
      @"A 0-step PatchIndexPath should have a std::nullopt parent.");

  const PatchIndexPath patchIndexPathOneStep(patchIDA, loopIndexA);
  const auto patchIndexPathOneStepParent = patchIndexPathOneStep.parent();
  if (patchIndexPathOneStepParent.has_value()) {
    XCTAssertTrue(
        patchIndexPathOneStepParent->depth() == 0,
        "A 1-step PatchIndexPath's parent should be empty.");
  } else {
    XCTFail(@"A 1-step PatchIndexPath should should have a parent.");
  }

  const PatchIndexPath patchIndexPathTwoStep =
      patchIndexPathOneStep.child(patchIDB, loopIndexB);
  const auto patchIndexPathTwoStepParent = patchIndexPathTwoStep.parent();
  if (patchIndexPathTwoStepParent.has_value()) {
    XCTAssertTrue(
        patchIndexPathTwoStepParent->depth() == 1,
        "A 1-step PatchIndexPath's parent should have 1 element.");
    XCTAssertTrue(patchIndexPathTwoStepParent->lastPatchID() == patchIDA);
    XCTAssertTrue(patchIndexPathTwoStepParent->lastLoopIndex() == loopIndexA);
  } else {
    XCTFail(@"A 2-step PatchIndexPath should should have a parent.");
  }
}

- (void)testLegacyPatchIDAndLoopIndex {
  PatchIndexPath path(patchIDA, loopIndexA);
  XCTAssertEqual(path.legacyPatchID(), patchIDA);
  XCTAssertEqual(path.legacyLoopIndex(), loopIndexA);

  path = path.child(patchIDB, loopIndexB);
  XCTAssertEqual(path.legacyPatchID(), patchIDA ^ patchIDB);
  XCTAssertEqual(path.legacyLoopIndex(), loopIndexB);

  path = path.child(patchIDC, loopIndexC);
  XCTAssertEqual(path.legacyPatchID(), patchIDA ^ patchIDB ^ patchIDC);
  XCTAssertEqual(path.legacyLoopIndex(), loopIndexC);
}

- (void)testLastPatchIDAndLoopIndex {
  PatchIndexPath path(patchIDA, loopIndexA);
  XCTAssertEqual(path.lastPatchID(), patchIDA);
  XCTAssertEqual(path.lastLoopIndex(), loopIndexA);

  path = path.child(patchIDB, loopIndexB);
  XCTAssertEqual(path.lastPatchID(), patchIDB);
  XCTAssertEqual(path.lastLoopIndex(), loopIndexB);

  path = path.child(patchIDC, loopIndexC);
  XCTAssertEqual(path.lastPatchID(), patchIDC);
  XCTAssertEqual(path.lastLoopIndex(), loopIndexC);
}

- (void)testWithLastLoopIndex {
  PatchIndexPath path(patchIDA, loopIndexA);
  XCTAssertEqual(path.lastPatchID(), patchIDA);
  XCTAssertEqual(path.lastLoopIndex(), loopIndexA);

  path = path.withLastLoopIndex(loopIndexB);
  XCTAssertEqual(path.lastPatchID(), patchIDA);
  XCTAssertEqual(path.lastLoopIndex(), loopIndexB);

  path = path.child(patchIDB, loopIndexC);
  XCTAssertEqual(path.lastPatchID(), patchIDB);
  XCTAssertEqual(path.lastLoopIndex(), loopIndexC);

  path = path.withLastLoopIndex(loopIndexA);
  XCTAssertEqual(path.lastPatchID(), patchIDB);
  XCTAssertEqual(path.lastLoopIndex(), loopIndexA);
}

- (void)testCanFixedAndDynamicStorage {
  PatchIndexPath path;
  XCTAssert(path.empty(), @"Path starts as empty.");

  // Add children to 2X the amount we can keep in fixed storage to make sure we
  // can add them on to the fixed storage and switch into adding them into the
  // dynamic storage.
  const size_t count = PatchIndexPathMaxFixedCount * 2;
  for (size_t idx = 0; idx < count; ++idx) {
    path = path.child(idx * 1000, idx);
    XCTAssertEqual(path.depth(), idx + 1);
    XCTAssertEqual(path.lastPatchID(), idx * 1000);
    XCTAssertEqual(path.lastLoopIndex(), idx);
  }

  // Then get parent all the way back to make sure that we can do that in the
  // dynamic storage and switch to having it just in the fixed storage.
  for (size_t idx = 0; idx < count; ++idx) {
    const size_t reverseIdx = count - idx - 1;
    XCTAssertEqual(path.depth(), reverseIdx + 1);
    XCTAssertEqual(path.lastPatchID(), reverseIdx * 1000);
    XCTAssertEqual(path.lastLoopIndex(), reverseIdx);
    const auto parent = path.parent();
    if (parent.has_value()) {
      path = *parent;
    } else {
      XCTFail(@"Expected to get parent for child path: %@.", @(idx));
      break;
    }
  }

  XCTAssert(
      path.empty(),
      @"Path should return to empty path after child/parent logic.");
}

- (void)testEnumerate {
  PatchIndexPath path(patchIDA, loopIndexA);
  path = path.child(patchIDB, loopIndexB);
  path = path.child(patchIDC, loopIndexC);

  // Hits all in the right order.
  {
    size_t visitCount = 0;
    path.enumerate(
        [&visitCount](
            const PatchID patchID,
            const LoopIndex loopIndex,
            const size_t depth) -> bool {
          ++visitCount;
          if (visitCount == 1) {
            XCTAssertEqual(depth, 0);
            XCTAssertEqual(patchID, patchIDA);
            XCTAssertEqual(loopIndex, loopIndexA);
          } else if (visitCount == 2) {
            XCTAssertEqual(depth, 1);
            XCTAssertEqual(patchID, patchIDB);
            XCTAssertEqual(loopIndex, loopIndexB);
          } else if (visitCount == 3) {
            XCTAssertEqual(depth, 2);
            XCTAssertEqual(patchID, patchIDC);
            XCTAssertEqual(loopIndex, loopIndexC);
          }
          return true;
        });
    XCTAssertEqual(visitCount, 3);
  }

  // Stops when returning false.
  {
    size_t visitCount = 0;
    path.enumerate(
        [&visitCount](
            const PatchID patchID,
            const LoopIndex loopIndex,
            const size_t depth) -> bool {
          ++visitCount;
          return depth < 1;
        });
    XCTAssertEqual(visitCount, 2);
  }
}

- (void)testLessThanIsStrictWeakOrdering {
  // A smaller patch ID with a larger loop index used to compare less in both
  // directions, which aborts libc++ hardened std::set insertion.
  const std::vector<PatchIndexPath> paths = {
      PatchIndexPath(patchIDA, loopIndexC),
      PatchIndexPath(patchIDB, loopIndexA),
      PatchIndexPath(patchIDB, loopIndexB),
      PatchIndexPath(patchIDC, loopIndexA),
      PatchIndexPath(patchIDA, loopIndexA).child(patchIDB, loopIndexC),
      PatchIndexPath(patchIDA, loopIndexB).child(patchIDA, loopIndexA),
      PatchIndexPath(patchIDB, loopIndexA).child(patchIDA, loopIndexC),
  };

  for (const auto& a : paths) {
    XCTAssertFalse(a < a);
    for (const auto& b : paths) {
      XCTAssertFalse(a < b && b < a);
      XCTAssertEqual(!(a < b) && !(b < a), a == b);
      for (const auto& c : paths) {
        if (a < b && b < c) {
          XCTAssertTrue(a < c);
        }
      }
    }
  }

  XCTAssertTrue(
      PatchIndexPath(patchIDA, loopIndexC) <
      PatchIndexPath(patchIDB, loopIndexA));
  XCTAssertTrue(
      PatchIndexPath(patchIDA, loopIndexA) <
      PatchIndexPath(patchIDA, loopIndexB));
  XCTAssertTrue(
      PatchIndexPath(patchIDA, loopIndexA) <
      PatchIndexPath(patchIDA, loopIndexA).child(patchIDA, loopIndexA));

  const std::set<PatchIndexPath> pathSet(paths.begin(), paths.end());
  XCTAssertEqual(pathSet.size(), paths.size());
}

@end
