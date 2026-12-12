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

#include "OpenURLPatch.h"

#include <diamond/foundation/LoopUtils.h>
#include <diamond/foundation/editor_data.h>
#include <diamond/foundation/open_url_response.h>
#include "PatchState.h"

namespace diamond::engine {

namespace {

struct OpenURLState : PatchState {
  bool opening_ = false;
  std::string url_;
  bool success_ = false;
};

} // anonymous namespace

std::unique_ptr<PatchState> OpenURLPatch::initialState() const {
  return std::make_unique<OpenURLState>();
};

void OpenURLPatch::evaluate(IPatchEvaluationContext& ctx) const {
  const LoopCount inputLoopCount = ctx.loopCount();
  const Loop& inputLoopOpen = ctx.readLoop(Ports::OPEN);
  const Loop& inputLoopURL = ctx.readLoop(Ports::URL);

  Loop outputLoopResult = ctx.copyOutputLoop(Ports::RESULT, inputLoopCount);

  bool needsScheduleOnRunLoopNextFrame = false;
  for (LoopIndex loopIndex = 0; loopIndex < inputLoopCount; ++loopIndex) {
    auto* const state =
        static_cast<OpenURLState*>(ctx.stateAtLoopIndex(loopIndex));

    // Pull out the previous state to work from.
    const bool opening = state->opening_;

    if (opening) {
      // Opening should take 2 frames, one for opening,
      // and one for reading the result of the attempt to open.
      // If opening, we can just flip this flag as this should
      // be the second frame.
      state->opening_ = false;
    } else {
      // When not opening, we ignore any other attempt to open.
      const bool open = valueAtLoopIndex(inputLoopOpen, loopIndex) &&
          ctx.isDirtyAtLoopIndex(Ports::OPEN, loopIndex);
      if (open) {
        const String url = valueAtLoopIndex(inputLoopURL, loopIndex);
        if (url.empty()) {
          // Is attempting to open an invalid URL.
          state->opening_ = false;
          state->url_ = "";
          state->success_ = false;
          outputLoopResult[loopIndex] = state->success_;
          continue;
        }

        // Update opening state so we can read the resul on the next frame.
        state->opening_ = true;
        state->url_ = url;

        // Set the URL on the context to be opened by the renderer.
        ctx.setOpenURL(url);
      }
    }

    // Output the request result. Result will pulse successfully if
    // openURLResponse URL property is equal to the current patch state url.
    // This is to handle the scenario where multiple Open URL patches are
    // triggered at the same time, only one URL will be opened,
    // ctx.openURLResponse() value will hold that URL and inform if the URL
    // could be opened or not in its success property.
    const auto& openURLResponse = ctx.openURLResponse();
    state->success_ =
        (!state->success_ && !state->url_.empty() && openURLResponse.success &&
         (openURLResponse.url == state->url_));
    outputLoopResult[loopIndex] = state->success_;

    // Schedule on next frame if opening or pulse is on
    if (state->opening_ || state->success_) {
      needsScheduleOnRunLoopNextFrame = true;
    }
  }

  ctx.writeLoop(Ports::RESULT, std::move(outputLoopResult));

  if (needsScheduleOnRunLoopNextFrame) {
    ctx.scheduleOnRunLoopNextFrame();
  }
}

Patch OpenURLPatch::prototypePatch() const {
  return Patch{
      .builtin = Builtin::OPEN_URL,
      .name = "Open URL",
      .prototype = "builtin.open.url",
      .inputs =
          {
              Port{
                  .name = "Open",
                  .tag = Ports::OPEN,
                  .typeInfo = TypeInfo{Type::BOOLEAN, SubtypeBool::Pulse},
                  .defaultValue = false,
              },
              Port{
                  .name = "URL",
                  .tag = Ports::URL,
                  .typeInfo = {Type::STRING},
                  .defaultValue = "",
              },
          },
      .outputs =
          {
              Port{
                  .name = "Result",
                  .tag = Ports::RESULT,
                  .typeInfo = {Type::BOOLEAN, SubtypeBool::Pulse},
                  .defaultValue = false,
              },
          },
      .editorData =
          PatchEditorData{
              .libraryInfo =
                  {
                      .tags =
                          {
                              kEditorDataLibraryInfoTagHidden,
                          },
                      .category = kEditorDataLibraryInfoCategoryDevice,
                  },
          },
  };
}
} // namespace diamond::engine
