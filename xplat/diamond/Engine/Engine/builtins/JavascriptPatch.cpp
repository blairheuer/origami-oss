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

#include "JavascriptPatch.h"

#include <set>
#include <utility>

#include <diamond/foundation/LoopUtils.h>
#include <diamond/foundation/ScriptResource.h>
#include <diamond/foundation/editor_data.h>
#include <diamond/foundation/log_generated.h>
#include <diamond/jscore/jsi_patch.h>
#include <diamond/jscore/jsi_runtime.h>
#include "../base64/Base64Provider.h"
#include "../core/IPatchEvaluationContextResourceManager.h"
#include "../util/layer_port_creation.h"
#include "../util/shortcutkey_utils.h"
#include "PatchState.h"

using namespace diamond::js;

namespace diamond::engine {
using namespace shortcut;

struct JavascriptPatchState : PatchState {
  std::shared_ptr<JSIPatch> patch = nullptr;
  ID initializedResource = IDInvalid;
  TypeInfo initializedTypeInfo = nullTypeInfo();
  bool error = false;
  /// Pairs of ports and which loop index to turn off for pulses.
  std::set<std::pair<PortTag, LoopIndex>> pulseEndTags;
  LoopCount previousLoopCount = 1;
  /// Shared Base64 provider instance, created lazily on first evaluate.
  std::shared_ptr<Base64Provider> base64Provider;
};

[[nodiscard]] static bool ensureInitializedContext(
    IPatchEvaluationContext& ctx,
    JSIRuntime* const jsRuntime,
    const ID scriptID) {
  // No script, so nothing to run.
  if (!scriptID) {
    return false;
  }

  // This handles loops, so just grab state from zeroth loop index.
  auto* const state =
      static_cast<JavascriptPatchState*>(ctx.stateAtLoopIndex(0));
  const TypeInfo currentTypeInfo = ctx.typeInfo();
  if (state->initializedResource == scriptID &&
      state->initializedTypeInfo == currentTypeInfo) {
    // Same shared state and same script, so can reuse, so just return.
    return true;
  }

  // Load or grab the script to run for this patch.
  std::string scriptError;
  const std::string& script = ctx.getJavascriptScript(scriptID, &scriptError);
  if (scriptError.length() || script.length() == 0) {
    if (scriptError.empty()) {
      scriptError = "Unknown error loading Javascript script.";
    }
    ctx.consoleLog(scriptError, diamond::engine::LogType::ERROR);
    state->error = true;
    return false;
  }

  state->patch =
      jsRuntime->loadPatchFromScript(script, scriptError, currentTypeInfo);

  if (!scriptError.empty()) {
    ctx.consoleLog(scriptError, diamond::engine::LogType::ERROR);
    return false;
  }

  if (state->patch == nullptr) {
    ctx.consoleLog(
        "Unknown error loading Javascript script.",
        diamond::engine::LogType::ERROR);
    return false;
  }

  for (const auto& warning : state->patch->warnings()) {
    ctx.consoleLog(warning, diamond::engine::LogType::WARNING);
  }

  // Mark initialized with resource, so we will know not to try reloading again.
  state->initializedResource = scriptID;
  state->initializedTypeInfo = currentTypeInfo;

  return true;
}

void JavascriptPatch::evaluate(IPatchEvaluationContext& ctx) const {
  // Do not process on preview evaluators.
  if (ctx.isPreviewEvaluator()) {
    return;
  }

  // This handles loops, so just grab state from zeroth loop index.
  auto* const state =
      static_cast<JavascriptPatchState*>(ctx.stateAtLoopIndex(0));
  if (state->error) {
    return;
  }

  // Script is hardcoded in the 0th loop of the 0th input.
  const Loop& inputLoopScript = ctx.readLoopInputAtIndex(0);
  const ID scriptID = valueAtLoopIndex(inputLoopScript, 0);

  auto* const javascriptRuntime = ctx.javascriptRuntime();
  if (!ensureInitializedContext(ctx, javascriptRuntime, scriptID)) {
    return;
  }

  // Pass network and resource managers so the JS runtime can make HTTP
  // requests via Http.request() in later diffs.
  javascriptRuntime->setNetworkRequestManager(ctx.networkRequestManager());
  javascriptRuntime->setResourceManager(ctx.resourceManager());
  javascriptRuntime->setUrlCacheDirectory(
      ctx.resourceManager()->urlCacheDirectory());

  // Lazily create and inject the Base64 provider.
  if (!state->base64Provider) {
    state->base64Provider = std::make_shared<Base64Provider>();
  }
  javascriptRuntime->setBase64Provider(state->base64Provider);

  const bool hasPendingTimers = javascriptRuntime->hasPendingTimers();
  const bool shouldEvaluate =
      ctx.anyInputDirty() || state->patch->alwaysNeedsToEvaluate();
  const bool shouldTurnOffPulsePorts = !state->pulseEndTags.empty();
  if (shouldEvaluate || shouldTurnOffPulsePorts) {
    const LoopCount loopCount = ctx.loopCount();

    if (shouldEvaluate) {
      javascriptRuntime->evaluate(
          state->patch,
          &ctx,
          loopCount,
          state->previousLoopCount,
          &(state->pulseEndTags));
    }

    if (!state->patch->loopAware()) {
      state->previousLoopCount = loopCount;
    }
  }

  // Tick timers separately from evaluate - this ensures timer callbacks fire
  // without re-running the patch's JS evaluate function every frame.
  if (hasPendingTimers || javascriptRuntime->hasPendingTimers()) {
    javascriptRuntime->tickTimers(
        &ctx, &(state->pulseEndTags), ctx.loopCount(), ctx.frameDeltaTime());
  }

  // Drain pending HTTP requests separately from evaluate - this ensures
  // Promises resolve without re-running the patch's JS evaluate function.
  if (javascriptRuntime->hasPendingHttpRequests(state->patch)) {
    javascriptRuntime->drainHttpRequests(
        state->patch, &ctx, &(state->pulseEndTags), ctx.loopCount());
  }

  // Drain pending Base64 operations separately from evaluate.
  if (javascriptRuntime->hasPendingBase64Requests(state->patch)) {
    javascriptRuntime->drainBase64Requests(
        state->patch, &ctx, &(state->pulseEndTags), ctx.loopCount());
  }

  // If the javascript has its own needsEvaluate or there are pulse ports to
  // turn off or timers are pending, then we must keep scheduled.
  // Otherwise, it will schedule when inputs change.
  if (state->patch->alwaysNeedsToEvaluate() || !state->pulseEndTags.empty() ||
      javascriptRuntime->hasPendingTimers() ||
      javascriptRuntime->hasPendingHttpRequests(state->patch) ||
      javascriptRuntime->hasPendingBase64Requests(state->patch)) {
    ctx.scheduleOnRunLoopNextFrame();
  }
}

std::unique_ptr<PatchState> JavascriptPatch::initialState() const {
  return std::make_unique<JavascriptPatchState>();
}

Patch JavascriptPatch::prototypePatch() const {
  std::vector<std::string> aliases;
  if (patchType_ == Expression) {
    aliases.emplace_back("JavaScript Expression");
  } else {
    aliases.emplace_back("js");
    aliases.emplace_back("script");
  }

  return Patch{
      .builtin = (patchType_ == Expression) ? Builtin::JAVASCRIPT_EXPRESSION
                                            : Builtin::JAVASCRIPT,
      .name = (patchType_ == Expression) ? "Math Expression" : "JavaScript",
      .prototype = (patchType_ == Expression) ? "builtin.javascript.expression"
                                              : "builtin.javascript",
      .inputs =
          {
              Port{
                  .typeInfo = {Type::SCRIPT},
                  .defaultValue = 0,
                  .editorData = PortEditorData{.hidden = true},
              },
          },
      .outputs = {},
      .editorData =
          PatchEditorData{
              .libraryInfo =
                  {
                      .aliases = aliases,
                      .hotkeys = (patchType_ == Expression)
                          ? std::vector<std::string>()
                          : std::vector<std::string>({JavascriptShortcut}),
                      .category = (patchType_ == Expression)
                          ? kEditorDataLibraryInfoCategoryMath
                          : kEditorDataLibraryInfoCategoryUtility,
                  },
              .javascriptAPIVersion = 1,
          },
  };
};
} // namespace diamond::engine
