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

#include "time_patch.h"

#include <chrono>

#include <diamond/foundation/LoopUtils.h>
#include <diamond/foundation/editor_data.h>

namespace diamond::engine {
void TimePatch::evaluate(IPatchEvaluationContext& ctx) const {
  const LoopCount inputLoopCount = ctx.loopCount();
  const Loop& inputLoopEnable = ctx.readLoop(Ports::ENABLE);

  bool enabled = false;
  if (ctx.inputCount() == 0) {
    // This patch has not been updated to include the enable port, so we have
    // to assume that it is enabled.
    enabled = true;
  } else {
    for (LoopIndex loopIndex = 0; loopIndex < inputLoopCount; ++loopIndex) {
      if (valueAtLoopIndex(inputLoopEnable, loopIndex)) {
        enabled = true;
        break;
      }
    }
  }

  Float frameTime = 0.;
  Integer frameNumber = 0;

  if (enabled) {
    frameTime = ctx.frameTime();
    frameNumber = ctx.frameNumber();
    ctx.scheduleOnRunLoopNextFrame();
  }

  ctx.writeLoop(Ports::TIME, Loop{frameTime});
  ctx.writeLoop(Ports::FRAME, Loop{frameNumber});
}

Patch TimePatch::prototypePatch() const {
  return Patch{
      .builtin = Builtin::TIME,
      .name = "Time",
      .prototype = "builtin.time",
      .inputs =
          {
              Port{
                  .name = "Enable",
                  .tag = Ports::ENABLE,
                  .typeInfo = {Type::BOOLEAN},
                  .defaultValue = true,
              },
          },
      .outputs =
          {
              Port{
                  .name = "Time",
                  .tag = Ports::TIME,
                  .typeInfo = {Type::FLOAT},
                  .defaultValue = 0.0,
              },
              Port{
                  .name = "Frame",
                  .tag = Ports::FRAME,
                  .typeInfo = {Type::INTEGER},
                  .defaultValue = 0.0,
              },
          },
      .editorData =
          PatchEditorData{
              .libraryInfo =
                  {
                      .category = kEditorDataLibraryInfoCategoryUtility,
                  },
          },
  };
};

void DeviceTimePatch::evaluate(IPatchEvaluationContext& ctx) const {
  const LoopCount inputLoopCount = ctx.loopCount();
  const Loop& inputLoopEnable = ctx.readLoop(Ports::ENABLE);

  bool enabled = false;
  if (ctx.inputCount() == 0) {
    // This patch has not been updated to include the enable port, so we have
    // to assume that it is enabled.
    enabled = true;
  } else {
    for (LoopIndex loopIndex = 0; loopIndex < inputLoopCount; ++loopIndex) {
      if (valueAtLoopIndex(inputLoopEnable, loopIndex)) {
        enabled = true;
        break;
      }
    }
  }

  Integer seconds = 0;
  Float milliseconds = 0.;

  if (enabled) {
    // Gather all the time info we will need.
    const auto now = std::chrono::system_clock::now();
    const auto nowTimeSinceEpoch = now.time_since_epoch();
    auto time = std::chrono::system_clock::to_time_t(now);
    struct tm* timeinfo = std::localtime(&time); // needed for gmtoffset

    // Compute seconds accounting for gmtoffset and and milliseconds remainder.
    seconds =
        std::chrono::duration_cast<std::chrono::seconds>(nowTimeSinceEpoch)
            .count() +
        timeinfo->tm_gmtoff;
    milliseconds = (std::chrono::duration_cast<std::chrono::milliseconds>(
                        nowTimeSinceEpoch)
                        .count() %
                    1000) /
        1000.;

    ctx.scheduleOnRunLoopNextFrame();
  }

  ctx.writeLoop(Ports::TIME, Loop{seconds});
  ctx.writeLoop(Ports::TIME_MS, Loop{milliseconds});
}

Patch DeviceTimePatch::prototypePatch() const {
  return Patch{
      .builtin = Builtin::DEVICE_TIME,
      .name = "Device Time",
      .prototype = "builtin.time.device",
      .inputs =
          {
              Port{
                  .name = "Enable",
                  .tag = Ports::ENABLE,
                  .typeInfo = {Type::BOOLEAN},
                  .defaultValue = true,
              },
          },
      .outputs =
          {
              Port{
                  .name = "Seconds",
                  .tag = Ports::TIME,
                  .typeInfo = {Type::INTEGER},
                  .defaultValue = 0,
              },
              Port{
                  .name = "Milliseconds",
                  .tag = Ports::TIME_MS,
                  .typeInfo = {Type::FLOAT},
                  .defaultValue = 0.0,
              },
          },
      .editorData =
          PatchEditorData{
              .libraryInfo =
                  {
                      .category = kEditorDataLibraryInfoCategoryDevice,
                  },
          },
  };
};
} // namespace diamond::engine
