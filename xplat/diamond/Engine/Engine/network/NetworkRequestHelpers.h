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

#pragma once

#include <diamond/foundation/Resource.h>
#include <diamond/foundation/types.h>
#include <diamond/foundation/value.h>
#include "../evaluator/IPatchEvaluationContext.h"
#include "NetworkRequestSharedAsyncPromise.h"

namespace diamond::engine::network {
// Resolves the resource-based promise, returning value with the identifier. You
// can optionally specify the resource type and pass in a pointer to the
// shared_ptr to populate with it.
template <enum diamond::engine::Type T, class R = Resource>
Value resolveResourcePromise(
    const std::shared_ptr<NetworkRequestSharedAsyncPromise>& promise,
    IPatchEvaluationContext& ctx,
    std::shared_ptr<const R>* const resolvedResource = nullptr) {
  // Check if we have a resource ID returned from the promise.
  if (const auto& resultID = promise->result(); resultID.has_value()) {
    // We have a resource ID, so check if it is a cached resource.
    const auto& prospectiveResourceID = resultID.value();
    if (const auto& cachedResource = ctx.getResource(prospectiveResourceID);
        cachedResource != nullptr) {
      // Found a result in the cache, so use that.
      if (resolvedResource) {
        *resolvedResource = std::dynamic_pointer_cast<const R>(cachedResource);
      }
      return {prospectiveResourceID, T};
    } else if (const auto& promisedResource = promise->resource();
               promisedResource != nullptr) {
      // Found a result on the promise, so add that and return it.
      if (resolvedResource) {
        *resolvedResource =
            std::dynamic_pointer_cast<const R>(promisedResource);
      }
      return ctx.addResource(promisedResource, prospectiveResourceID);
    }
  }
  // If we got here, then we did not process a valid resource.
  return Value::defaultValue(T);
}
} // namespace diamond::engine::network
