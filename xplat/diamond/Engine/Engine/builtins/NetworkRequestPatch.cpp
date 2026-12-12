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

#include "NetworkRequestPatch.h"

#include <EngineConfig/IPatchEvaluationContextEngineConfig.h>
#include <PreferencesEngine/Preferences.h>
#include <diamond/foundation/LoopUtils.h>
#include "../network/NetworkRequestHelpers.h"
#include "../network/NetworkRequestPatchState.h"
#include "../network/NetworkRequestSharedAsyncPromise.h"
#include "../promise/PatchIndexPathSharedAsyncPromiseKey.h"

namespace diamond::engine {
std::unique_ptr<PatchState> NetworkRequestPatch::initialState() const {
  return std::make_unique<NetworkRequestPatchState>();
}

static diamond::network::NetworkRequestFiles _extractResourcesFromBody(
    Unstructured* const body,
    IPatchEvaluationContext& ctx,
    const std::string& keyPrefix = "") {
  // Go through all the key/values in the body and pull out any that are
  // referring to resources and move them into a separate files map that has the
  // resource.
  diamond::network::NetworkRequestFiles files;
  const auto& resourceManager = ctx.resourceManager();
  if (auto bodyAsMap = body->asMap(); !bodyAsMap.empty()) {
    bool mapModified = false;
    auto it = bodyAsMap.begin();
    while (it != bodyAsMap.end()) {
      if (it->second.type() == Unstructured::Type::RESOURCE_REFERENCE) {
        const ID resourceID = it->second.asResource().identifier;
        if (resourceManager->resourceExistsForID(resourceID)) {
          // Store it with the full key path, remove it from the body, and
          // continue to next.
          const std::string fullKey =
              keyPrefix.empty() ? it->first : keyPrefix + "." + it->first;
          files[fullKey] = resourceID;
          it = bodyAsMap.erase(it);
          mapModified = true;
          continue;
        }
      } else if (it->second.type() == Unstructured::Type::MAP) {
        // Recursively extract resources from nested maps
        auto nestedUnstructured = it->second;
        const std::string nestedKeyPrefix =
            keyPrefix.empty() ? it->first : keyPrefix + "." + it->first;
        auto nestedFiles = _extractResourcesFromBody(
            &nestedUnstructured, ctx, nestedKeyPrefix);

        // Merge nested files into our files map
        for (const auto& nestedFile : nestedFiles) {
          files[nestedFile.first] = nestedFile.second;
        }

        // Update the nested map in the parent if it was modified
        if (!nestedFiles.empty()) {
          it->second = nestedUnstructured;
          mapModified = true;
        }
      } else if (it->second.type() == Unstructured::Type::ARRAY) {
        // Recursively extract resources from arrays
        auto arrayUnstructured = it->second;
        auto array = arrayUnstructured.asArray();
        bool arrayModified = false;

        for (size_t i = 0; i < array.size(); ++i) {
          auto elementUnstructured = array[i];
          const std::string elementKeyPrefix = keyPrefix.empty()
              ? it->first + "[" + std::to_string(i) + "]"
              : keyPrefix + "." + it->first + "[" + std::to_string(i) + "]";

          auto elementFiles = _extractResourcesFromBody(
              &elementUnstructured, ctx, elementKeyPrefix);

          // Merge element files into our files map
          for (const auto& elementFile : elementFiles) {
            files[elementFile.first] = elementFile.second;
          }

          // Update the array element if it was modified
          if (!elementFiles.empty()) {
            array[i] = elementUnstructured;
            arrayModified = true;
          }
        }

        // Update the array in the parent if it was modified
        if (arrayModified) {
          it->second = array;
          mapModified = true;
        }
      }
      // Not a resource or nested map, so just keep/skip it.
      ++it;
    }
    if (mapModified) {
      *body = bodyAsMap;
    }
  }
  return files;
}

template <enum Type T, Subtype S>
static Value _resultForPromise(
    const std::shared_ptr<NetworkRequestSharedAsyncPromise>& promise,
    IPatchEvaluationContext& ctx) {
  switch (T) {
    case Type::UNSTRUCTURED:
    case Type::STRING:
    case Type::RAW_DATA:
      if (promise->result().has_value()) {
        return promise->result().value();
      }
      break;

    case Type::IMAGE:
    case Type::SOUND:
    case Type::VIDEO:
    case Type::MODEL_3D:
      return network::resolveResourcePromise<T>(promise, ctx);

    default:
      // Not handled; will return default from type already.
      break;
  }
  return Value::defaultValue(T);
}

template <enum Type T, Subtype S>
void NetworkRequestPatch::evaluateType(IPatchEvaluationContext& ctx) const {
  // Do not process on preview evaluators.
  if (ctx.isPreviewEvaluator()) {
    return;
  }

  const LoopCount inputLoopCount = ctx.loopCount();
  const Loop& inputLoopURL = ctx.readLoop(Ports::URL);
  const Loop& inputLoopPerformRequest = ctx.readLoop(Ports::PerformRequest);
  const Loop& inputLoopURLParameters = ctx.readLoop(Ports::URLParameters);
  const Loop& inputLoopBody = ctx.readLoop(Ports::Body);
  const Loop& inputLoopMethod = ctx.readLoop(Ports::Method);
  const Loop& inputLoopContentType = ctx.readLoop(Ports::ContentType);
  const Loop& inputLoopRequestHeaders = ctx.readLoop(Ports::RequestHeaders);
  const Loop& inputLoopDisableTimeout = ctx.readLoop(Ports::DisableTimeout);
  const Loop& inputLoopExpectGraphQLStreamResponse =
      ctx.readLoop(Ports::ExpectGraphQLStreamResponse);

  Loop outputLoopLoading = ctx.copyOutputLoop(Ports::Loading, inputLoopCount);
  Loop outputLoopResult = ctx.copyOutputLoop(Ports::Result, inputLoopCount);
  Loop outputLoopHasError = ctx.copyOutputLoop(Ports::HasError, inputLoopCount);
  Loop outputLoopError = ctx.copyOutputLoop(Ports::Error, inputLoopCount);
  Loop outputLoopResponseHeaders =
      ctx.copyOutputLoop(Ports::ResponseHeaders, inputLoopCount);

  bool needsScheduleOnRunLoopNextFrame = false;
  for (LoopIndex loopIndex = 0; loopIndex < inputLoopCount; ++loopIndex) {
    // Grab the current promise off of the state.
    auto* const state =
        static_cast<NetworkRequestPatchState*>(ctx.stateAtLoopIndex(loopIndex));
    std::shared_ptr<NetworkRequestSharedAsyncPromise> promise = state->promise;

    // Make sure to start a request when perform request is pulsed.
    if (valueAtLoopIndex(inputLoopPerformRequest, loopIndex) &&
        ctx.isDirtyAtLoopIndex(Ports::PerformRequest, loopIndex)) {
      if (promise) {
        // Need to cancel existing promise before staring a new one.
        promise->cancel();
        promise = nullptr;
      }

      // Grab the existing promise for this request or create a new one.
      const auto promiseKey =
          std::make_shared<PatchIndexPathSharedAsyncPromiseKey>(
              ctx.patchIndexPathAtLoopIndex(loopIndex));
      promise = std::dynamic_pointer_cast<NetworkRequestSharedAsyncPromise>(
          ctx.sharedAsyncPromiseForKey(
              promiseKey,
              [&ctx,
               &inputLoopURL,
               &inputLoopURLParameters,
               &inputLoopBody,
               &inputLoopMethod,
               &inputLoopContentType,
               &inputLoopRequestHeaders,
               &inputLoopDisableTimeout,
               &inputLoopExpectGraphQLStreamResponse,
               loopIndex](
                  const std::shared_ptr<const SharedAsyncPromiseKey>& key) {
                const auto uuURLParameters =
                    valueAtLoopIndex(inputLoopURLParameters, loopIndex)
                        .asUnstructuredRefOrCopy();
                auto uuBody = valueAtLoopIndex(inputLoopBody, loopIndex)
                                  .asUnstructuredRefOrCopy()
                                  .unstructured;
                const auto uuRequestHeaders =
                    valueAtLoopIndex(inputLoopRequestHeaders, loopIndex)
                        .asUnstructuredRefOrCopy();
                const bool disableTimeout =
                    valueAtLoopIndex(inputLoopDisableTimeout, loopIndex);
                const bool ExpectGraphQLStreamResponse = valueAtLoopIndex(
                    inputLoopExpectGraphQLStreamResponse, loopIndex);

                // Check the body for any resources and pull them out.
                auto files = _extractResourcesFromBody(&uuBody, ctx);

                return std::make_shared<NetworkRequestSharedAsyncPromise>(
                    key,
                    T,
                    static_cast<diamond::network::HTTPRequestMethod>(
                        static_cast<Integer>(
                            valueAtLoopIndex(inputLoopMethod, loopIndex))),
                    static_cast<diamond::network::HTTPRequestContentType>(
                        static_cast<Integer>(
                            valueAtLoopIndex(inputLoopContentType, loopIndex))),
                    valueAtLoopIndex(inputLoopURL, loopIndex),
                    uuURLParameters.unstructured,
                    std::move(uuBody),
                    std::move(files),
                    ctx.networkRequestManager(),
                    ctx.resourceManager(),
                    uuRequestHeaders.unstructured,
                    disableTimeout,
                    ExpectGraphQLStreamResponse);
              }));
      state->promise = promise;

      outputLoopResult[loopIndex] = Value::defaultValue(T);
      outputLoopLoading[loopIndex] = true;
      outputLoopError[loopIndex] = Unstructured::empty();
      outputLoopHasError[loopIndex] = false;
      outputLoopResponseHeaders[loopIndex] = Unstructured::empty();
    }

    // If we have a promise, update state based on it
    if (promise) {
      switch (promise->state()) {
        case SharedAsyncPromiseState::COMPLETED: {
          outputLoopResult[loopIndex] = _resultForPromise<T, S>(promise, ctx);
          outputLoopLoading[loopIndex] = false;
          outputLoopError[loopIndex] = Unstructured::empty();
          outputLoopHasError[loopIndex] = false;
          outputLoopResponseHeaders[loopIndex] =
              promise->responseHeaders().value_or(Unstructured::empty());

          promise = nullptr; // Clear our promise
          break;
        }

        case SharedAsyncPromiseState::ERROR: {
          outputLoopResult[loopIndex] = _resultForPromise<T, S>(promise, ctx);
          outputLoopLoading[loopIndex] = false;
          outputLoopError[loopIndex] =
              promise->error().value_or(Unstructured::empty());
          outputLoopHasError[loopIndex] = true;
          outputLoopResponseHeaders[loopIndex] =
              promise->responseHeaders().value_or(Unstructured::empty());

          promise = nullptr; // Clear our promise
          break;
        }

        case SharedAsyncPromiseState::CANCELLED: {
          outputLoopHasError[loopIndex] = false;
          outputLoopError[loopIndex] = Unstructured::empty();
          outputLoopResponseHeaders[loopIndex] = Unstructured::empty();
          break;
        }

        case SharedAsyncPromiseState::PARTIAL_DATA: {
          auto val = promise->partialResult();

          if (val.has_value()) {
            outputLoopResult[loopIndex] = *val;
          }

          // Only the primary evaluator can consume the partial data.
          if (ctx.isPrimaryEvaluator()) {
            promise->markPartialResultAsConsumed();
          }

          outputLoopLoading[loopIndex] = true;
          outputLoopError[loopIndex] = Unstructured::empty();
          outputLoopHasError[loopIndex] = false;
          outputLoopResponseHeaders[loopIndex] =
              promise->responseHeaders().value_or(Unstructured::empty());

          // when getting a partial data, always schedule for a next run
          needsScheduleOnRunLoopNextFrame = true;
          break;
        }

        case SharedAsyncPromiseState::PENDING: {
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

  ctx.writeLoop(Ports::Loading, std::move(outputLoopLoading));
  ctx.writeLoop(Ports::Result, std::move(outputLoopResult));
  ctx.writeLoop(Ports::HasError, std::move(outputLoopHasError));
  ctx.writeLoop(Ports::Error, std::move(outputLoopError));
  ctx.writeLoop(Ports::ResponseHeaders, std::move(outputLoopResponseHeaders));

  if (needsScheduleOnRunLoopNextFrame) {
    ctx.scheduleOnRunLoopNextFrame();
  }
}
} // namespace diamond::engine
