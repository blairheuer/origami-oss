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

#include "../Engine/builtins/splitter.h"

#include "BuiltinTest.h"

using namespace diamond::engine;

@interface SnapshotObservedValuesTests : BuiltinTest
@end

@implementation SnapshotObservedValuesTests

- (Builtin)builtin {
  return Builtin::SPLITTER;
}

- (std::unique_ptr<PatchPrototype>)patchPrototypeImpl {
  return std::make_unique<SplitterPatch>();
}

- (PortID)resultPortID {
  return [self getPatch].outputs.front().identifier;
}

- (void)testASnapshotHasTheCurrentValuesOfTheContainer {
  [self setInputValue:Value(3.0) forPortTag:SplitterPatch::Ports::INPUT];
  [self evaluate];

  const auto snapshot = self.rendererBridgeEvaluator->snapshotObservedValues(
      IDInvalid, emptyPatchIndexPath(), 0, {});
  XCTAssertTrue(snapshot.has_value());
  XCTAssertEqual(3.0, (Float)snapshot->portValues.at(self.resultPortID));
}

- (void)testASnapshotLeavesTheValueObserversPendingChangesAlone {
  const auto& evaluator = self.rendererBridgeEvaluator;
  evaluator->setObservedValueContext(IDInvalid, emptyPatchIndexPath(), 0, {});
  [self evaluate];
  DValueMap firstValues;
  folly::F14FastSet<PortID> removed;
  folly::F14FastSet<PortID> looped;
  DLoopMap fullLoops;
  folly::F14FastMap<ID, LoopCount> patchLoopCounts;
  folly::F14FastMap<ID, LoopCount> layerLoopCounts;
  std::vector<Connection> backwardsEdges;
  folly::F14FastMap<PatchID, Float> evaluationTimes;
  evaluator->transferObservedValues(
      firstValues,
      removed,
      looped,
      fullLoops,
      patchLoopCounts,
      layerLoopCounts,
      backwardsEdges,
      evaluationTimes);

  [self setInputValue:Value(5.0) forPortTag:SplitterPatch::Ports::INPUT];
  [self evaluate];
  const auto snapshot = evaluator->snapshotObservedValues(
      IDInvalid, emptyPatchIndexPath(), 0, {});
  XCTAssertEqual(5.0, (Float)snapshot->portValues.at(self.resultPortID));

  // The observer still reports the change the snapshot also saw.
  DValueMap changedValues;
  evaluator->transferObservedValues(
      changedValues,
      removed,
      looped,
      fullLoops,
      patchLoopCounts,
      layerLoopCounts,
      backwardsEdges,
      evaluationTimes);
  XCTAssertEqual(5.0, (Float)changedValues.at(self.resultPortID));
}

- (void)testAnotherEvaluatorOrAPathThatLeadsNowhereHasNoSnapshot {
  [self evaluate];
  const auto& evaluator = self.rendererBridgeEvaluator;
  XCTAssertFalse(
      evaluator->snapshotObservedValues(42, emptyPatchIndexPath(), 0, {})
          .has_value());
  XCTAssertFalse(evaluator
                     ->snapshotObservedValues(
                         IDInvalid, emptyPatchIndexPath().child(9999, 0), 0, {})
                     .has_value());
}

@end
