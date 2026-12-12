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

#include "JSON2LottiePatch.h"

#include <diamond/core/didentifier.h>
#include <diamond/foundation/LoopUtils.h>
#include <diamond/foundation/LottieResource.h>
#include <diamond/foundation/editor_data.h>
#include <diamond/foundation/layer_defaults.h>
#include "../util/layer_port_creation.h"

namespace diamond::engine {
void JSON2LottiePatch::evaluate(IPatchEvaluationContext& ctx) const {
  const LoopCount inputLoopCount = ctx.loopCount();
  const Loop& inputLoopValue = ctx.readLoop(Ports::VALUE);

  Loop outputLoopResult;
  outputLoopResult.reserve(inputLoopCount);
  Loop outputLoopError;
  outputLoopError.reserve(inputLoopCount);

  auto isValid = [](std::shared_ptr<LottieResource>& r) -> bool {
    return (r->width() > 0 && r->height() > 0 && r->duration() > 0);
  };

  for (LoopIndex loopIndex = 0; loopIndex < inputLoopCount; ++loopIndex) {
    const Value& value = valueAtLoopIndex(inputLoopValue, loopIndex);
    const auto uu = value.asUnstructuredRefOrCopy();
    std::string cacheName = std::to_string(DIdentifierCreate());
    cacheName += ".jlottie";

    auto lottieAnimation = std::make_shared<LottieResource>(cacheName, uu);
    const Value result = ctx.addResource(lottieAnimation);

    const bool validLottie = isValid(lottieAnimation);
    outputLoopError.emplace_back(Value(!validLottie));
    if (validLottie) {
      outputLoopResult.emplace_back(result);
    } else {
      outputLoopResult.emplace_back(LayerDefaults::UNKNOWN_LOTTIE);
    }
  }

  ctx.writeLoop(Ports::RESOURCE, std::move(outputLoopResult));
  ctx.writeLoop(Ports::ERROR, std::move(outputLoopError));
}

Patch JSON2LottiePatch::prototypePatch() const {
  return Patch{
      .builtin = Builtin::JSON_TO_LOTTIE,
      .name = "JSON to Lottie",
      .prototype = "builtin.structure.lottie",
      .inputs =
          {
              Port{
                  .name = "JSON",
                  .tag = Ports::VALUE,
                  .typeInfo = {Type::UNSTRUCTURED},
                  .defaultValue = Unstructured::empty(),
                  .editorData = PortEditorData{.hiddenValue = false},
              },
          },
      .outputs =
          {
              Port{
                  .name = "Lottie Animation",
                  .tag = Ports::RESOURCE,
                  .typeInfo = {Type::LOTTIE_ANIMATION},
                  .defaultValue = LayerDefaults::UNKNOWN_LOTTIE,
              },
              Port{
                  .name = "Error",
                  .tag = Ports::ERROR,
                  .typeInfo = {Type::BOOLEAN},
                  .defaultValue = false,
              },
          },
      .editorData =
          PatchEditorData{
              .libraryInfo =
                  {
                      .tags = {kEditorDataLibraryInfoTagUnimportant},
                      .category = kEditorDataLibraryInfoCategoryUtility,
                  },
          },
  };
};
} // namespace diamond::engine
