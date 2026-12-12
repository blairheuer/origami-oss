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

#include "graph.h"

namespace diamond::engine {
bool Patch::hasVariableInputCount(void) const {
  return editorData.find("inputCount") != editorData.end();
}

bool Patch::hasVariableOutputCount(void) const {
  return editorData.find("outputCount") != editorData.end();
}

bool Port::isVariant(void) const {
  auto isVariantIt = editorData.find("isVariant");
  if (isVariantIt == editorData.end()) {
    return false;
  }
  return isVariantIt->second.asBool();
}

bool Port::operator==(const Port& other) const {
  return identifier == other.identifier && tag == other.tag &&
      name == other.name && typeInfo == other.typeInfo &&
      defaultValue == other.defaultValue && editorData == other.editorData &&
      loopBehavior == other.loopBehavior &&
      virtualPortID == other.virtualPortID;
}

bool Connection::operator==(const Connection& other) const {
  return fromPatch == other.fromPatch && fromPort == other.fromPort &&
      toPatch == other.toPatch && toPort == other.toPort;
}

static std::vector<ModelLayer> copyRecursively(
    const std::vector<ModelLayer>& layers,
    const std::set<PatchID>& excludingLayers) {
  if (excludingLayers.empty()) {
    return std::vector<ModelLayer>(layers);
  }
  std::vector<ModelLayer> result;
  for (const auto& l : layers) {
    if (excludingLayers.find(l.identifier) == excludingLayers.end()) {
      ModelLayer m;
      m.sublayers = copyRecursively(l.sublayers, excludingLayers);
      m.maskedLayers = copyRecursively(l.maskedLayers, excludingLayers);
      m.identifier = l.identifier;
      result.push_back(m);
    }
  }
  return result;
}

ModelLayer::ModelLayer(
    const ModelLayer& layer,
    const std::set<PatchID>& excludingLayers) {
  identifier = layer.identifier;

  sublayers = copyRecursively(layer.sublayers, excludingLayers);
  maskedLayers = copyRecursively(layer.maskedLayers, excludingLayers);
}

ModelLayer::ModelLayer(
    const ID identifier,
    std::vector<ModelLayer> sublayers,
    std::vector<ModelLayer> maskedLayers)
    : identifier(identifier),
      sublayers(std::move(sublayers)),
      maskedLayers(std::move(maskedLayers)) {}

std::ostream& operator<<(std::ostream& stream, const ModelLayer& layer) {
  std::function<void(const ModelLayer&, int)> recur;
  recur = [&stream, &recur](const ModelLayer& l, int indent) {
    for (int i = 0; i < indent; i++) {
      stream << '-';
    };
    stream << l.identifier << std::endl;
    for (ModelLayer s : l.sublayers) {
      recur(s, indent + 1);
    }
  };
  recur(layer, 0);
  return stream;
};

// LCOV_EXCL_START
std::ostream& operator<<(std::ostream& os, const Patch& patch) {
  os << "[patch:" << patch.identifier << " name: " << patch.name
     << " builtin: " << (unsigned long long)patch.builtin;
  if (patch.inputs.begin() == patch.inputs.end() &&
      patch.outputs.begin() == patch.outputs.end()) {
    os << "]";
  } else {
    for (const Port& p : patch.inputs) {
      os << "  " << p << std::endl;
    }
    for (const Port& p : patch.outputs) {
      os << "  " << p << std::endl;
    }
  }

  for (const Patch& subpatch : patch.subpatches) {
    os << subpatch << std::endl;
  }

  for (const Connection& connection : patch.connections) {
    os << connection << std::endl;
  }

  return os;
}

std::ostream& operator<<(std::ostream& os, const TypeInfo& typeInfo) {
  os << "[type: " << std::string(EnumNameType(typeInfo.type)) << "]";
  return os;
}

std::ostream& operator<<(std::ostream& os, const Port& port) {
  os << "[" << port.name << ":" << port.identifier << " tag: " << port.tag
     << " typeInfo: " << port.typeInfo << " defaultValue: " << port.defaultValue
     << "]";
  return os;
}

std::ostream& operator<<(std::ostream& os, const Connection& connection) {
  os << "[connection:" << connection.fromPort << "->" << connection.toPort
     << "]";
  return os;
}

// LCOV_EXCL_STOP
} // namespace diamond::engine
