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

#include "BuiltinRegistry.h"

#include <diamond/DEReport/DEReport.h>
#include <diamond/core/didentifier.h>
#include <diamond/foundation/builtin_to_prototype.h>

namespace diamond::engine {
void BuiltinRegistry::registerBuiltin(
    std::unique_ptr<PatchPrototype> prototype) {
  addPatches(prototype->patches());
  const auto builtin = prototype->builtin();
  builtins_[builtin] = std::move(prototype);
}

void BuiltinRegistry::registerBuiltinPrototypes(
    const std::vector<Patch>& prototypePatches) {
#if DEBUG
  for (const Patch& p : prototypePatches) {
    DEReportMustFixIf(
        p.prototype.empty(),
        "If you hit this then this patch did not specify the prototype like it should have.");
  }
#endif
  addPatches(prototypePatches);
}

void BuiltinRegistry::addPatches(const std::vector<Patch>& patches) {
  for (Patch p : patches) {
    DEReportMustFixIf(
        p.builtin == Builtin::DO_NOTHING,
        "If you hit this, then you have added a new patch but have not specified the builtin on the patch when defining it.");

    p.identifier = DIdentifierCreate();
    p.kind = PatchKind::BUILTIN;

    prototypes_.push_back(p);
  }
}

PatchPrototype* BuiltinRegistry::builtin(const Builtin builtin) const {
  auto iter = builtins_.find(builtin);
  if (iter == builtins_.end()) {
    return nullptr;
  } else {
    return iter->second.get();
  }
}

size_t BuiltinRegistry::builtinCount(void) const {
  return builtins_.size();
}

folly::F14FastMap<Builtin, std::vector<Patch>>
BuiltinRegistry::prototypePatchesByBuiltin(void) const {
  // NOTE: See comment in header about how this differs from
  // builtin(x)->patches().

  // NOTE: We keep this in order as the order is used when looking at some
  // layers.
  folly::F14FastMap<Builtin, std::vector<Patch>> builtinToPatchesMap;
  for (const auto& patch : prototypePatches()) {
    builtinToPatchesMap[patch.builtin].emplace_back(patch);
  }
  return builtinToPatchesMap;
}

const std::vector<Patch>& BuiltinRegistry::prototypePatches(void) const {
  return prototypes_;
}
} // namespace diamond::engine
