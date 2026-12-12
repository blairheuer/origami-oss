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

#include "browser_chrome.h"

#include <diamond/foundation/LoopUtils.h>
#include <diamond/foundation/client_buttons.h>
#include <diamond/foundation/editor_data.h>
#include <diamond/foundation/renderer_browser.h>
#include <diamond/foundation/subtypes.h>

namespace diamond::engine {
void BrowserChromePatch::evaluate(IPatchEvaluationContext& ctx) const {
  const LoopCount inputLoopCount = ctx.loopCount();
  const auto& inputLoopEnable = ctx.readLoop(Ports::Enable);
  const auto& inputLoopEnableBack = ctx.readLoop(Ports::EnableBack);
  const auto& inputLoopEnableForward = ctx.readLoop(Ports::EnableForward);
  const auto& inputLoopURL = ctx.readLoop(Ports::URL);

  // The last instance of this to run takes precendence, so if this is looped,
  // we only care about the last loop index. So just always set with the last
  // loop index and ignore anything else.
  const LoopIndex loopIndex = inputLoopCount - 1;

  ctx.setRendererBrowserInfo((RendererBrowserInfo){
      .showBrowserChrome = valueAtLoopIndex(inputLoopEnable, loopIndex),
      .enableBackButton = valueAtLoopIndex(inputLoopEnableBack, loopIndex),
      .enableForwardButton =
          valueAtLoopIndex(inputLoopEnableForward, loopIndex),
      .addressBarText = valueAtLoopIndex(inputLoopURL, loopIndex),
  });
}

std::vector<Patch> BrowserChromePatch::prototypePatches() const {
  return {Patch{
      .builtin = Builtin::BROWSER_CHROME,
      .name = "Browser Chrome",
      .inputs =
          {
              Port{
                  .name = "Enable",
                  .tag = Ports::Enable,
                  .typeInfo = {Type::BOOLEAN},
                  .defaultValue = Value(true),
              },
              Port{
                  .name = "URL",
                  .tag = Ports::URL,
                  .typeInfo = {Type::STRING},
                  .defaultValue = "facebook.com",
              },
              Port{
                  .name = "Enable Back",
                  .tag = Ports::EnableBack,
                  .typeInfo = {Type::BOOLEAN},
                  .defaultValue = Value(false),
              },
              Port{
                  .name = "Enable Forward",
                  .tag = Ports::EnableForward,
                  .typeInfo = {Type::BOOLEAN},
                  .defaultValue = Value(false),
              },
          },
      .editorData =
          PatchEditorData{
              .libraryInfo =
                  {
                      .category = kEditorDataLibraryInfoCategoryDevice,
                  },
          },
  }};
};

const folly::F14FastSet<PatchObservedEvent>&
BrowserButtonsPatch::observedEvents(void) const {
  static folly::F14FastSet<PatchObservedEvent> observedEvents = {
      PatchObservedEvent::ClientBrowserButtons,
  };
  return observedEvents;
}

void BrowserButtonsPatch::evaluate(IPatchEvaluationContext& ctx) const {
  const ClientButtons& buttons = ctx.clientButtons();

  ctx.writeLoop(Ports::Back, Loop{buttons.browserBackButton});
  ctx.writeLoop(Ports::Forward, Loop{buttons.browserForwardButton});
}

std::vector<Patch> BrowserButtonsPatch::prototypePatches() const {
  return {Patch{
      .builtin = Builtin::BROWSER_BUTTONS,
      .name = "Browser Buttons",
      .outputs =
          {
              Port{
                  .name = "Back",
                  .tag = Ports::Back,
                  .typeInfo = {Type::BOOLEAN, SubtypeBool::Pulse},
              },
              Port{
                  .name = "Forward",
                  .tag = Ports::Forward,
                  .typeInfo = {Type::BOOLEAN, SubtypeBool::Pulse},
              },
          },
      .editorData =
          PatchEditorData{
              .libraryInfo =
                  {
                      .category = kEditorDataLibraryInfoCategoryDevice,
                  },
          },
  }};
}
} // namespace diamond::engine
