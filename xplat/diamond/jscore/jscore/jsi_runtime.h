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

#include <memory>
#include <mutex>
#include <optional>
#include <set>
#include <string>
#include <unordered_map>
#include <utility>

#include <diamond/core/didentifier.h>
#include <diamond/foundation/IScriptingPatchEval.h>
#include <diamond/foundation/LoopDefs.h>
#include <diamond/foundation/types.h>
#include <folly/container/F14Map.h>
#include <hermes/hermes.h>

#include "jsi_base64.h"
#include "jsi_http.h"
#include "jsi_time_manager.h"

namespace diamond::network {
class INetworkRequestManager;
}

namespace diamond::engine {
class IBase64Provider;
class IPatchEvaluationContextResourceManager;
} // namespace diamond::engine

namespace diamond::js {
class JSIPatch;
class JSPatchContextLogger;
class JSTimeManager;
class JSHttpManager;
class JSBase64Manager;

/// This class is used to load and execute JS Patches
class JSIRuntime {
 public:
  /// Creates a JS Runtime with Hermes, a max time out can be passed as an
  /// argument. It also initializes everyting needed to run a JS Patch.
  JSIRuntime(uint32_t maxTimeOutInMs = 240);

  /// Loads a JS Patch from a script
  /// It returns a nullptr if the script is not a valid JS Patch and fills the
  /// error_out parameter Note: The script doesn't need to be wrapped in an
  /// IIFE, this mehod prepares, wraps, compiles and then validates the script.
  std::shared_ptr<JSIPatch> loadPatchFromScript(
      const std::string& string,
      std::string& error_out,
      const std::optional<engine::TypeInfo>& preferredVariant = std::nullopt);

  /// Evaluates the patch using the current
  /// ScriptingEvalContext and pulseEndTags. Does NOT tick timers.
  void evaluate(
      const std::shared_ptr<JSIPatch>& patch,
      engine::IScriptingPatchEval* const ctx,
      const engine::LoopCount loopCount,
      const engine::LoopCount previousLoopCount,
      std::set<std::pair<engine::PortTag, engine::LoopIndex>>* pulseEndTags)
      const;

  /// Tick pending timers only (does not run patch's evaluate function).
  /// Call this when timers are pending to advance them by frameDeltaTime.
  /// Timer callbacks can safely write to outputs via _objc_portCommand.
  void tickTimers(
      engine::IScriptingPatchEval* const ctx,
      std::set<std::pair<engine::PortTag, engine::LoopIndex>>* pulseEndTags,
      engine::LoopCount loopCount,
      double frameDeltaTime) const;

  /// Drain pending HTTP requests (does not run patch's evaluate function).
  /// Call this when HTTP requests are pending to resolve/reject JS Promises.
  void drainHttpRequests(
      const std::shared_ptr<JSIPatch>& patch,
      engine::IScriptingPatchEval* const ctx,
      std::set<std::pair<engine::PortTag, engine::LoopIndex>>* pulseEndTags,
      engine::LoopCount loopCount) const;

  /// Returns true if any timers (setTimeout/setInterval) are pending.
  bool hasPendingTimers() const;

  /// Returns true if any HTTP requests are pending resolution.
  bool hasPendingHttpRequests(const std::shared_ptr<JSIPatch>& patch) const;

  /// Returns true if any Base64 operations are pending resolution.
  bool hasPendingBase64Requests(const std::shared_ptr<JSIPatch>& patch) const;

  /// Drain pending Base64 operations (does not run patch's evaluate function).
  /// Call this when Base64 operations are pending to resolve/reject JS
  /// Promises.
  void drainBase64Requests(
      const std::shared_ptr<JSIPatch>& patch,
      engine::IScriptingPatchEval* const ctx,
      std::set<std::pair<engine::PortTag, engine::LoopIndex>>* pulseEndTags,
      engine::LoopCount loopCount) const;

  /// Sets the network request manager (called from JavascriptPatch before
  /// evaluate). Stored for use by JSHttpManager when creating requests.
  void setNetworkRequestManager(
      std::shared_ptr<diamond::network::INetworkRequestManager> manager);

  /// Sets the resource manager (called from JavascriptPatch before evaluate).
  /// Stored for use by JSHttpManager for resource creation.
  void setResourceManager(
      std::shared_ptr<diamond::engine::IPatchEvaluationContextResourceManager>
          manager);

  /// Sets the Base64 provider (called from JavascriptPatch before evaluate).
  void setBase64Provider(
      std::shared_ptr<diamond::engine::IBase64Provider> provider);

  /// Sets the URL cache directory for HTTP request caching.
  void setUrlCacheDirectory(const std::string& dir);

 private:
  // This method is the main hook that connects JS with Engine during
  // evaluation.
  facebook::jsi::Value portCommandCallback(
      facebook::jsi::Runtime& rt,
      const facebook::jsi::Value& /* val */,
      const facebook::jsi::Value* args,
      size_t count);

  /// We use this method to lazily initialize all the Hermes runtime.
  bool initialize();

  uint32_t maxTimeOutInMs_;

  /// The Hermes runtime.
  std::unique_ptr<facebook::hermes::HermesRuntime> runtime_;

  /// The reference to JS function to verify if a JS Patch is valid.
  std::unique_ptr<facebook::jsi::Function> veryfyFn_;

  /// The reference to JS function that evaluates a JS Patch.
  std::unique_ptr<facebook::jsi::Function> evaluateFn_;

  /// Logger that writes into the ScriptingEvalContext.
  std::shared_ptr<JSPatchContextLogger> logger_;

  /// The current ScriptingEvalContext to use for callbacks.
  mutable engine::IScriptingPatchEval* currentScriptingEvalContext_;

  /// The current array of pulse ports to use for callbacks.
  mutable std::set<std::pair<engine::PortTag, engine::LoopIndex>>*
      currentPulseEndTags_;

  /// The current loopIndex that is being evaluated.
  mutable engine::LoopIndex currentLoopIndex_;

  /// The current loopCount while evaluated.
  mutable engine::LoopCount currentLoopCount_;

  /// Stores pending output loops to be flushed at the end of running script.
  /// This is used to store writes that happen to individual loop indices.
  mutable folly::F14FastMap<engine::PortTag, engine::Loop> pendingOutputLoops_;

  /// Mutex to make sure that mutations are thread safe.
  mutable std::mutex mutex_;

  /// Frame-driven timer manager for setTimeout/setInterval.
  std::unique_ptr<JSTimeManager> timeManager_;

  /// Frame-driven HTTP manager for Http.request().
  std::unique_ptr<JSHttpManager> httpManager_;

  /// Frame-driven Base64 manager for Base64.encode()/decode().
  std::unique_ptr<JSBase64Manager> base64Manager_;

  /// Network request manager for HTTP requests (set from JavascriptPatch).
  std::shared_ptr<diamond::network::INetworkRequestManager>
      networkRequestManager_;

  /// Resource manager for resource creation (set from JavascriptPatch).
  std::shared_ptr<diamond::engine::IPatchEvaluationContextResourceManager>
      resourceManager_;

  /// Stores the loaded/initialized objects for the runtime to evaluate.
  std::unordered_map<DIdentifier, facebook::jsi::Object> objectMap_;
};
} // namespace diamond::js
