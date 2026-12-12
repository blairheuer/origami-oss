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

#include "prototype.h"

#include <diamond/DEReport/DEReport.h>
#include <diamond/foundation/builtin_to_prototype.h>
#include <diamond/foundation/editor_data.h>
#include <folly/container/F14Set.h>
#include "PatchState.h"

namespace diamond::engine {
PatchPrototype::~PatchPrototype() = default;

PortTag PatchPrototype::loopedByLayerPortTag(void) const {
  // By default, patches do not have a layer port that they should be looped by.
  return (PortTag)0;
}

void PatchPrototype::enumerateObservedEvents(
    const std::function<void(const PatchObservedEvent observedEvent)>& callback)
    const {
  for (const auto observedEvent : observedEvents()) {
    callback(observedEvent);
  }
}

bool PatchPrototype::observesEvent(
    const PatchObservedEvent observedEvent) const {
  return observedEvents().contains(observedEvent);
}

const folly::F14FastSet<PatchObservedEvent>& PatchPrototype::observedEvents(
    void) const {
  static folly::F14FastSet<PatchObservedEvent> observedEvents = {};
  return observedEvents;
}

bool PatchPrototype::providesDataChannelConnection(void) const {
  return false;
}

const std::vector<Patch>& PatchPrototype::patches(void) const {
  // Build this lazily if not already computed.
  if (patches_.empty()) {
    patches_ = prototypePatches();

    std::optional<Builtin> builtin;
    for (auto& patch : patches_) {
      // If you are failing on this line, then you defined a patch without
      // specifying the builtin on the
      DEReportMustFixIf(
          patch.builtin == Builtin::DO_NOTHING,
          "PatchPrototypes must specify builtin on all defined patches.");

      DEReportMustFixIf(
          builtin.has_value() && builtin.value() != patch.builtin,
          "All the patches for the same PatchPrototype object should have the same builtin.");
      builtin = patch.builtin;

      // If the patch does not specify a prototype, use the default based on the
      // builtin.
      if (patch.prototype.empty()) {
        patch.prototype = builtinToPrototype(patch.builtin);
      }
    }
    DEReportMustFixIf(
        patches_.empty(), "PatchPrototype must define at least one patch.");
  }
  return patches_;
}

Builtin PatchPrototype::builtin(void) const {
  // Just grab the builtin off the first patch since they are all the same.
  return patches().front().builtin;
}

std::vector<Patch> PatchPrototype::prototypePatches() const {
  return {
      prototypePatch(),
  };
}

Patch PatchPrototype::prototypePatch() const {
  return Patch{};
}

std::unique_ptr<PatchState> PatchPrototype::initialState() const {
  return nullptr;
}

bool PatchPrototype::usesState() const {
  return false;
}

Patch PatchPrototype::binary_prototype(
    const Builtin builtin,
    const std::string& name,
    PortTag outputTag,
    Value defaultOutput,
    Type inputType,
    Subtype inputSubtype,
    Type outputType,
    const Array<std::string>& replaceable,
    const std::vector<std::string>& aliases,
    const std::vector<std::string>& hotkeys,
    const std::vector<std::string>& tags,
    const std::string& category) {
  TypeInfo typeInfo{inputType, inputSubtype};
  Value defaultValue = Value::defaultValue(inputType);

  return Patch{
      .builtin = builtin,
      .name = name,
      .inputs =
          {
              Port{
                  .typeInfo = typeInfo,
                  .defaultValue = defaultValue,
              },
              Port{
                  .typeInfo = typeInfo,
                  .defaultValue = defaultValue,
              },
          },
      .outputs =
          {
              Port{
                  .tag = outputTag,
                  .typeInfo = TypeInfo{outputType},
                  .defaultValue = defaultOutput,
              },
          },
      .replaceableBuiltins = replaceable,
      .editorData =
          PatchEditorData{
              .libraryInfo =
                  {
                      .aliases = aliases,
                      .hotkeys = hotkeys,
                      .tags = tags,
                      .category = category,
                  },
              .variableInputCount = {2, kVariablePortCountMaxDefault},
          },
  };
};

Patch PatchPrototype::unary_prototype(
    const Builtin builtin,
    const std::string& name,
    PortTag outputTag,
    Value defaultOutput,
    Type inputType,
    Subtype inputSubtype,
    Type outputType,
    const std::vector<std::string>& aliases,
    const std::vector<std::string>& hotkeys,
    const std::vector<std::string>& tags,
    const std::string& category) {
  return Patch{
      .builtin = builtin,
      .name = name,
      .inputs =
          {
              Port{
                  .typeInfo = TypeInfo{inputType, inputSubtype},
                  .defaultValue = Value::defaultValue(inputType),
              },
          },
      .outputs =
          {
              Port{
                  .tag = outputTag,
                  .typeInfo = TypeInfo{outputType},
                  .defaultValue = defaultOutput,
              },
          },
      .editorData =
          PatchEditorData{
              .libraryInfo =
                  {
                      .aliases = aliases,
                      .hotkeys = hotkeys,
                      .tags = tags,
                      .category = category,
                  },
          },
  };
};
} // namespace diamond::engine
