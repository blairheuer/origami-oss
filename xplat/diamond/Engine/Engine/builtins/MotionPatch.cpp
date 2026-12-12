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

#include "MotionPatch.h"

#include <diamond/foundation/LoopUtils.h>
#include <diamond/foundation/editor_data.h>
#include <diamond/foundation/renderer_motion.h>
#include <diamond/foundation/touch.h>
#include <folly/container/F14Set.h>

namespace diamond::engine {
enum class MotionHardware : Integer {
  MotionHardwareDevice,
  MotionHardwareAirpods,
};

static std::vector<std::string> MotionHardwareStrings() {
  return {"Device", "Airpods"};
}

const folly::F14FastSet<PatchObservedEvent>& MotionPatch::observedEvents(
    void) const {
  static folly::F14FastSet<PatchObservedEvent> observedEvents = {
      PatchObservedEvent::ClientMotionData,
  };
  return observedEvents;
}

void MotionPatch::evaluate(IPatchEvaluationContext& ctx) const {
  const LoopCount inputLoopCount = ctx.loopCount();
  const Loop& inputLoopHardware = ctx.readLoop(Ports::Hardware);
  const Loop& inputLoopEnable = ctx.readLoop(Ports::Enable);

  Loop outputLoopHasAcceleration;
  outputLoopHasAcceleration.reserve(inputLoopCount);
  Loop outputLoopAcceleration;
  outputLoopAcceleration.reserve(inputLoopCount);
  Loop outputLoopHasRotationRate;
  outputLoopHasRotationRate.reserve(inputLoopCount);
  Loop outputLoopRotationRate;
  outputLoopRotationRate.reserve(inputLoopCount);

  // If this patch has not been updated to include the enable port, assume that
  // it is enabled.
  const bool forceEnabled = ctx.inputCount() == 1;
  bool needsMotionDataAndScheduleOnRunLoopNextFrame = false;

  for (LoopIndex loopIndex = 0; loopIndex < inputLoopCount; ++loopIndex) {
    const bool enabled =
        forceEnabled || valueAtLoopIndex(inputLoopEnable, loopIndex);
    const auto hardware = static_cast<MotionHardware>(
        static_cast<Integer>(valueAtLoopIndex(inputLoopHardware, loopIndex)));

    if (enabled) {
      needsMotionDataAndScheduleOnRunLoopNextFrame = true;
      if (hardware == MotionHardware::MotionHardwareDevice) {
        ctx.setNeedsDeviceMotionData();
      } else {
        ctx.setNeedsHeadphoneMotionData();
      }
    }

    const auto& motion = (hardware == MotionHardware::MotionHardwareDevice)
        ? ctx.motion()
        : ctx.headphoneMotion();
    const bool hasMotionData = motion.has_value();

    bool hasAcceleration = false;
    FloatVec3 acceleration = FloatVec3Zero;
    bool hasRotation = false;
    FloatVec3 rotation = FloatVec3Zero;

    if (enabled && hasMotionData) {
      hasAcceleration = motion->hasAccelerationData;
      acceleration = motion->acceleration;
      hasRotation = motion->hasRotationData;
      rotation = motion->rotationRate;
    }

    outputLoopHasAcceleration.emplace_back(hasAcceleration);
    outputLoopAcceleration.emplace_back(acceleration);
    outputLoopHasRotationRate.emplace_back(hasRotation);
    outputLoopRotationRate.emplace_back(rotation);
  }

  ctx.writeLoop(Ports::HasAcceleration, std::move(outputLoopHasAcceleration));
  ctx.writeLoop(Ports::Acceleration, std::move(outputLoopAcceleration));
  ctx.writeLoop(Ports::HasRotationRate, std::move(outputLoopHasRotationRate));
  ctx.writeLoop(Ports::RotationRate, std::move(outputLoopRotationRate));

  if (needsMotionDataAndScheduleOnRunLoopNextFrame) {
    ctx.scheduleOnRunLoopNextFrame();
  }
}

Patch MotionPatch::prototypePatch() const {
  return Patch{
      .builtin = Builtin::MOTION,
      .name = "Device Motion",
      .prototype = "builtin.motion",
      .inputs =
          {
              Port{
                  .name = "Enable",
                  .tag = Ports::Enable,
                  .typeInfo = {Type::BOOLEAN},
                  .defaultValue = true,
              },
              Port{
                  .name = "Hardware",
                  .tag = Ports::Hardware,
                  .typeInfo = TypeInfo{Type::INTEGER, SubtypeInteger::Enum},
                  .defaultValue = (Integer)MotionHardware::MotionHardwareDevice,
                  .editorData =
                      PortEditorData{
                          .enumOptions = MotionHardwareStrings(),
                      },
              },
          },
      .outputs =
          {
              Port{
                  .name = "Has Acceleration",
                  .tag = Ports::HasAcceleration,
                  .typeInfo = {Type::BOOLEAN},
                  .defaultValue = false,
              },
              Port{
                  .name = "Acceleration",
                  .tag = Ports::Acceleration,
                  .typeInfo = {Type::VEC3},
                  .defaultValue = FloatVec3Zero,
              },

              Port{
                  .name = "Has Rotation Rate",
                  .tag = Ports::HasRotationRate,
                  .typeInfo = {Type::BOOLEAN},
                  .defaultValue = false,
              },
              Port{
                  .name = "Rotation Rate",
                  .tag = Ports::RotationRate,
                  .typeInfo = {Type::VEC3},
                  .defaultValue = FloatVec3Zero,
              },
          },
      .editorData =
          PatchEditorData{
              .libraryInfo =
                  {
                      .aliases = {"gyroscope", "accelerometer"},
                      .tags = {kEditorDataLibraryInfoTagUnimportant},
                      .category = kEditorDataLibraryInfoCategoryDevice,
                  },
          },
  };
}
} // namespace diamond::engine
