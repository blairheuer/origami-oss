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

#include "EngineTestUtils.h"

#include <diamond/foundation/Loop.h>
#include "../Engine/builtins/BuiltinRegistry.h"
#include "../Engine/evaluation/EvalClientState.h"
#include "../Engine/evaluation/EvalFrameState.h"
#include "../Engine/evaluator/EvaluatorType.h"

namespace diamond::engine::tests {
Patch FakeComponentInstance(
    const PatchID identifier,
    std::string prototype,
    ComponentReference componentReference) {
  // Having subpatches implies that this is a component, so we must insert
  // a random subpatch into each instance. However, these may need to be
  // unique globally (and we want them to be consistent across tests),
  // so increment a static identifier for the subpatch identifiers.
  static PatchID subpatchID = 1000000000;

  return Patch{
      .identifier = identifier,
      .kind = PatchKind::COMPONENT_INSTANCE,
      .prototype = std::move(prototype),
      .componentReference = std::move(componentReference),
      .subpatches{
          Patch{
              .identifier = subpatchID++,
          },
      },
  };
}
} // namespace diamond::engine::tests
