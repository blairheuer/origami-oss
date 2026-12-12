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

#include "Base64DecodePatch.h"

#include <diamond/DEReport/DEReport.h>
#include <diamond/foundation/ImageResource.h>
#include <diamond/foundation/LoopUtils.h>
#include <diamond/foundation/SoundResource.h>
#include "../base64/Base64DecodeSharedAsyncPromise.h"
#include "../promise/PatchIndexPathSharedAsyncPromiseKey.h"
#include "PatchState.h"

namespace diamond::engine {
struct Base64DecodePatchState final : public PatchState {
  /// The promises for decoding, if any.
  std::deque<std::shared_ptr<Base64DecodeSharedAsyncPromise>> promises;
};

std::unique_ptr<PatchState> Base64DecodePatch::initialState(void) const {
  return std::make_unique<Base64DecodePatchState>();
}

template <enum Type T, Subtype S>
void Base64DecodePatch::evaluateType(IPatchEvaluationContext& ctx) const {
  // Do not process on preview evaluators.
  if (ctx.isPreviewEvaluator()) {
    return;
  }

  const LoopCount inputLoopCount = ctx.loopCount();
  const Loop& inputLoopString = ctx.readLoop(Ports::Base64String);
  const Loop& inputLoopQueue = ctx.readLoop(Ports::Queue);

  Loop outputLoopLoading;
  outputLoopLoading.reserve(inputLoopCount);
  Loop outputLoopOutput = ctx.copyOutputLoop(Ports::Output, inputLoopCount);

  bool needsScheduleOnRunLoopNextFrame = false;
  for (LoopIndex loopIndex = 0; loopIndex < inputLoopCount; ++loopIndex) {
    auto* const state =
        static_cast<Base64DecodePatchState*>(ctx.stateAtLoopIndex(loopIndex));

    // Make sure to create a new promise when our base64 string changes.
    if (ctx.isDirtyAtLoopIndex(Ports::Base64String, loopIndex)) {
      // Need to cancel existing promises before staring a new one, if not
      // queueing.
      const bool queue = valueAtLoopIndex(inputLoopQueue, loopIndex);
      if (!queue && !state->promises.empty()) {
        for (const auto& promise : state->promises) {
          promise->cancel();
        }
        state->promises.clear();
      }

      // Grab the existing promise for this request or create a new one.
      const auto promiseKey =
          std::make_shared<PatchIndexPathSharedAsyncPromiseKey>(
              ctx.patchIndexPathAtLoopIndex(loopIndex),
              queue ? ctx.frameNumber() : 0);
      auto promise = std::dynamic_pointer_cast<Base64DecodeSharedAsyncPromise>(
          ctx.sharedAsyncPromiseForKey(
              promiseKey,
              [&inputLoopString, loopIndex](
                  const std::shared_ptr<const SharedAsyncPromiseKey>& key) {
                return std::make_shared<Base64DecodeSharedAsyncPromise>(
                    key, T, valueAtLoopIndex(inputLoopString, loopIndex));
              }));
      state->promises.emplace_back(std::move(promise));
    }

    // If we have any promises, update state based on it.
    if (!state->promises.empty()) {
      // Always look at the first promise and will only process that this frame.
      const auto& promise = state->promises.front();
      switch (promise->state()) {
        case SharedAsyncPromiseState::COMPLETED: {
          if (Type::IMAGE == T || Type::SOUND == T || Type::VIDEO == T) {
            const Value result = ctx.addResource(promise->decodedResource());
            outputLoopOutput[loopIndex] = result;
          } else {
            outputLoopOutput[loopIndex] = promise->decodedValue();
          }
          state->promises.pop_front();
          break;
        }

        case SharedAsyncPromiseState::ERROR: {
          outputLoopOutput[loopIndex] = Value::defaultValue(T);
          state->promises.pop_front();
          break;
        }

        case SharedAsyncPromiseState::CANCELLED: {
          // Leave whatever is in the output unchanged.
          state->promises.pop_front();
          break;
        }

        case SharedAsyncPromiseState::PARTIAL_DATA: {
          DEReportMustFix("Partial data state is invalid in this context");
          break;
        }

        case SharedAsyncPromiseState::PENDING: {
          // No-op
          break;
        }
      }
    }

    const bool hasMorePromises = !state->promises.empty();
    outputLoopLoading.emplace_back(hasMorePromises);

    // If we have more promises, schedule to keep checking for them to resolve.
    if (hasMorePromises) {
      needsScheduleOnRunLoopNextFrame = true;
    }
  }

  ctx.writeLoop(Ports::Loading, std::move(outputLoopLoading));
  ctx.writeLoop(Ports::Output, std::move(outputLoopOutput));

  if (needsScheduleOnRunLoopNextFrame) {
    ctx.scheduleOnRunLoopNextFrame();
  }
}
} // namespace diamond::engine
