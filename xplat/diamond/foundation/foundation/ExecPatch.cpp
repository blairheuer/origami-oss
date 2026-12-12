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

#include "ExecPatch.h"

#include <diamond/foundation/PatchKindUtils.h>
#include <diamond/foundation/type_info.h>
#include <diamond/foundation/type_info_helpers.h>

namespace diamond::engine {
template <typename TypeOut, typename TypeIn, typename... Args>
auto mapInScope(const Array<TypeIn>& arr, Args... args)
    -> std::shared_ptr<TypeOut> {
  TypeOut out;
  out.reserve(arr.size());
  for (const auto& item : arr) {
    out.emplace_back(item, args...);
  }
  return std::make_shared<TypeOut>(std::move(out));
}

static bool computeUsesInputLoopBehaviors(const Array<Port>& inputs) {
  // Uses input loop behaviors if any are not default.
  return std::any_of(inputs.begin(), inputs.end(), [](const Port& input) {
    return input.loopBehavior != PortLoopBehavior::Default;
  });
};

static bool computeIsLoopable(
    const PatchKind patchKind,
    const Array<Port>& inputs) {
  if (patchKindIsComponent(patchKind)) {
    // Components are only loopable if at least one port has the loop input port
    // loop behavior.
    return std::any_of(inputs.begin(), inputs.end(), [](const Port& input) {
      return input.loopBehavior == PortLoopBehavior::InputLoop;
    });
  } else {
    // Builtins are always loopable.
    return true;
  }
};

ExecPatch::ExecPatch(const Patch& rhs)
    :
#if DEBUG
      debugPatch(rhs),
#endif
      identifier(rhs.identifier),
      builtin(rhs.builtin),
      kind(rhs.kind),
      variableInputCount(rhs.hasVariableInputCount()),
      variableOutputCount(rhs.hasVariableOutputCount()),
      usesInputLoopBehaviors(computeUsesInputLoopBehaviors(rhs.inputs)),
      isLoopable(computeIsLoopable(rhs.kind, rhs.inputs)),
      inputs_(
          mapInScope<folly::fbvector<ExecPort>>(
              rhs.inputs,
              true,
              rhs.kind,
              rhs.identifier,
              usesInputLoopBehaviors)),
      outputs_(
          mapInScope<folly::fbvector<ExecPort>>(
              rhs.outputs,
              false,
              rhs.kind,
              rhs.identifier)),
      subpatches_(mapInScope<folly::fbvector<ExecPatch>>(rhs.subpatches)),
      typeInfo_(typeInfoForPatch(rhs)),
      layerHierarchy(std::make_shared<ModelLayer>(rhs.layerHierarchy)) {
}

folly::fbvector<ExecPort>& ExecPatch::inputs(void) {
  return *inputs_;
}

const folly::fbvector<ExecPort>& ExecPatch::inputs(void) const {
  return *inputs_;
}

folly::fbvector<ExecPort>& ExecPatch::outputs(void) {
  return *outputs_;
}

const folly::fbvector<ExecPort>& ExecPatch::outputs(void) const {
  return *outputs_;
}

folly::fbvector<ExecPatch>& ExecPatch::subpatches(void) {
  return *subpatches_;
}

const folly::fbvector<ExecPatch>& ExecPatch::subpatches(void) const {
  return *subpatches_;
}

const TypeInfo& ExecPatch::typeInfo(void) const {
  return typeInfo_;
}
} // namespace diamond::engine
