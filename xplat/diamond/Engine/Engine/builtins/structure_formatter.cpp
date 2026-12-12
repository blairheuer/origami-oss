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

#include "structure_formatter.h"

#include <sstream>

#include <diamond/core/didentifier.h>
#include <diamond/foundation/LoopUtils.h>
#include <diamond/foundation/editor_data.h>
#include <diamond/foundation/path_builder.h>
#include <diamond/foundation/unstructured_parser.h>

namespace diamond::engine {

#pragma mark - JSON To Text
#pragma region JSON To Text

void UnstructuredToTextPatch::evaluate(IPatchEvaluationContext& ctx) const {
  const LoopCount inputLoopCount = ctx.loopCount();
  const Loop& inputLoopValue = ctx.readLoop(StructureFormatterPorts::INPUT);

  Loop outputLoop;
  outputLoop.reserve(inputLoopCount);

  for (const auto& value : inputLoopValue) {
    const auto uu = value.asUnstructuredRefOrCopy();
    outputLoop.emplace_back(uu.unstructured.asPrettyString());
  }

  ctx.writeLoop(StructureFormatterPorts::RESULT, std::move(outputLoop));
}

Patch UnstructuredToTextPatch::prototypePatch() const {
  return Patch{
      .builtin = Builtin::STRUCTURE_FORMATTER,
      .name = "JSON to Text",
      .prototype = "builtin.structure.format",
      .inputs =
          {
              Port{
                  .name = "JSON",
                  .tag = StructureFormatterPorts::INPUT,
                  .typeInfo = {Type::UNSTRUCTURED},
                  .defaultValue = Unstructured::empty(),
                  .editorData = PortEditorData{.hiddenValue = false},
              },
          },
      .outputs =
          {
              Port{
                  .name = "Text",
                  .tag = StructureFormatterPorts::RESULT,
                  .typeInfo = {Type::STRING},
              },
          },
      .editorData =
          PatchEditorData{
              .libraryInfo =
                  {
                      .aliases = {"Structure Formatter", "Text from JSON"},
                      .tags = {kEditorDataLibraryInfoTagUnimportant},
                      .category = kEditorDataLibraryInfoCategoryData,
                  },
          },
  };
};

#pragma endregion

#pragma mark - JSON To Shape
#pragma region JSON To Shape

void UnstructuredToShapePatch::evaluate(IPatchEvaluationContext& ctx) const {
  const LoopCount inputLoopCount = ctx.loopCount();
  const Loop& inputLoopValue = ctx.readLoop(StructureFormatterPorts::INPUT);
  const Loop& inputLoopSize = ctx.readLoop(StructureFormatterPorts::SIZE);

  Loop outputLoopResult;
  outputLoopResult.reserve(inputLoopCount);
  Loop outputLoopError;
  outputLoopError.reserve(inputLoopCount);

  for (LoopIndex loopIndex = 0; loopIndex < inputLoopCount; ++loopIndex) {
    const Value& value = valueAtLoopIndex(inputLoopValue, loopIndex);
    const auto uu = value.asUnstructuredRefOrCopy();

    const FloatVec2 spaceVec2 = valueAtLoopIndex(inputLoopSize, loopIndex);
    const FloatVec4 computedFrame =
        (FloatVec4){.x = 0, .y = 0, .z = spaceVec2.x, .w = spaceVec2.y};

    diamond::engine::PathBuilder builder;
    Path path = builder.build(
        uu.unstructured,
        1.0, // Keep scale multiplier always at 1 here.
        computedFrame,
        DIdentifierCreate());
    outputLoopResult.emplace_back(std::move(path));

    std::string errorStr;
    switch (builder.error()) {
      case diamond::engine::PathBuilderError::NoError:
        break;
      case diamond::engine::PathBuilderError::UnstructuredNotAMap:
      case diamond::engine::PathBuilderError::MissingPathKey:
        errorStr = "missing path key";
        break;
      case diamond::engine::PathBuilderError::PathKeyNotAnArray:
        errorStr = "missing instructions array";
        break;
      case diamond::engine::PathBuilderError::InstructionError:
        errorStr = builder.errorData();
        break;
      default:
        errorStr = "unknown key";
        break;
    }
    outputLoopError.emplace_back(std::move(errorStr));
  }

  ctx.writeLoop(StructureFormatterPorts::RESULT, std::move(outputLoopResult));
  ctx.writeLoop(StructureFormatterPorts::ERROR, std::move(outputLoopError));
}

Patch UnstructuredToShapePatch::prototypePatch() const {
  return Patch{
      .builtin = Builtin::JSON_TO_SHAPE,
      .name = "JSON to Shape",
      .prototype = "builtin.structure.shape",
      .inputs =
          {
              Port{
                  .name = "JSON",
                  .tag = StructureFormatterPorts::INPUT,
                  .typeInfo = {Type::UNSTRUCTURED},
                  .defaultValue = Unstructured::empty(),
                  .editorData = PortEditorData{.hiddenValue = false},
              },
              Port{
                  .name = "Coordinate Space",
                  .tag = StructureFormatterPorts::SIZE,
                  .typeInfo = {Type::VEC2},
                  .defaultValue = FloatVec2{1.0, 1.0},
                  .editorData = PortEditorData{.hiddenValue = false},
              },
          },
      .outputs =
          {
              Port{
                  .name = "Shape",
                  .tag = StructureFormatterPorts::RESULT,
                  .typeInfo = {Type::PATH},
              },
              Port{
                  .name = "Error",
                  .tag = StructureFormatterPorts::ERROR,
                  .typeInfo = {Type::STRING},
              },
          },
      .editorData =
          PatchEditorData{
              .libraryInfo =
                  {
                      .tags = {kEditorDataLibraryInfoTagUnimportant},
                      .category = kEditorDataLibraryInfoCategoryData,
                  },
          },
  };
};

#pragma endregion

#pragma mark - Text to JSON
#pragma region Text to JSON

void TextToUnstructuredPatch::evaluate(IPatchEvaluationContext& ctx) const {
  const LoopCount inputLoopCount = ctx.loopCount();
  const Loop& inputLoopValue = ctx.readLoop(StructureFormatterPorts::INPUT);

  Loop outputLoop;
  outputLoop.reserve(inputLoopCount);

  for (const auto& value : inputLoopValue) {
    auto parsed = parseJSONToUnstructured(static_cast<std::string>(value));
    if (parsed) {
      outputLoop.emplace_back(std::move(*parsed));
    } else {
      outputLoop.emplace_back(Unstructured::empty());
    }
  }

  ctx.writeLoop(StructureFormatterPorts::RESULT, std::move(outputLoop));
}

Patch TextToUnstructuredPatch::prototypePatch() const {
  return Patch{
      .builtin = Builtin::TEXT_TO_JSON,
      .name = "Text to JSON",
      .prototype = "builtin.structure.text2json",
      .inputs =
          {
              Port{
                  .name = "Text",
                  .tag = StructureFormatterPorts::INPUT,
                  .typeInfo = {Type::STRING},
                  .defaultValue = "",
                  .editorData = PortEditorData{.hiddenValue = false},
              },
          },
      .outputs =
          {
              Port{
                  .name = "JSON",
                  .tag = StructureFormatterPorts::RESULT,
                  .typeInfo = {Type::UNSTRUCTURED},
              },
          },
      .editorData =
          PatchEditorData{
              .libraryInfo =
                  {
                      .tags = {kEditorDataLibraryInfoTagUnimportant},
                      .category = kEditorDataLibraryInfoCategoryData,
                  },
          },
  };
};

#pragma endregion

} // namespace diamond::engine
