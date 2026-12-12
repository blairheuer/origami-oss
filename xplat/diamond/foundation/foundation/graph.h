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

#include <iosfwd>
#include <iterator>
#include <memory>
#include <set>
#include <string>
#include <unordered_set>
#include <vector>

#include <diamond/foundation/ComponentReference.h>
#include <diamond/foundation/array.h>
#include <diamond/foundation/builtins.h>
#include <diamond/foundation/patch_kind_generated.h>
#include <diamond/foundation/port_loop_behavior_generated.h>
#include <diamond/foundation/type_info.h>
#include <diamond/foundation/types.h>
#include <diamond/foundation/unstructured.h>
#include <diamond/foundation/value.h>
#include <diamond/utils/hash.h>

namespace diamond::engine {
struct Patch;
struct Port;
struct Connection;
struct ModelLayer;

struct Connection {
  PatchID fromPatch = IDInvalid;
  PortID fromPort = IDInvalid;
  PatchID toPatch = IDInvalid;
  PortID toPort = IDInvalid;

  bool operator==(const Connection& other) const;
};

static_assert(
    std::is_trivially_copyable<Connection>::value,
    "Should be trivial");

std::ostream& operator<<(std::ostream& os, const Connection& connection);
} // namespace diamond::engine

namespace std {
template <>
struct hash<diamond::engine::Connection> {
  using argument_type = diamond::engine::Connection;
  using value_type = std::size_t;

  value_type operator()(argument_type const& s) const {
    std::size_t seed = 0;
    diamond::hash_combine(seed, s.fromPatch);
    diamond::hash_combine(seed, s.fromPort);
    diamond::hash_combine(seed, s.toPatch);
    diamond::hash_combine(seed, s.toPort);
    return seed;
  }
};
} // namespace std

namespace diamond::engine {
struct ModelLayer {
  PatchID identifier = IDInvalid;
  std::vector<ModelLayer> sublayers;
  std::vector<ModelLayer> maskedLayers;

  ModelLayer(
      ID identifier = IDInvalid,
      std::vector<ModelLayer> sublayers = {},
      std::vector<ModelLayer> maskedLayers = {});

  ModelLayer(const ModelLayer& layer, const std::set<PatchID>& excludingLayers);

  bool operator==(const ModelLayer& other) const {
    return identifier == other.identifier && sublayers == other.sublayers &&
        maskedLayers == other.maskedLayers;
  };
  bool operator!=(const ModelLayer& other) const {
    return !(*this == other);
  };

  bool isEmpty() const {
    return (
        identifier == IDInvalid && sublayers.empty() && maskedLayers.empty());
  }
};

std::ostream& operator<<(std::ostream& stream, const ModelLayer& layer);

/**
 Patch is a simple data type to describe a patch graph.

 You can initialize a patch as follows:
 Patch {
 .name = "name",
 .inputs = {
 ...
 },
 .inputs = {},
 }
 */
struct Patch {
  PatchID identifier = IDInvalid;
  PatchKind kind = PatchKind::UNKNOWN;
  Builtin builtin = Builtin::DO_NOTHING;
  std::string name;
  std::string prototype;
  ModelLayer layerHierarchy;
  Array<Port> inputs;
  Array<Port> outputs;
  Array<std::string> replaceableBuiltins;
  Unstructured::Map editorData;
  Bool patchIsEphemeral = false;
  ComponentReference componentReference{};

  Array<Connection> connections;
  Array<Patch> subpatches;

  bool hasVariableInputCount(void) const;
  bool hasVariableOutputCount(void) const;

  bool operator<(const Patch& other) const {
    return identifier < other.identifier;
  }

  bool operator==(const Patch& other) const = default;
  bool operator!=(const Patch& other) const {
    return !(*this == other);
  };
};

std::ostream& operator<<(std::ostream& os, const Patch& patch);

struct Port {
  PortID identifier = 0;
  std::string name = {};
  PortTag tag = 0;
  TypeInfo typeInfo = {};
  Value defaultValue = {0.0};
  Unstructured::Map editorData = Unstructured::emptyMap();
  PortLoopBehavior loopBehavior = PortLoopBehavior::Default;
  /// The main identifier of the virtual port that writes to this port.
  PortID virtualPortID = 0;

  /// Whether this is a variant port on this patch.
  bool isVariant(void) const;

  bool operator==(const Port& other) const;
  bool operator!=(const Port& other) const {
    return !(*this == other);
  };
};

std::ostream& operator<<(std::ostream& os, const Port& port);
} // namespace diamond::engine
