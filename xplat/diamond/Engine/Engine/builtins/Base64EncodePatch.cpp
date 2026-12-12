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

#include "Base64EncodePatch.h"

#include <diamond/DEReport/DEReport.h>
#include <diamond/foundation/ImageResource.h>
#include <diamond/foundation/LoopUtils.h>
#include <diamond/foundation/SoundResource.h>
#include "../base64/Base64EncodeSharedAsyncPromise.h"
#include "../promise/PatchIndexPathSharedAsyncPromiseKey.h"
#include "PatchState.h"

namespace diamond::engine {
namespace {
struct Base64EncodePatchState final : public PatchState {
  /// The promises for encoding, if any.
  std::deque<std::shared_ptr<Base64EncodeSharedAsyncPromise>> promises;
};
} // namespace

std::unique_ptr<PatchState> Base64EncodePatch::initialState(void) const {
  return std::make_unique<Base64EncodePatchState>();
}

static std::shared_ptr<ResourceFile> _resourceFile(
    const IPatchEvaluationContext& ctx,
    const Value& resourceID) {
  const auto& resource = ctx.getResource(resourceID);
  if (resourceIsImage(resource) || resourceIsSound(resource)) {
    auto resourceFile = resource->file();
    if (ctx.ensureDataInMemoryForResourceFile(resourceFile)) {
      return resourceFile;
    }
  }
  return nullptr;
}

template <enum Type T, Subtype S>
void Base64EncodePatch::evaluateType(IPatchEvaluationContext& ctx) const {
  // Do not process on preview evaluators.
  if (ctx.isPreviewEvaluator()) {
    return;
  }

  const LoopCount inputLoopCount = ctx.loopCount();
  const Loop& inputLoopData = ctx.readLoop(Ports::Data);
  const Loop& inputLoopQueue = ctx.readLoop(Ports::Queue);

  Loop outputLoopLoading;
  outputLoopLoading.reserve(inputLoopCount);
  Loop outputLoopString =
      ctx.copyOutputLoop(Ports::Base64String, inputLoopCount);

  bool needsScheduleOnRunLoopNextFrame = false;
  for (LoopIndex loopIndex = 0; loopIndex < inputLoopCount; ++loopIndex) {
    auto* const state =
        static_cast<Base64EncodePatchState*>(ctx.stateAtLoopIndex(loopIndex));

    // Make sure to start a request when perform request is pulsed.
    if (ctx.isDirtyAtLoopIndex(Ports::Data, loopIndex)) {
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
      auto promise = std::dynamic_pointer_cast<Base64EncodeSharedAsyncPromise>(
          ctx.sharedAsyncPromiseForKey(
              promiseKey,
              [&ctx, &inputLoopData, loopIndex](
                  const std::shared_ptr<const SharedAsyncPromiseKey>& key) {
                const Value& data = valueAtLoopIndex(inputLoopData, loopIndex);
                std::shared_ptr<ResourceFile> resourceFile =
                    (T == Type::IMAGE || T == Type::SOUND)
                    ? _resourceFile(ctx, data)
                    : nullptr;
                return std::make_shared<Base64EncodeSharedAsyncPromise>(
                    key, T, data, resourceFile);
              }));
      state->promises.emplace_back(std::move(promise));
    }

    // If we have any promises, update state based on it.
    if (!state->promises.empty()) {
      // Always look at the first promise and will only process that this frame.
      const auto& promise = state->promises.front();
      switch (promise->state()) {
        case SharedAsyncPromiseState::COMPLETED: {
          outputLoopString[loopIndex] = promise->encodedValue();
          state->promises.pop_front();
          break;
        }

        case SharedAsyncPromiseState::ERROR: {
          DEReportMustFix(
              "SharedAsyncPromise should not return any error for base64 patches.");
          outputLoopString[loopIndex] = Value::defaultValue(T);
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
  ctx.writeLoop(Ports::Base64String, std::move(outputLoopString));

  if (needsScheduleOnRunLoopNextFrame) {
    ctx.scheduleOnRunLoopNextFrame();
  }
}
} // namespace diamond::engine
