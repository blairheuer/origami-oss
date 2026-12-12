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

#include "CompositionMigrationGradientColor.h"

#include <Engine/composition/composition.h>
#include <diamond/foundation/graph_generated.h>
#include <diamond/foundation/layer_ports.h>
#include <diamond/foundation/text_attributes.h>
#include <diamond/foundation/types.h>
#include <diamond/foundation/value.h>
#include "CompositionMigrationUtils.h"

namespace diamond::engine {

static bool _isJSONPatch(const Patch& patch) {
  switch (patch.builtin) {
    // Patches with SUPPORTS_TYPE_VARIANCE(is_json_compatible) that convert
    // values to/from Unstructured internally. GradientColor conversion changes
    // the JSON to RGBA (unexpected), so for these patches, we convert the type
    // to generic FloatVec4 to maintain XYZW expectation.
    case Builtin::ARRAY_INDEX:
    case Builtin::OBJECT_KEY:
    case Builtin::ARRAY_BUILDER:
    case Builtin::JSON_OBJECT:
    case Builtin::SET_OBJECT_FOR_KEY:
    case Builtin::STRUCTURE_PATH:
    case Builtin::INDEX_OF:
    case Builtin::CONTAINS:
    case Builtin::LOOP_TO_ARRAY:
      return true;
    default:
      return false;
  }
}

#pragma mark - GradientColor type to FloatVec4 type migration

static Value _migrateGradientColorValue(const Value& value) {
  const GradientColor gradientColor = static_cast<GradientColor>(value);
  const Color color = gradientColor.getFirstColor();
  return Value(FloatVec4{color.x, color.y, color.z, color.w});
}

static bool _isGenericVec4Port(const Port& port) {
  return port.typeInfo.type == Type::VEC4 &&
      port.typeInfo.subtype == to_underlying(SubtypeFloat::Generic);
}

static bool _migrateGradientColorPorts(Array<Port>& ports, bool isJSON) {
  bool migrated = false;
  std::vector<Port> updatedPorts;
  updatedPorts.reserve(ports.size());

  for (const auto& port : ports) {
    if (isJSON && _isGenericVec4Port(port)) {
      // For JSON/structure patches, convert generic VEC4 back to VEC4 Color.
      Port updatedPort = port;
      updatedPort.typeInfo.subtype = to_underlying(SubtypeFloat::Color);
      updatedPorts.push_back(std::move(updatedPort));
      migrated = true;
    } else if (port.typeInfo.type == Type::COLOR) {
      Port updatedPort = port;
      updatedPort.typeInfo.type = Type::VEC4;
      updatedPort.typeInfo.subtype = to_underlying(SubtypeFloat::Color);
      updatedPort.defaultValue = _migrateGradientColorValue(port.defaultValue);
      updatedPorts.push_back(std::move(updatedPort));
      migrated = true;
    } else {
      updatedPorts.push_back(port);
    }
  }

  if (migrated) {
    ports = Array<Port>(std::move(updatedPorts));
  }

  return migrated;
}

static bool _migrateGradientColorValues(folly::F14FastMap<ID, Value>& values) {
  bool migrated = false;

  for (auto& [id, value] : values) {
    if (value.type() == Type::COLOR) {
      value = _migrateGradientColorValue(value);
      migrated = true;
    }
  }

  return migrated;
}

static bool _migrateExternalComponentFromGradientColor(
    ExternalComponent& externalComponent) {
  bool migrated = false;

  if (_migrateGradientColorValues(externalComponent.container.values)) {
    migrated = true;
  }

  for (auto& [_, directDependency] : externalComponent.directDependencies) {
    if (_migrateExternalComponentFromGradientColor(directDependency)) {
      migrated = true;
    }
  }

  return migrated;
}

bool CompositionMigrationGradientColor::migrateGradientColorToFloat(
    const std::shared_ptr<Composition>& composition) {
  bool migrated = false;

  if (migrationVisitEveryPatch(composition, [](Patch& patch) -> bool {
        bool patchMigrated = false;
        const bool isJSON = _isJSONPatch(patch);

        if (_migrateGradientColorPorts(patch.inputs, isJSON)) {
          patchMigrated = true;
        }

        if (_migrateGradientColorPorts(patch.outputs, isJSON)) {
          patchMigrated = true;
        }

        return patchMigrated;
      })) {
    migrated = true;
  }

  {
    DValueMap rootValues = composition->values();
    if (_migrateGradientColorValues(rootValues)) {
      composition->setValues(std::move(rootValues));
      migrated = true;
    }
  }

  {
    bool migratedDocumentComponents = false;
    auto documentComponents = composition->documentComponents();
    for (auto& [_, componentAndValues] : documentComponents) {
      if (_migrateGradientColorValues(componentAndValues.values)) {
        migratedDocumentComponents = true;
      }
    }

    if (migratedDocumentComponents) {
      composition->setDocumentComponents(std::move(documentComponents));
      migrated = true;
    }
  }

  {
    bool migratedExternalComponents = false;
    auto externalComponents = composition->externalComponents();
    for (auto& [_, externalComponent] : externalComponents) {
      if (_migrateExternalComponentFromGradientColor(externalComponent)) {
        migratedExternalComponents = true;
      }
    }

    if (migratedExternalComponents) {
      composition->setExternalComponents(std::move(externalComponents));
      migrated = true;
    }
  }

  return migrated;
}

#pragma mark - FloatVec4 to GradientColor type migration
static GradientColor _gradientColorFromFloatVec4(const FloatVec4& fv) {
  return GradientColor(Color{fv.x, fv.y, fv.z, fv.w});
}

static bool _migrateTextAttributeColors(TextAttribute& attr) {
  bool migrated = false;

  if (!attr.foregroundColor.has_value() &&
      attr.foregroundColorLegacy.has_value()) {
    attr.foregroundColor =
        _gradientColorFromFloatVec4(*attr.foregroundColorLegacy);
    attr.foregroundColorLegacy = std::nullopt;
    migrated = true;
  }

  if (!attr.backgroundColor.has_value() &&
      attr.backgroundColorLegacy.has_value()) {
    attr.backgroundColor =
        _gradientColorFromFloatVec4(*attr.backgroundColorLegacy);
    attr.backgroundColorLegacy = std::nullopt;
    migrated = true;
  }

  if (!attr.strokeColor.has_value() && attr.strokeColorLegacy.has_value()) {
    attr.strokeColor = _gradientColorFromFloatVec4(*attr.strokeColorLegacy);
    attr.strokeColorLegacy = std::nullopt;
    migrated = true;
  }

  return migrated;
}

static bool _migrateTextAttributesColors(TextAttributes& attrs) {
  bool migrated = false;
  for (auto& attr : attrs.attributes) {
    if (_migrateTextAttributeColors(attr)) {
      migrated = true;
    }
  }
  return migrated;
}

static Value _migrateValueToGradientColor(const Value& value) {
  if (value.type() == Type::COLOR) {
    return value;
  }

  if (value.type() == Type::VEC4) {
    const FloatVec4 color = static_cast<FloatVec4>(value);
    return Value(GradientColor(Color{color.x, color.y, color.z, color.w}));
  }

  return Value(GradientColor());
}

static bool _isColorPort(const Port& port) {
  if (port.typeInfo.type != Type::VEC4) {
    return false;
  }

  if (port.typeInfo.subtype == to_underlying(SubtypeFloat::Color)) {
    return true;
  }

  // If the subtype isn't Color, check the port's tag. The tag's canonical
  // type from the layer port registry tells us if this is a color port.
  if (port.tag != IDInvalid) {
    const auto tagTypeInfo =
        typeInfoForLayerPort(static_cast<LayerPorts::LayerPortTag>(port.tag));
    return tagTypeInfo.type == Type::COLOR;
  }

  return false;
}

static bool _migratePortsToGradientColor(Array<Port>& ports, bool isJSON) {
  bool migrated = false;
  std::vector<Port> updatedPorts;
  updatedPorts.reserve(ports.size());

  for (const auto& port : ports) {
    if (_isColorPort(port)) {
      Port updatedPort = port;
      if (isJSON) {
        // For JSON/structure patches, convert to generic VEC4 to maintain
        // expectation of XYZW.
        updatedPort.typeInfo.subtype = to_underlying(SubtypeFloat::Generic);
      } else {
        updatedPort.typeInfo.type = Type::COLOR;
        updatedPort.typeInfo.subtype = 0;
        updatedPort.defaultValue =
            _migrateValueToGradientColor(port.defaultValue);
      }
      updatedPorts.push_back(std::move(updatedPort));
      migrated = true;
    } else {
      updatedPorts.push_back(port);
    }
  }

  if (migrated) {
    ports = Array<Port>(std::move(updatedPorts));
  }

  return migrated;
}

static bool _migratePatchToGradientColor(Patch& patch) {
  bool migrated = false;
  const bool isJSON = _isJSONPatch(patch);

  if (_migratePortsToGradientColor(patch.inputs, isJSON)) {
    migrated = true;
  }

  if (_migratePortsToGradientColor(patch.outputs, isJSON)) {
    migrated = true;
  }

  return migrated;
}

// recursively iterate through a patch and its subpatches to find port with
// portID
static const Port* _findPortById(const Patch& patch, ID portId) {
  for (const auto& port : patch.inputs) {
    if (port.identifier == portId) {
      return &port;
    }
  }

  for (const auto& port : patch.outputs) {
    if (port.identifier == portId) {
      return &port;
    }
  }

  for (const auto& subpatch : patch.subpatches) {
    if (const Port* found = _findPortById(subpatch, portId)) {
      return found;
    }
  }

  return nullptr;
}

// migrate values by checking if their port is now Type::COLOR
// also migrates text attribute values that are legacy color type
static bool _migrateValuesToGradientColor(
    folly::F14FastMap<ID, Value>& values,
    const Patch& patch) {
  bool migrated = false;

  for (auto& [portId, value] : values) {
    // migrate text attribute values with legacy color fields
    if (value.type() == Type::TEXT_ATTRIBUTES) {
      auto attrs = static_cast<TextAttributes>(value);
      if (_migrateTextAttributesColors(attrs)) {
        value = Value(std::move(attrs));
        migrated = true;
      }
      continue;
    }

    const Port* port = _findPortById(patch, portId);
    // if stored value is still Vec4, but port has been updated to new color
    // type, we migrate the custom value.
    if (value.type() == Type::VEC4) {
      if (port && port->typeInfo.type == Type::COLOR) {
        value = _migrateValueToGradientColor(value);
        migrated = true;
      }
    }
  }

  return migrated;
}

static bool _migrateExternalComponentToGradientColor(
    ExternalComponent& externalComponent) {
  bool migrated = false;

  // migrate container patch ports and default values
  if (_migratePatchToGradientColor(externalComponent.container.patch)) {
    migrated = true;
  }

  // migrate custom values for component
  if (_migrateValuesToGradientColor(
          externalComponent.container.values,
          externalComponent.container.patch)) {
    migrated = true;
  }

  // recursively migrate the component's directDependencies
  for (auto& [_, directDependency] : externalComponent.directDependencies) {
    if (_migrateExternalComponentToGradientColor(directDependency)) {
      migrated = true;
    }
  }

  return migrated;
}

bool CompositionMigrationGradientColor::migrateToGradientColor(
    const std::shared_ptr<Composition>& composition) {
  bool migrated = false;

  // first migrate all patches and their default values in the composition.
  if (migrationVisitEveryPatch(composition, _migratePatchToGradientColor)) {
    migrated = true;
  }

  // migrationVisitEveryPatch only visits subpatches inside each container,
  // but does not call the callback on the root patch itself. We need to
  // explicitly migrate the root patch's own ports so that
  // when a library file's root patch is used as the container for an
  // external component, its ports are also properly migrated.
  {
    Patch rootPatchCopy = *(composition->rootPatch());
    if (_migratePatchToGradientColor(rootPatchCopy)) {
      composition->setRootPatch(std::move(rootPatchCopy));
      migrated = true;
    }
  }

  // migrate document components
  {
    bool migratedDocumentComponents = false;
    auto documentComponents = composition->documentComponents();
    for (auto& [_, componentAndValues] : documentComponents) {
      if (_migratePatchToGradientColor(componentAndValues.patch)) {
        migratedDocumentComponents = true;
      }

      const Patch& patch = componentAndValues.patch;
      for (auto& [portId, value] : componentAndValues.values) {
        if (value.type() == Type::VEC4) {
          const Port* port = _findPortById(patch, portId);
          if (port && port->typeInfo.type == Type::COLOR) {
            value = _migrateValueToGradientColor(value);
            migratedDocumentComponents = true;
          }
        }
      }
    }

    if (migratedDocumentComponents) {
      composition->setDocumentComponents(std::move(documentComponents));
      migrated = true;
    }
  }

  // migrate external components and their direct dependencies
  {
    bool migratedExternalComponents = false;
    auto externalComponents = composition->externalComponents();
    for (auto& [_, externalComponent] : externalComponents) {
      if (_migrateExternalComponentToGradientColor(externalComponent)) {
        migratedExternalComponents = true;
      }
    }

    if (migratedExternalComponents) {
      composition->setExternalComponents(std::move(externalComponents));
      migrated = true;
    }
  }

  // migrate root values
  auto rootValues = composition->values();
  const auto& rootPatch = *composition->rootPatch();

  if (_migrateValuesToGradientColor(rootValues, rootPatch)) {
    composition->setValues(std::move(rootValues));
    migrated = true;
  }

  return migrated;
}

} // namespace diamond::engine
