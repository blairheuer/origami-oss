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

#include "SnapshotPatch.h"

#include <diamond/DEReport/DEReport.h>
#include <diamond/foundation/LoopUtils.h>
#include <diamond/foundation/editor_data.h>
#include <diamond/foundation/render_capture_generated.h>
#include "../promise/PatchIndexPathSharedAsyncPromiseKey.h"
#include "../promise/SnapshotSharedAsyncPromise.h"
#include "media_capture_state.h"

namespace diamond::engine {
std::unique_ptr<PatchState> SnapshotPatch::initialState() const {
  return std::make_unique<SnapshotPatchState>();
}

void SnapshotPatch::evaluate(IPatchEvaluationContext& ctx) const {
  // Do not process on preview evaluators.
  if (ctx.isPreviewEvaluator()) {
    return;
  }

  // NOTE: This patch is not looped by the layer port, but you could pass
  // in a loop of layers (e.g. using a Loop Builder) which then would take
  // the loop index here and apply it to each of those layers, possibly
  // getting screenshots of non-zero loop index layers. This is how this
  // has worked, so this behavior is just being persisted for now.

  const LoopCount inputLoopCount = ctx.loopCount();
  const Loop& inputLoopLayerID = ctx.readLoop(Ports::LayerID);
  const Loop& inputLoopSample = ctx.readLoop(Ports::Sample);

  Loop outputLoopImage = ctx.copyOutputLoop(Ports::Image, inputLoopCount);

  bool needsScheduleOnRunLoopNextFrame = false;
  for (LoopIndex loopIndex = 0; loopIndex < inputLoopCount; ++loopIndex) {
    auto* const state =
        static_cast<SnapshotPatchState*>(ctx.stateAtLoopIndex(loopIndex));
    auto promise = state->promise;

    PatchIndexPath patchIndexPath = ctx.patchIndexPathAtLoopIndex(loopIndex);

    // Request when sample is pulsed.
    if (valueAtLoopIndex(inputLoopSample, loopIndex) &&
        ctx.isDirtyAtLoopIndex(Ports::Sample, loopIndex)) {
      if (promise) {
        // Need to cancel existing promise before staring a new one.
        promise->cancel();
        promise = nullptr;
      }

      // Grab the existing promise for this request or create a new one.
      const auto promiseKey =
          std::make_shared<PatchIndexPathSharedAsyncPromiseKey>(patchIndexPath);
      const uint16_t captureRequestNum = state->nextRequestNum_++;
      promise = std::dynamic_pointer_cast<SnapshotSharedAsyncPromise>(
          ctx.sharedAsyncPromiseForKey(
              promiseKey,
              [&ctx,
               &inputLoopLayerID,
               &patchIndexPath,
               captureRequestNum,
               loopIndex](
                  const std::shared_ptr<const SharedAsyncPromiseKey>& key) {
                return std::make_shared<SnapshotSharedAsyncPromise>(
                    key,
                    patchIndexPath,
                    ctx.layerPatchIndexPathFromLoop(
                        inputLoopLayerID, loopIndex),
                    captureRequestNum);
              }));
      state->promise = promise;
    }

    // If we have a promise, update and check state.
    if (promise) {
      // First, let promise update with context.
      promise->updateWithContext(ctx);

      // Then, act base on the state.
      switch (promise->state()) {
        case SharedAsyncPromiseState::COMPLETED: {
          outputLoopImage[loopIndex] = Value::Image(promise->snapshotImageID());
          promise = nullptr; // Reset our promise
          break;
        }

        case SharedAsyncPromiseState::ERROR: {
          DEReportMustFix(
              "SharedAsyncPromise should not return any error for snapshot patch.");
          outputLoopImage[loopIndex] = Value::defaultValue(Type::IMAGE);
          promise = nullptr; // Reset our promise
          break;
        }

        case SharedAsyncPromiseState::PARTIAL_DATA: {
          DEReportMustFix("Partial data state is invalid in this context");
          break;
        }

        case SharedAsyncPromiseState::PENDING:
        case SharedAsyncPromiseState::CANCELLED: {
          // No-op
          break;
        }
      }

      // If we have an unresolved promise, schedule to keep checking for it to
      // resolve.
      if (promise && !promise->isResolved()) {
        needsScheduleOnRunLoopNextFrame = true;
      }
    }

    // Store the promise (or nullptr) for the next evaluation
    state->promise = promise;
  }

  ctx.writeLoop(Ports::Image, std::move(outputLoopImage));

  if (needsScheduleOnRunLoopNextFrame) {
    ctx.scheduleOnRunLoopNextFrame();
  }
}

Patch SnapshotPatch::prototypePatch() const {
  return Patch{
      .builtin = Builtin::SNAPSHOT,
      .name = "Snapshot",
      .prototype = "builtin.snapshot",
      .inputs =
          {
              Port{
                  .name = "Layer",
                  .tag = LayerID,
                  .typeInfo =
                      TypeInfo{
                          Type::UNSTRUCTURED, SubtypeUnstructured::LayerID},
                  .defaultValue = Unstructured(IDInvalid),
              },
              Port{
                  .name = "Sample",
                  .tag = Ports::Sample,
                  .typeInfo = TypeInfo{Type::BOOLEAN, SubtypeBool::Pulse},
                  .defaultValue = false,
              },
          },
      .outputs =
          {
              Port{
                  .name = "Image",
                  .tag = Ports::Image,
                  .typeInfo = {Type::IMAGE},
                  .defaultValue = Value::Image(IDInvalid),
              },
          },
      .editorData =
          PatchEditorData{
              .libraryInfo =
                  {
                      .category = kEditorDataLibraryInfoCategoryOther,
                  },
          },
  };
}
} // namespace diamond::engine
