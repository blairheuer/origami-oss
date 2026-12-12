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

#include "IntermediateLayerSlice.h"

#include <iostream>

#include <diamond/DEReport/DEReport.h>
#include <diamond/foundation/PatchIndexPath.h>
#include "IntermediateLayer.h"

namespace diamond::engine::renderer {
IntermediateLayerSlice::IntermediateLayerSlice(
    std::list<IntermediateLayer>& list)
    : list(list), iterator(list.begin()) {};

bool IntermediateLayerSlice::nextLayerMatches(
    const diamond::engine::PatchIndexPath& containerPath,
    const diamond::engine::PatchID patchID,
    const diamond::engine::LoopIndex loopIndex) const {
  return iterator != list.end() &&
      iterator->originalLayerPath().lastLoopIndex() == loopIndex &&
      iterator->originalLayerPath().matchesParentAndPatchID(
          containerPath, patchID);
}

void IntermediateLayerSlice::skipLayerForBuiltin(
    const diamond::engine::PatchIndexPath& containerPath,
    const diamond::engine::PatchID patchID,
    const bool shouldSetRecursiveChildAddedOrDeletedIfMask,
    const diamond::engine::FrameNumber frameNumber) {
  // Note that here we check the originalLayerPath, which is unique for builtin
  // layer instances.
  while (iterator != list.end() &&
         iterator->originalLayerPath().matchesParentAndPatchID(
             containerPath, patchID)) {
    if (shouldSetRecursiveChildAddedOrDeletedIfMask &&
        !iterator->maskedLayers.empty()) {
      iterator->setRecursiveChildAddedOrDeleted(frameNumber);
    }
    ++iterator;
  }
}

void IntermediateLayerSlice::skipLayerForComponent(
    const diamond::engine::PatchIndexPath& containerPath,
    const diamond::engine::PatchID patchID,
    const bool shouldSetRecursiveChildAddedOrDeletedIfMask,
    const diamond::engine::FrameNumber frameNumber) {
  // Note that here we check the layerPath, which comes from this component
  // instance, and not the originalLayerPath, which comes form the
  // first-enabled-sublayer.
  while (
      iterator != list.end() &&
      iterator->layerPath().matchesParentAndPatchID(containerPath, patchID)) {
    if (shouldSetRecursiveChildAddedOrDeletedIfMask &&
        !iterator->maskedLayers.empty()) {
      iterator->setRecursiveChildAddedOrDeleted(frameNumber);
    }
    ++iterator;
  }
}

bool IntermediateLayerSlice::removeExcessLayerLoopsForBuiltin(
    const diamond::engine::PatchIndexPath& containerPath,
    const diamond::engine::PatchID patchID) {
  // Note that here we check the originalLayerPath, which is unique for builtin
  // layer instances.
  bool anyRemoved = false;
  while (iterator != list.end() &&
         iterator->originalLayerPath().matchesParentAndPatchID(
             containerPath, patchID)) {
    iterator = list.erase(iterator);
    anyRemoved = true;
  }
  return anyRemoved;
}

bool IntermediateLayerSlice::removeExcessLayerLoopsForComponent(
    const diamond::engine::PatchIndexPath& containerPath,
    const diamond::engine::PatchID patchID) {
  // Note that here we check the layerPath, which comes from this component
  // instance, and not the originalLayerPath, which comes form the
  // first-enabled-sublayer.
  bool anyRemoved = false;
  while (
      iterator != list.end() &&
      iterator->layerPath().matchesParentAndPatchID(containerPath, patchID)) {
    iterator = list.erase(iterator);
    anyRemoved = true;
  }
  return anyRemoved;
}

void IntermediateLayerSlice::assertThatIteratorIsAtEnd(void) const {
#if DEBUG
  if (iterator != list.end()) {
    // When rebuilding the IntermediateLayer hierarchy, the algorithm should
    // update the slice of the list by inserting a new layer, deleting a
    // now-disabled layer, or just advancing forward. It should always reach the
    // end of the slice by the time the recursion finishes. If it didn't hit the
    // end, then one of our assumptions must be wrong.
    DEReportMustFix(
        "The iterator isn't at the end of the list. Something went wrong rebuilding the IntermediateLayer hierarchy");
  }
#endif
}

#if DEBUG
void IntermediateLayerSlice::print(void) const {
  std::cout << "Slice has " << list.size() << " layers" << std::endl;
  for (auto it = list.begin(); it != list.end(); it++) {
    std::cout << "    IntermediateLayer with depth "
              << it->originalLayerPath().depth() << " last patch "
              << it->originalLayerPath().lastPatchID() << " loop "
              << it->originalLayerPath().lastLoopIndex();
    if (it == iterator) {
      std::cout << " * current iterator";
    }
    std::cout << std::endl;
  }
  if (iterator == list.end()) {
    std::cout << "    * iterator at end" << std::endl << std::endl;
  }
}

#endif
} // namespace diamond::engine::renderer
