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

#include "DateTimeFormatterPatch.h"

#include <diamond/foundation/LoopUtils.h>
#include <diamond/foundation/editor_data.h>
#include <array>

static size_t const kFormatBufferSize = 128;

namespace diamond::engine {
static std::vector<std::pair<std::string, std::string>>& formatPresets() {
  // These are used as enumOptions for the port so don't re-order, just add new
  // ones at the end (before 'Custom')
  static std::vector<std::pair<std::string, std::string>> presets = {
      {"12 Hour Time (9:41 AM)", "%-l:%M %p"},
      {"12 Hour Time (9:41:00 AM)", "%-l:%M:%S %p"},
      {"24 Hour Time (09:41)", "%H:%M"},
      {"24 Hour Time (09:41:00)", "%H:%M:%S"},
      {"Short Date (2016-04-01)", "%Y-%m-%d"},
      {"Short Date (01-04-2016)", "%d-%m-%Y"},
      {"Short Date (04-01-2016)", "%m-%d-%Y"},
      {"Medium Date (Jan 1, 2016)", "%b %-d, %Y"},
      {"Medium Date (1 Jan, 2016)", "%-d %b, %Y"},
      {"Long Date (January 1, 2016)", "%B %-d, %Y"},
      {"Long Date (1 January, 2016)", "%-d %B, %Y"},
      {"Media Time (03:20)", "%M:%S"},
      {"Short Media Time (3:20)", "%-M:%S"},
      {"Custom", ""},
  };
  return presets;
}

void DateTimeFormatterPatch::evaluate(IPatchEvaluationContext& ctx) const {
  const auto& presets = formatPresets();

  const LoopCount inputLoopCount = ctx.loopCount();
  const Loop& inputLoopTime = ctx.readLoop(Ports::TIME);
  const Loop& inputLoopPresetFormat = ctx.readLoop(Ports::PRESET_FORMAT);
  const Loop& inputLoopCustomFormat = ctx.readLoop(Ports::CUSTOM_FORMAT);

  Loop outputLoop;
  outputLoop.reserve(inputLoopCount);

  for (LoopIndex loopIndex = 0; loopIndex < inputLoopCount; ++loopIndex) {
    time_t time = static_cast<time_t>(
        static_cast<Float>(valueAtLoopIndex(inputLoopTime, loopIndex)));

    // NOTE: The time value that comes in will cause gmtime to crash when it
    // rolls over to negative or is too large. Only supports up until January
    // 19, 2038.
    time = std::max(static_cast<time_t>(0), time);
    time = std::min(time, static_cast<time_t>(INT_MAX));

    const Integer enumIndex =
        valueAtLoopIndex(inputLoopPresetFormat, loopIndex);

    String formatString;
    if (enumIndex < presets.size() - 1) {
      formatString = presets[enumIndex].second;
    }
    if (formatString.length() == 0) {
      // Use the custom format instead
      formatString = static_cast<String>(
          valueAtLoopIndex(inputLoopCustomFormat, loopIndex));
    }

    std::array<char, kFormatBufferSize> formattedBuffer = {0};
    const size_t written = std::strftime(
        formattedBuffer.data(),
        kFormatBufferSize,
        formatString.c_str(),
        gmtime(&time));
    if (written == 0) {
      outputLoop.push_back(Value(""));
    } else {
      outputLoop.push_back(Value(formattedBuffer.data()));
    }
  }

  ctx.writeLoop(Ports::FORMATTED, std::move(outputLoop));
}

Patch DateTimeFormatterPatch::prototypePatch() const {
  std::vector<String> enumOptions;
  const auto& presets = formatPresets();
  enumOptions.reserve(presets.size());
  for (const auto& preset : presets) {
    enumOptions.push_back(preset.first);
  }

  return Patch{
      .builtin = Builtin::DATE_TIME_FORMATTER,
      .name = "Date & Time Formatter",
      .prototype = "builtin.time.formatter",
      .inputs =
          {
              Port{
                  .name = "Time",
                  .tag = Ports::TIME,
                  .typeInfo = {Type::FLOAT},
                  .defaultValue = 0.0,
              },
              Port{
                  .name = "Format",
                  .tag = Ports::PRESET_FORMAT,
                  .typeInfo = {Type::INTEGER, SubtypeInteger::Enum},
                  .defaultValue = 0,
                  .editorData = PortEditorData{.enumOptions = enumOptions},
              },
              Port{
                  .name = "Custom Format",
                  .tag = Ports::CUSTOM_FORMAT,
                  .typeInfo = {Type::STRING},
                  .defaultValue = "",
              },
          },
      .outputs =
          {
              Port{
                  .tag = Ports::FORMATTED,
                  .typeInfo = {Type::STRING},
              },
          },
      .editorData =
          PatchEditorData{
              .libraryInfo =
                  {
                      .category = kEditorDataLibraryInfoCategoryTime,
                  },
          },
  };
};
} // namespace diamond::engine
