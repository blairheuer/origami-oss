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

#include "ExecComponent.h"

#include <diamond/foundation/builtins.h>
#include <diamond/foundation/graph.h>
#include "../util/editor_data_utils.h"

namespace diamond::engine {
ExecComponent::ExecComponent(
    const std::shared_ptr<const Patch>& patch,
    std::shared_ptr<const IStaticValueProvider> staticValueProvider,
    std::shared_ptr<const IExecComponentByPrototypeProvider>
        componentByPrototypeProvider,
    const std::shared_ptr<const BuiltinRegistry>& builtinRegistry)
    : ExecPatchContainer(
          patch,
          std::move(staticValueProvider),
          std::move(componentByPrototypeProvider),
          builtinRegistry),
      prototype_(patch->prototype),
      componentReference_(patch->componentReference),
      isLayerComponent_(isLayerBuiltin(patch->builtin)),
      canvasContainerSize_(
          DEEditorDataExtractCanvasContainerSize(patch->editorData)) {}

bool ExecComponent::isLayerComponent(void) const {
  return isLayerComponent_;
}

const std::string& ExecComponent::prototype(void) const {
  return prototype_;
}

const ComponentReference& ExecComponent::componentReference(void) const {
  return componentReference_;
}

FloatVec2 ExecComponent::canvasContainerSize(void) const {
  return canvasContainerSize_;
}
} // namespace diamond::engine
