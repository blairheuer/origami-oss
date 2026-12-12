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

#import "Port.h"

#import <DEReportObjC/DEReportObjC.h>
#import <EditorLib/DEPortValuesManager.h>
#import <EditorLib/DEResourceManager.h>
#import <EngineTypeAdapter/objc_interop.h>
#import <Model/DEConnectionModel.h>
#import <Model/DEPatchGraph.h>
#import <Model/DEPatchModel+Utils.h>
#import <Model/DEPortEditorData.h>
#import <Model/DEPortModel+Classifications.h>
#import <Model/DETypeInfo.h>
#import <Model/DEValue.h>
#import <Model/DEValueType.h>
#import <Model/DIdentifierMutableDictionary.h>
#import <Utils/NSArray+DAdditions.h>
#import <diamond/foundation/layer_ports.h>
#import <diamond/foundation/types.h>
#import <diamond/foundation/unstructured.h>
#import <diamond/jscore/jsi_engine_interop.h>

#import "Component.h"
#import "Composition.h"
#import "Connection.h"
#import "HostTypes.h"
#import "PatchInstance.h"

namespace diamond::editor::scripting {
using namespace facebook::jsi;
using namespace facebook::hermes;

Value Port::getName(Runtime &rt)
{
  return String::createFromUtf8(rt, diamond::fromNSString(port_.name));
}

Value Port::getTag(Runtime &rt)
{
  return {static_cast<int>(port_.tag)};
}

Value Port::getTagName(Runtime &rt)
{
  auto tag = static_cast<engine::LayerPorts::LayerPortTag>(port_.tag);
  if (diamond::engine::layerPortIsCustomTag(tag)) {
    return String::createFromUtf8(rt, "Custom");
  }
  diamond::engine::LayerPortInfo info = diamond::engine::infoForLayerPort(tag);
  return String::createFromUtf8(rt, info.displayName);
}

Value Port::getValue(Runtime &rt)
{
  if (!isInput_) {
    JSError(rt, "Output values are computed. Their values can't be read via scripting");
  }
  std::shared_ptr<Composition> composition = nullptr;
  auto strongPatchInstance = patchInstance_.lock();
  if (strongPatchInstance) {
    if (auto strongComponent = strongPatchInstance->container().lock()) {
      composition = strongComponent->composition().lock();
    }
  } else {
    // For "Component" Ports this is undefined.
    return Value::undefined();
  }
  if (composition == nullptr) {
    throw JSError(rt, "Unexpected error, unable to fetch value.");
  }

  DEValue *value;
  // First check if we have set the values previously and we haven't committed the changes yet.
  value = strongPatchInstance->getValue(port_.identifier);
  if (!value) {
    value = [composition->portValuesManager() readValueForPort:port_ ofPatch:strongPatchInstance->patchInstance()];
  }

  if (value == nil) {
    return Value::null();
  }

  switch (port_.typeInfo.type) {
    case engine::Type::FLOAT:
    case engine::Type::INTEGER:
    case engine::Type::DIMENSION:
    case engine::Type::SPACING:
      return {value.floatValue};
    case engine::Type::SPACING_VEC2:
    case engine::Type::VEC2: {
      const auto vecVal = value.floatVec2Value;
      auto vecObject = std::make_shared<Vector>(vecVal.x, vecVal.y);
      return Object::createFromHostObject(rt, vecObject);
    }
    case engine::Type::VEC3: {
      const auto vecVal = value.floatVec3Value;
      auto vecObject = std::make_shared<Vector>(vecVal.x, vecVal.y, vecVal.z);
      return Object::createFromHostObject(rt, vecObject);
    }
    case engine::Type::VEC4: {
      const auto vecVal = value.floatVec4Value;
      auto vecObject = std::make_shared<Vector>(vecVal.x, vecVal.y, vecVal.z, vecVal.z);
      return Object::createFromHostObject(rt, vecObject);
    }
    case engine::Type::BOOLEAN:
      return {value.boolValue};
    case engine::Type::IMAGE:
    case engine::Type::VIDEO:
    case engine::Type::SOUND:
    case engine::Type::SCRIPT:
    case engine::Type::KEYFRAMES:
    case engine::Type::LOTTIE_ANIMATION:
    case engine::Type::MODEL_3D:
    case engine::Type::DATAFILE: {
      auto resource = [composition->resourceManager() resourceInfoForOpaque:value.opaqueValue];
      if (resource) {
        auto resObj = std::make_shared<Resource>(resource);
        return Object::createFromHostObject(rt, resObj);
      } else {
        return Value::null();
      }
    }
    case engine::Type::STRING:
      return String::createFromUtf8(rt, diamond::fromNSString(value.stringValue));
    case engine::Type::DIMENSION_VEC2: {
      const auto vecVal = value.dimensionVec2Value;
      auto resObj = std::make_shared<Size>(vecVal.x, vecVal.y);
      return Object::createFromHostObject(rt, resObj);
    }
    case engine::Type::UNSTRUCTURED: {
      std::string err;
      auto jsValue =
        diamond::js::engineValueToJSIValue(value.engineValue, diamond::engine::Type::UNSTRUCTURED, rt, NULL, err);
      if (!err.empty()) {
        return Value::null();
      }
      return jsValue;
    }
    case engine::Type::PATH:
    case engine::Type::TEXT_ATTRIBUTES:
    case engine::Type::PHOTO_LIBRARY_ASSET:
    case engine::Type::PATCH_INDEX_PATH:
    case engine::Type::SPARK_EFFECT:
    case engine::Type::LAYER_EFFECTS:
    case engine::Type::RAW_DATA: // TODO: @catdematos
    case engine::Type::COLOR: {
      auto origamiType = std::make_shared<OrigamiType>(value);
      return Object::createFromHostObject(rt, origamiType);
    }
    default:
      DE_SWITCH_UNEXPECTED_VALUE_REPORT_AND_ABORT(engine::Type, port_.typeInfo.type);
  }
}

Value Port::getType(Runtime &rt)
{
  auto typeStr = NSStringFromDEValueType(port_.typeInfo.type, port_.typeInfo.subtype);
  return String::createFromUtf8(rt, diamond::fromNSString(typeStr));
}

Value Port::getAbout(Runtime &rt)
{
  return String::createFromUtf8(rt, diamond::fromNSString(port_.editorData.about));
}

Value Port::getCategory(Runtime &rt)
{
  return String::createFromUtf8(rt, diamond::fromNSString(port_.editorData.category));
}

Value Port::getEnumOptions(Runtime &rt)
{
  if (port_.isEnum) {
    auto options = port_.editorData.enumOptions;
    auto array = Array(rt, options.count);
    for (NSInteger i = 0; i < options.count; i++) {
      NSString *option = options[i];
      array.setValueAtIndex(rt, i, String::createFromUtf8(rt, diamond::fromNSString(option)));
    }
    return {rt, array};
  }
  return Value::undefined();
}

Value Port::getHasConnection(Runtime &rt)
{
  std::shared_ptr<Component> component = nullptr;
  auto strongPatchInstance = patchInstance_.lock();
  if (strongPatchInstance) {
    component = strongPatchInstance->container().lock();
  } else {
    // For "Component" Ports this is undefined.
    return Value::undefined();
  }
  if (component == nullptr) {
    throw JSError(rt, "Unexpected error, unable to fetch if port has a connection.");
  }
  if (isInput_) {
    auto connection = [component->container().patchGraph findConnectionToInputPort:port_.identifier];
    return {connection != nil};
  } else {
    auto connections = [component->container().patchGraph findConnectionsFromOutputPort:port_.identifier];
    return {connections.count > 0};
  }
}

Value Port::getIncomingConnections(Runtime &rt)
{
  if (!isInput_) {
    throw JSError(rt, "incomingConnections property is only available on input ports.");
  }

  std::shared_ptr<Component> component = nullptr;
  auto strongPatchInstance = patchInstance_.lock();
  if (strongPatchInstance) {
    component = strongPatchInstance->container().lock();
  } else {
    // For "Component" Ports this is undefined.
    return Value::undefined();
  }
  if (component == nullptr) {
    throw JSError(rt, "Unexpected error, unable to fetch if port has a connection.");
  }

  auto connection = [component->container().patchGraph findConnectionToInputPort:port_.identifier];
  if (connection) {
    std::weak_ptr<Component> wkComponent(component);

    // If the from patch, doesn't exist, this means that our connection has a Hidden Vec Patch In between.
    if (nullptr == component->getPatchForId(connection.fromPatch)) {
      auto hiddenVecPatch = [component->container().patchGraph findPatchWithIdentifier:connection.fromPatch];
      NSMutableArray<DEConnectionModel *> *connections = [NSMutableArray array];
      for (DEPortModel *port in hiddenVecPatch.inputs) {
        auto conn = [component->container().patchGraph findConnectionToInputPort:port.identifier];
        if (conn) {
          [connections addObject:conn];
        }
      }

      auto array = Array(rt, connections.count);
      for (NSInteger i = 0; i < connections.count; i++) {
        auto conn = connections[i];
        auto hostConnectionObj = std::make_shared<Connection>(conn.fromPort, conn.fromPatch, wkComponent);
        array.setValueAtIndex(rt, i, Object::createFromHostObject(rt, hostConnectionObj));
      }
      return {rt, array};
    } else {
      auto array = Array(rt, 1);
      auto hostConnectionObj = std::make_shared<Connection>(connection.fromPort, connection.fromPatch, wkComponent);
      array.setValueAtIndex(rt, 0, Object::createFromHostObject(rt, hostConnectionObj));
      return {rt, array};
    }
  }
  // return empty array if no connection was found.
  auto array = Array(rt, 0);
  return {rt, array};
}

Value Port::getOutgoingConnections(Runtime &rt)
{
  if (isInput_) {
    throw JSError(rt, "outgoingConnections property is only available on output ports.");
  }

  std::shared_ptr<Component> component = nullptr;
  auto strongPatchInstance = patchInstance_.lock();
  if (strongPatchInstance) {
    component = strongPatchInstance->container().lock();
  } else {
    // For "Component" Ports this is undefined.
    return Value::undefined();
  }
  if (component == nullptr) {
    throw JSError(rt, "Unexpected error, unable to fetch if port has a connection.");
  }

  auto connections = [component->container().patchGraph findConnectionsFromOutputPort:port_.identifier];
  std::weak_ptr<Component> wkComponent(component);
  auto array = Array(rt, connections.count);
  for (NSInteger i = 0; i < connections.count; i++) {
    auto connection = connections[i];
    // If the from patch, doesn't exist, this means that our connection has a Hidden Vec Patch In between.
    if (nullptr == component->getPatchForId(connection.toPatch)) {
      auto hiddenVecPatch = [component->container().patchGraph findPatchWithIdentifier:connection.toPatch];
      auto hiddenConnections =
        [component->container().patchGraph findConnectionsFromOutputPort:hiddenVecPatch.outputs.firstObject.identifier];
      connection = hiddenConnections.firstObject;
    }
    if (!connection) {
      continue;
    }
    auto hostConnectionObj = std::make_shared<Connection>(connection.toPort, connection.toPatch, wkComponent);
    array.setValueAtIndex(rt, i, Object::createFromHostObject(rt, hostConnectionObj));
  }
  return {rt, array};
}

static DEValue *_Nullable _getVectorValue(Runtime &rt, const Value &value)
{
  if (!value.isObject()) {
    return nil;
  }

  auto obj = value.getObject(rt);
  if (!obj.isHostObject(rt)) {
    return nil;
  }

  auto hostObject = obj.asHostObject(rt);
  auto vecObject = std::dynamic_pointer_cast<Vector>(hostObject);
  if (!vecObject) {
    return nil;
  }

  return vecObject->asValue();
}

static DEValue *_Nullable _getSizeValue(Runtime &rt, const Value &value)
{
  if (!value.isObject()) {
    return nil;
  }

  auto obj = value.getObject(rt);
  if (!obj.isHostObject(rt)) {
    return nil;
  }

  if (auto val = _getVectorValue(rt, value)) {
    return val;
  }

  auto hostObject = obj.asHostObject(rt);
  auto sizeObject = std::dynamic_pointer_cast<Size>(hostObject);
  if (!sizeObject) {
    return nil;
  }

  return sizeObject->asValue();
}

static DEValue *_Nullable _getGenericValue(Runtime &rt, const Value &value)
{
  if (!value.isObject()) {
    return nil;
  }

  auto obj = value.getObject(rt);
  if (!obj.isHostObject(rt)) {
    return nil;
  }

  if (auto val = _getVectorValue(rt, value)) {
    return val;
  }

  auto hostObject = obj.asHostObject(rt);
  auto genericObject = std::dynamic_pointer_cast<OrigamiType>(hostObject);
  if (!genericObject) {
    return nil;
  }

  return genericObject->asValue();
}

static std::shared_ptr<Resource> _getResourceFromValue(Runtime &rt, const Value &value)
{
  if (!value.isObject()) {
    return nullptr;
  }

  auto obj = value.getObject(rt);
  if (!obj.isHostObject(rt)) {
    return nullptr;
  }

  auto hostObject = obj.asHostObject(rt);
  return std::dynamic_pointer_cast<Resource>(hostObject);
}

void Port::setValue(Runtime &rt, const Value &value)
{
  if (!isInput_) {
    throw JSError(rt, "You can't set a value on an output port.");
  }

  std::shared_ptr<Component> component = nullptr;
  auto strongPatchInstance = patchInstance_.lock();
  if (strongPatchInstance) {
    component = strongPatchInstance->container().lock();
  } else {
    throw JSError(rt, "You can't set a value on a 'Component' port.");
  }
  if (component == nullptr) {
    throw JSError(rt, "Unexpected error, unable to set value.");
  }

  if ([component->container().patchGraph findConnectionToInputPort:port_.identifier]) {
    throw JSError(rt, "You can't set a value on a port with a connection.");
  }

  DEValue *newValue;

  switch (port_.typeInfo.type) {
    case engine::Type::FLOAT:
    case engine::Type::INTEGER:
    case engine::Type::DIMENSION:
    case engine::Type::SPACING:
      if (!value.isNumber()) {
        throw JSError(rt, "Can't set a non-numeric value on a port with a number type.");
      }

      newValue = [DEValue valueWithFloat:value.asNumber()];
      break;
    case engine::Type::SPACING_VEC2:
    case engine::Type::VEC3:
    case engine::Type::VEC4:
    case engine::Type::VEC2: {
      newValue = _getVectorValue(rt, value);
      if (nil == newValue) {
        throw JSError(rt, "The expected value to be set needs to be a Vector type.");
      }
      break;
    }
    case engine::Type::BOOLEAN:
      if (value.isBool()) {
        newValue = [DEValue valueWithBool:value.asBool()];
      } else if (value.isNumber()) {
        newValue = [DEValue valueWithBool:value.asNumber()];
      } else {
        throw JSError(rt, "The expected value to be set needs to be a boolean type.");
      }
      break;
    case engine::Type::IMAGE:
    case engine::Type::VIDEO:
    case engine::Type::SOUND:
    case engine::Type::SCRIPT:
    case engine::Type::KEYFRAMES:
    case engine::Type::LOTTIE_ANIMATION:
    case engine::Type::DATAFILE:
    case engine::Type::MODEL_3D: {
      auto resource = _getResourceFromValue(rt, value);
      if (!resource) {
        throw JSError(rt, "The expected value to be set needs to be a resource type.");
      }

      // If the resource is prospective, we still need to "load" it into the resource manager and engine.
      if (auto prospective = resource->asProspectiveResource()) {
        std::shared_ptr<Composition> composition = nullptr;
        if (auto strongComponent = strongPatchInstance->container().lock()) {
          composition = strongComponent->composition().lock();
        }

        if (composition == nullptr) {
          throw JSError(rt, "Unexpected error, unable to upload resource.");
        }
        composition->addProspectiveResource(resource);
      }

      newValue = resource->asValue();
      break;
    }
    case engine::Type::STRING: {
      if (!value.isString()) {
        throw JSError(rt, "The expected value to be set needs to be a string type.");
      }
      auto strVal = value.getString(rt).utf8(rt);
      newValue = [DEValue valueWithString:toNSString(strVal)];
      break;
    }
    case engine::Type::DIMENSION_VEC2: {
      newValue = _getSizeValue(rt, value);
      if (nil == newValue) {
        throw JSError(rt, "The expected value to be set needs to be a Size type.");
      }
      break;
    }
    case engine::Type::UNSTRUCTURED: {
      newValue = [DEValue valueWithEngineValue:diamond::js::jsiValueToUnstructured(value, rt)];
      break;
    }
    case engine::Type::PATH:
    case engine::Type::TEXT_ATTRIBUTES:
    case engine::Type::PHOTO_LIBRARY_ASSET:
    case engine::Type::PATCH_INDEX_PATH:
    case engine::Type::SPARK_EFFECT:
    case engine::Type::RAW_DATA: // TODO: @catdematos
    case engine::Type::LAYER_EFFECTS:
    case engine::Type::COLOR: {
      newValue = _getGenericValue(rt, value);
      break;
    }
    default:
      DE_SWITCH_UNEXPECTED_VALUE_REPORT(engine::Type, port_.typeInfo.type);
      break;
  }

  strongPatchInstance->setValue(port_.identifier, newValue);
}
} // namespace diamond::editor::scripting
