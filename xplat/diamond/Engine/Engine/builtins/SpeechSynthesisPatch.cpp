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

#include "SpeechSynthesisPatch.h"

#include <diamond/foundation/Loop.h>
#include <diamond/foundation/LoopUtils.h>
#include <diamond/foundation/speech_synthesis_info_generated.h>
#include <diamond/foundation/subtypes.h>

namespace diamond::engine {

namespace {
// Helper to convert FlatBuffers enum names to a vector of strings for the UI
std::vector<std::string> speechSynthesisLanguageNames() {
  std::vector<std::string> names;
  const char* const* enumNames = EnumNamesSpeechSynthesisLanguage();
  for (size_t i = 0; enumNames[i] != nullptr; ++i) {
    names.emplace_back(enumNames[i]);
  }
  return names;
}
} // namespace

Patch SpeechSynthesisPatch::prototypePatch(void) const {
  return Patch{
      .builtin = Builtin::SPEECH_SYNTHESIS,
      .name = "Text To Speech",
      .inputs =
          {
              Port{
                  .name = "Text",
                  .tag = Ports::Text,
                  .typeInfo = {Type::STRING},
                  .defaultValue = "",
              },
              Port{
                  .name = "Play",
                  .tag = Ports::Play,
                  .typeInfo = {Type::BOOLEAN},
                  .defaultValue = false,
              },
              Port{
                  .name = "Reset",
                  .tag = Ports::Reset,
                  .typeInfo = {Type::BOOLEAN, SubtypeBool::Pulse},
                  .defaultValue = false,
              },
              Port{
                  .name = "Language",
                  .tag = Ports::Language,
                  .typeInfo = {Type::INTEGER, SubtypeInteger::Enum},
                  .defaultValue =
                      static_cast<Integer>(SpeechSynthesisLanguage::Default),
                  .editorData =
                      PortEditorData{
                          .enumOptions = speechSynthesisLanguageNames(),
                      },
              },
          },
      .outputs =
          {
              Port{
                  .name = "Current Text",
                  .tag = Ports::CurrentText,
                  .typeInfo = {Type::STRING},
                  .defaultValue = "",
              },
              Port{
                  .name = "Range Start",
                  .tag = Ports::RangeStart,
                  .typeInfo = {Type::INTEGER},
                  .defaultValue = 0,
              },
              Port{
                  .name = "Range Length",
                  .tag = Ports::RangeLength,
                  .typeInfo = {Type::INTEGER},
                  .defaultValue = 0,
              },
          },
      .editorData =
          PatchEditorData{
              .libraryInfo =
                  {
                      .category = kEditorDataLibraryInfoCategoryMedia,
                  },
          },
  };
}

void SpeechSynthesisPatch::evaluate(IPatchEvaluationContext& ctx) const {
  const LoopCount inputLoopCount = ctx.loopCount();

  const Loop& inputLoopText = ctx.readLoop(Ports::Text);
  const Loop& inputLoopPlay = ctx.readLoop(Ports::Play);
  const Loop& inputLoopReset = ctx.readLoop(Ports::Reset);
  const Loop& inputLoopLanguage = ctx.readLoop(Ports::Language);

  Loop outputLoopCurrentText;
  Loop outputLoopRangeStart;
  Loop outputLoopRangeLength;

  outputLoopCurrentText.reserve(inputLoopCount);
  outputLoopRangeStart.reserve(inputLoopCount);
  outputLoopRangeLength.reserve(inputLoopCount);

  for (LoopIndex loopIndex = 0; loopIndex < inputLoopCount; ++loopIndex) {
    PatchIndexPath patchIndexPath = ctx.patchIndexPathAtLoopIndex(loopIndex);

    // Read input values
    const String text = valueAtLoopIndex(inputLoopText, loopIndex);
    const bool play = valueAtLoopIndex(inputLoopPlay, loopIndex);
    const bool reset = ctx.isDirtyAtLoopIndex(Ports::Reset, loopIndex) &&
        valueAtLoopIndex(inputLoopReset, loopIndex);
    const Integer languageInt = valueAtLoopIndex(inputLoopLanguage, loopIndex);
    const auto language = static_cast<SpeechSynthesisLanguage>(languageInt);

    // Create and send the speech synthesis request
    SpeechSynthesisRequest request = {
        .indexPath = patchIndexPath,
        .text = text,
        .language = language,
        .voice = 0, // Default voice (will be configurable in future)
        .play = play,
        .reset = reset,
    };
    ctx.addSpeechSynthesisRequest(std::move(request));

    // Get speech synthesis response from context
    const auto response = ctx.speechSynthesisResponse(patchIndexPath);

    // Output values from the response
    String currentText;
    Integer rangeStart = 0;
    Integer rangeLength = 0;

    if (response.has_value()) {
      currentText = response->text;
      rangeStart = static_cast<Integer>(response->rangeStart);
      rangeLength = static_cast<Integer>(response->rangeLength);
    }

    outputLoopCurrentText.emplace_back(currentText);
    outputLoopRangeStart.emplace_back(rangeStart);
    outputLoopRangeLength.emplace_back(rangeLength);
  }

  ctx.writeLoop(Ports::CurrentText, std::move(outputLoopCurrentText));
  ctx.writeLoop(Ports::RangeStart, std::move(outputLoopRangeStart));
  ctx.writeLoop(Ports::RangeLength, std::move(outputLoopRangeLength));
}

} // namespace diamond::engine
