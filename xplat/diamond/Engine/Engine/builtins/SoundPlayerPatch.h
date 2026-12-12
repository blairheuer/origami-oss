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

#include <diamond/foundation/editor_data.h>
#include <diamond/foundation/type_classes.h>
#include "prototype.h"

namespace diamond::engine {
class SoundPlayerPatch final : public PatchMultiPrototype<SoundPlayerPatch> {
 public:
  enum Ports : PortTag {
    Sound = 1,
    Play = 2,
    Reset = 3,
    Looped = 4,
    Settings = 5,
    AudioFormat = 6,
    AudioRawData = 7,

    AudioMetering = 20,
    CurrentTime = 21,
    Duration = 22,
  };

  SUPPORTS_TYPE_VARIANCE(is_sound);

  // NOTE: In our current world of media playback, we need to send the current
  // state of the player on every frame to know if it exists at all and what
  // the renderer should do, so this always evaluates.
  PATCH_PROTOTYPE_ALWAYS_NEEDS_EVALUATE;

  template <enum Type T, Subtype S = 0>
  void evaluateType(IPatchEvaluationContext& ctx) const;

  template <enum Type T, Subtype S = 0>
  if_supported<T, S> prototypeByType() const {
    const bool isStreamingVariant = T == Type::RAW_DATA;

    Port settingsInputPort = Port{
        .name = "Settings",
        .tag = Ports::Settings,
        .typeInfo = {Type::UNSTRUCTURED},
        .defaultValue = Unstructured::empty(),
        .editorData =
            PortEditorData{
                .doNotCopyValueAcrossDeletedConnection = true,
            },
    };

    Port playInputPort = Port{
        .name = "Play",
        .tag = Ports::Play,
        .typeInfo = {Type::BOOLEAN},
        .defaultValue = false,
    };

    Array<Port> inputs;
    if (isStreamingVariant) {
      inputs = {
          Port{
              .name = "Raw Data",
              .tag = Ports::AudioRawData,
              .typeInfo = {T, S},
              .defaultValue = Value::defaultValue(T),
              .editorData =
                  PortEditorData{
                      .hiddenValue = true,
                      .isVariant = true,
                  },
              .loopBehavior = PortLoopBehavior::InputPassthrough,
          },
          Port{
              .name = "Format",
              .tag = Ports::AudioFormat,
              .typeInfo = {Type::UNSTRUCTURED},
              .defaultValue = Unstructured::empty(),
              .loopBehavior = PortLoopBehavior::InputPassthrough,
          },
          std::move(playInputPort),
          std::move(settingsInputPort),
      };
    } else {
      inputs = {
          Port{
              .name = "Sound",
              .tag = Ports::Sound,
              .typeInfo = {T, S},
              .defaultValue = Value::defaultValue(T),
              .editorData =
                  PortEditorData{
                      .isVariant = true,
                  },
          },
          std::move(playInputPort),
          Port{
              .name = "Reset",
              .tag = Ports::Reset,
              .typeInfo = {Type::BOOLEAN, SubtypeBool::Pulse},
              .defaultValue = false,
          },
          Port{
              .name = "Loop",
              .tag = Ports::Looped,
              .typeInfo = {Type::BOOLEAN},
              .defaultValue = false,
          },
          std::move(settingsInputPort),
      };
    }

    Port meteringOutputPort = Port{
        .name = "Metering",
        .tag = Ports::AudioMetering,
        .typeInfo = {Type::PATCH_INDEX_PATH, SubtypePatchIndexPath::Connection},
        .defaultValue = emptyPatchIndexPath(),
    };

    Array<Port> outputs;
    if (isStreamingVariant) {
      outputs = {
          std::move(meteringOutputPort),
      };
    } else {
      outputs = {
          Port{
              .name = "Current Time",
              .tag = Ports::CurrentTime,
              .typeInfo = {Type::FLOAT, SubtypeFloat::Duration},
              .defaultValue = 0.0,
          },
          Port{
              .name = "Duration",
              .tag = Ports::Duration,
              .typeInfo = {Type::FLOAT, SubtypeFloat::Duration},
              .defaultValue = 0.0,
          },
          std::move(meteringOutputPort),
      };
    }

    return Patch{
        .builtin = Builtin::SOUND_PLAYER,
        .name = "Sound Player",
        .inputs = std::move(inputs),
        .outputs = std::move(outputs),
        .editorData =
            PatchEditorData{
                .libraryInfo =
                    {
                        .category = kEditorDataLibraryInfoCategoryMedia,
                        .isDefaultVariant = (T == Type::SOUND),
                    },
            },
    };
  }

  template <enum Type T, Subtype S = 0>
  not_supported<T, S> prototypeByType() const {
    return std::nullopt;
  }
};
} // namespace diamond::engine
