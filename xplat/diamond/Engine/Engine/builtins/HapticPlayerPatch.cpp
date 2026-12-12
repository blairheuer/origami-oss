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

#include "HapticPlayerPatch.h"

#include <diamond/foundation/LoopUtils.h>
#include <diamond/foundation/editor_data.h>
#include <diamond/foundation/render_haptic_generated.h>
#include <diamond/foundation/subtypes.h>

namespace diamond::engine {
void HapticPlayerPatch::evaluate(IPatchEvaluationContext& ctx) const {
  const FrameNumber frameNumber = ctx.frameNumber();

  const LoopCount inputLoopCount = ctx.loopCount();
  const Loop& inputLoopType = ctx.readLoop(Ports::Type);
  const Loop& inputLoopPlay = ctx.readLoop(Ports::Play);
  const Loop& inputLoopVectorData = ctx.readLoop(Ports::VectorData);

  Loop outputLoopPlayedFrame;
  outputLoopPlayedFrame.reserve(inputLoopCount);

  for (LoopIndex loopIndex = 0; loopIndex < inputLoopCount; ++loopIndex) {
    const bool play = valueAtLoopIndex(inputLoopPlay, loopIndex) &&
        ctx.isDirtyAtLoopIndex(Ports::Play, loopIndex);

    Integer playedFrame = 0;
    if (play) {
      // If play is pulsed, update the played frame to the current frame.
      playedFrame = frameNumber;
    } else if (ctx.isFirstFrame()) {
      // If resetting , then set the played frame to zero, which indicates not
      // fired, as execution starts at frame 1.
      playedFrame = 0;
    }
    outputLoopPlayedFrame.emplace_back(playedFrame);

    const Value& vectorDataValue =
        valueAtLoopIndex(inputLoopVectorData, loopIndex);
    const auto uu = vectorDataValue.asUnstructuredRefOrCopy();
    ctx.addHapticFeedbackSettings((HapticSettings){
        .playerPath = ctx.patchIndexPathAtLoopIndex(loopIndex),
        .lastPlayFrameNumber = playedFrame,
        .type = static_cast<HapticType>(
            static_cast<Integer>(valueAtLoopIndex(inputLoopType, loopIndex))),
        .customPattern = uu.unstructured,
    });
  }

  ctx.writeLoop(Ports::_PlayedFrame, std::move(outputLoopPlayedFrame));
}

Patch HapticPlayerPatch::prototypePatch() const {
  return Patch{
      .builtin = Builtin::HAPTIC_PLAYER,
      .name = "Haptic Player",
      .prototype = "builtin.hapticPlayer",
      .inputs =
          {
              Port{
                  .name = "Type",
                  .tag = Ports::Type,
                  .typeInfo = {Type::INTEGER, SubtypeInteger::Enum},
                  .defaultValue = Integer(0),
                  .editorData =
                      PortEditorData{
                          .enumOptions =
                              {"Vibrate",
                               "Selection (iOS)",
                               "Impact Light (iOS)",
                               "Impact Medium (iOS)",
                               "Impact Heavy (iOS)",
                               "Notification Success (iOS)",
                               "Notification Warning (iOS)",
                               "Notification Error (iOS)",
                               "Alignment (macOS)",
                               "Level Change (macOS)",
                               "Custom Pattern (iOS)"}}},
              Port{
                  .name = "Play",
                  .tag = Ports::Play,
                  .typeInfo = {Type::BOOLEAN, SubtypeBool::Pulse},
                  .defaultValue = false,
              },
              Port{
                  .name = "AHAP",
                  .tag = Ports::VectorData,
                  .typeInfo = {Type::UNSTRUCTURED},
                  .defaultValue = Unstructured::empty(),
              },
          },
      .outputs =
          {
              Port{
                  .name = "",
                  .tag = Ports::_PlayedFrame,
                  .typeInfo = {Type::INTEGER},
                  .defaultValue = -1,
                  .editorData =
                      PortEditorData{
                          .hidden = true,
                      },
              },
          },
      .editorData = PatchEditorData{
          .libraryInfo =
              PatchEditorDataLibraryInfo{
                  .tags = {kEditorDataLibraryInfoTagHidden},
                  .category = kEditorDataLibraryInfoCategoryDevice,
              },
      }};
};
} // namespace diamond::engine
