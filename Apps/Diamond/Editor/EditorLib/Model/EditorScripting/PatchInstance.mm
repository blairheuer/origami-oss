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

#import "PatchInstance.h"

#import <EditorLib/DEInsertionModel+Mutations.h>
#import <EngineTypeAdapter/objc_interop.h>
#import <EngineTypeAdapter/unstructuredToObjc.h>
#import <Model/DEPatchEditorData+Mutations.h>
#import <Model/DEPatchGraph.h>
#import <Model/DEPatchModel.h>
#import <Model/DEPatchModel+Classifications.h>
#import <Model/DEPatchModel+Mutations.h>
#import <Model/DEPatchModel+Search.h>
#import <Model/DEPatchModel+Utils.h>
#import <Model/DEPortModel+Classifications.h>
#import <Model/DEResourceInfo.h>
#import <Model/DEValue.h>
#import <Utils/NSArray+DAdditions.h>
#import <diamond/jscore/jsi_engine_interop.h>

#import "Component.h"
#import "HostTypes.h"
#import "Port.h"

namespace diamond::editor::scripting {
using namespace facebook::jsi;
using namespace facebook::hermes;

static NSArray<DEPortModel *> *_findPortsWithCaseInsensitiveAndStrippedWhitespaces(NSArray<DEPortModel *> *ports,
                                                                                   const std::string &name)
{
  NSString *strName = diamond::toNSString(name);
  strName = [[strName stringByReplacingOccurrencesOfString:@" " withString:@""] lowercaseString];
  return [ports objectsPassingTest:^BOOL(DEPortModel *obj, NSUInteger idx, BOOL *stop) {
    // Add an underscore for the port properties.
    NSString *portName = [@"_"
      stringByAppendingString:[[obj.name stringByReplacingOccurrencesOfString:@" " withString:@""] lowercaseString]];
    return ([portName isEqualToString:strName]);
  }];
}

Value PatchInstance::get(Runtime &rt, const PropNameID &propName)
{
  auto name = propName.utf8(rt);

  // If we have a getter configured, then just run the default (base) implementation
  if (hasGetterForProperty(name)) {
    return JSIFunctionalClass::get(rt, propName);
  } else {
    // Otherwise let's try to figure out a property out of its ports.
    auto foundPorts = _findPortsWithCaseInsensitiveAndStrippedWhitespaces(
      [instance_.visibleInputs arrayByAddingObjectsFromArray:instance_.visibleOutputs], name);

    if (foundPorts.count > 1) {
      throw JSError(rt, "Could not disambiguate ports by name. You need to access them by index or tag");
    }

    if (foundPorts.count == 1) {
      auto inputIdx = [instance_.visibleInputs indexOfObjectIdenticalTo:foundPorts.firstObject];
      auto newHostObject = std::make_shared<Port>(foundPorts.firstObject, weak_from_this(), inputIdx != NSNotFound);
      return Object::createFromHostObject(rt, newHostObject);
    }
  }

  return Value::undefined();
}

#pragma mark - Getters

Value PatchInstance::getName(Runtime &rt)
{
  if (name_.has_value()) {
    return String::createFromUtf8(rt, name_.value());
  }
  return String::createFromUtf8(rt, diamond::fromNSString(instance_.name));
}

Value PatchInstance::getClassId(Runtime &rt)
{
  return String::createFromUtf8(rt, diamond::fromNSString(instance_.prototype));
}

Value PatchInstance::getInputs(Runtime &rt)
{
  auto inputs = instance_.visibleInputs;
  auto array = Array(rt, inputs.count);
  for (NSInteger i = 0; i < inputs.count; i++) {
    DEPortModel *port = inputs[i];
    auto newHostObject = std::make_shared<Port>(port, weak_from_this(), true);
    array.setValueAtIndex(rt, i, Object::createFromHostObject(rt, newHostObject));
  }
  return {rt, array};
}

Value PatchInstance::getOutputs(Runtime &rt)
{
  auto outputs = instance_.isLayerBinding ? instance_.outputs : instance_.visibleOutputs;
  auto array = Array(rt, outputs.count);
  for (NSInteger i = 0; i < outputs.count; i++) {
    DEPortModel *port = outputs[i];
    auto newHostObject = std::make_shared<Port>(port, weak_from_this(), false);
    array.setValueAtIndex(rt, i, Object::createFromHostObject(rt, newHostObject));
  }
  return {rt, array};
}

Value PatchInstance::getisLayer(Runtime &rt)
{
  return {layerHierarchy_ != nil};
}

Value PatchInstance::getInputByTag(Runtime &rt)
{
  return Function::createFromHostFunction(
    rt,
    PropNameID::forAscii(rt, "inputByTag"),
    1,
    [this](Runtime &rt, const Value &thisVal, const Value *args, size_t count) {
      if (count != 1) {
        throw JSError(rt, "needs parameter for searching port by tag");
      }

      if (!args[0].isNumber()) {
        throw JSError(rt, "tag parameter must be numeric");
      }

      auto tag = args[0].getNumber();

      DEPortModel *port = [instance_.visibleInputs
        de_firstObjectPassingTest:^BOOL(DEPortModel *_Nonnull obj, NSUInteger idx, BOOL *_Nonnull stop) {
          return (obj.tag == tag);
        }];
      if (port) {
        auto newHostObject = std::make_shared<Port>(port, weak_from_this(), true);
        return Value(rt, Object::createFromHostObject(rt, newHostObject));
      }
      return Value::null();
    });
}

Value PatchInstance::getSubLayers(Runtime &rt)
{
  if (layerHierarchy_ == nil) {
    throw JSError(rt, "sublayers property is only available on layers");
  }
  if (auto strongContainer = weakContainer_.lock()) {
    return strongContainer->getSublayersForLayer(rt, layerHierarchy_);
  } else {
    throw JSError(rt, "Unexpected error, unable to fetch sublayers.");
  }
}

Value PatchInstance::getGraphPosition(Runtime &rt)
{
  if (layerHierarchy_) {
    // TODO: Unsure if it's better to throw an exception or be more lenient here.
    return Value::undefined();
  }
  if (graphPosition_.has_value()) {
    auto graphPosition = graphPosition_.value();
    auto vecObject = std::make_shared<Vector>(graphPosition.x, graphPosition.y);
    return Object::createFromHostObject(rt, vecObject);
  }
  auto graphPosition = instance_.editorData.position;
  auto vecObject = std::make_shared<Vector>(graphPosition.x, graphPosition.y);
  return Object::createFromHostObject(rt, vecObject);
}

Value PatchInstance::getLockedLayer(Runtime &rt)
{
  if (layerHierarchy_ == nil) {
    // TODO: Unsure if it's better to throw an exception or be more lenient here.
    return Value::undefined();
  }
  if (lockedLayer_.has_value()) {
    return {lockedLayer_.value()};
  }
  auto strongContainer = weakContainer_.lock();
  if (strongContainer == nullptr) {
    throw JSError(rt, "Unexpected error, could not fetch locked layer data.");
  }
  return
  {
    static_cast<bool>([strongContainer->container().editorData.lockedLayers containsObject:@(instance_.identifier)])
  };
}

Value PatchInstance::getExpandedGroup(Runtime &rt)
{
  if (layerHierarchy_ == nil) {
    // TODO: Unsure if it's better to throw an exception or be more lenient here.
    return Value::undefined();
  }
  if (expandedGroup_.has_value()) {
    return {expandedGroup_.value()};
  }

  auto strongContainer = weakContainer_.lock();
  if (strongContainer == nullptr) {
    throw JSError(rt, "Unexpected error, could not fetch expanded group data.");
  }
  return
  {
    static_cast<bool>(
      [strongContainer->container().editorData.expandedLayerGroups containsObject:@(instance_.identifier)])
  };
}

Value PatchInstance::getIsMask(Runtime &rt)
{
  if (layerHierarchy_ == nil) {
    // TODO: Unsure if it's better to throw an exception or be more lenient here.
    return Value::undefined();
  }
  return {isMask_};
}

Value PatchInstance::getMetadata(Runtime &rt)
{
  auto strongContainer = weakContainer_.lock();
  if (strongContainer == nullptr) {
    throw JSError(rt, "Unexpected error, could not fetch metadata.");
  }

  std::string err;
  if (metadata_.has_value()) {
    return diamond::js::engineValueToJSIValue(
      diamond::engine::Value(metadata_.value()), diamond::engine::Type::UNSTRUCTURED, rt, NULL, err);
  }

  if (!strongContainer->container().editorData.scriptingMetadata) {
    return Value::null();
  }

  auto unstructured =
    diamond::engine::unstructuredFromObject(strongContainer->container().editorData.scriptingMetadata);
  return diamond::js::engineValueToJSIValue(
    diamond::engine::Value(unstructured), diamond::engine::Type::UNSTRUCTURED, rt, NULL, err);
}

#pragma mark - Setters

void PatchInstance::setName(Runtime &rt, const Value &value)
{
  if (value.isString()) {
    name_ = value.getString(rt).utf8(rt);
  } else {
    throw JSError(rt, "Patch name must be a string");
  }
}

void PatchInstance::setGraphPosition(Runtime &rt, const Value &value)
{
  if (layerHierarchy_) {
    // TODO: Unsure if it's better to throw an exception or be more lenient here.
    return;
  }

  if (!value.isObject()) {
    return;
  }

  auto obj = value.getObject(rt);
  if (!obj.isHostObject(rt)) {
    return;
  }

  auto hostObject = obj.asHostObject(rt);
  auto vecObject = std::dynamic_pointer_cast<Vector>(hostObject);
  if (!vecObject) {
    return;
  }
  auto vecValue = vecObject->asValue();
  graphPosition_ = vecValue.floatVec2Value;
}

void PatchInstance::setLockedLayer(Runtime &rt, const Value &value)
{
  if (!layerHierarchy_) {
    return;
  }
  if (!value.isBool()) {
    return;
  }
  lockedLayer_ = value.asBool();
}

void PatchInstance::setExpandedGroup(Runtime &rt, const Value &value)
{
  if (!layerHierarchy_) {
    return;
  }
  if (!value.isBool()) {
    return;
  }
  expandedGroup_ = value.asBool();
}

void PatchInstance::setMetadata(Runtime &rt, const Value &value)
{
  metadata_ = diamond::js::jsiValueToUnstructured(value, rt);
}

bool PatchInstance::hasPendingChanges() const
{
  return name_.has_value() || graphPosition_.has_value() || lockedLayer_.has_value() || expandedGroup_.has_value() ||
    metadata_.has_value() || (values_.count > 0);
}

DEComponentAndValues *PatchInstance::updatedContainerWithChanges(DEComponentAndValues *initialContainer) const
{
  DEComponent *currentContainer = initialContainer.component;
  [values_ addEntriesFrom:initialContainer.staticValues];
  DIdentifierMutableDictionary<DEResourceInfo *> *resources =
    [DIdentifierMutableDictionary mutableCopyOf:initialContainer.resources];

  if (expandedGroup_.has_value()) {
    DEPatchEditorData *oldEditorData = currentContainer.editorData;

    NSMutableSet<NSNumber *> *exandedLayerGroups = [oldEditorData.expandedLayerGroups mutableCopy];

    if (expandedGroup_.value()) {
      [exandedLayerGroups addObject:@(instance_.identifier)];
    } else {
      [exandedLayerGroups removeObject:@(instance_.identifier)];
    }

    DEPatchEditorData *newEditorData = [oldEditorData withExpandedLayerGroups:exandedLayerGroups];
    currentContainer = [currentContainer modelByApplyingEditorData:newEditorData];
  }

  if (lockedLayer_.has_value()) {
    DEPatchEditorData *oldEditorData = currentContainer.editorData;
    NSMutableSet<NSNumber *> *lockedLayers = [oldEditorData.lockedLayers mutableCopy];

    if (lockedLayer_.value()) {
      [lockedLayers addObject:@(instance_.identifier)];
    } else {
      [lockedLayers removeObject:@(instance_.identifier)];
    }

    DEPatchEditorData *newEditorData = [oldEditorData withLockedLayers:lockedLayers];
    currentContainer = [currentContainer modelByApplyingEditorData:newEditorData];
  }

  if (name_.has_value()) {
    DEInsertionModel *model = [DEInsertionModel modelWithPatch:currentContainer];
    model = [model setName:toNSString(name_.value()) forPatch:instance_.identifier];
    currentContainer = model.patch;
  }

  if (graphPosition_.has_value()) {
    const auto identifier = instance_.identifier;
    const CGPoint updatedPosition = {graphPosition_.value().x, graphPosition_.value().y};
    currentContainer =
      [currentContainer modelWithSubpatches:[currentContainer.patchGraph.patches map:^id(DEPatchInstance *patch) {
                          if (patch.identifier == identifier) {
                            return [patch modelWithPosition:updatedPosition];
                          }
                          return patch;
                        }]];
  }

  if (metadata_.has_value()) {
    NSDictionary<NSString *, id> *metadata = diamond::engine::objectFromUnstructured(metadata_.value());
    DEPatchEditorData *newEditorData = [currentContainer.editorData withScriptingMetadata:metadata];
    currentContainer = [currentContainer modelByApplyingEditorData:newEditorData];
  }

  return [[DEComponentAndValues alloc] initWithMain:currentContainer
                                       staticValues:values_.immutableCopy
                                          resources:resources.immutableCopy];
}

void PatchInstance::setValue(DEIdentifier identifier, DEValue *_Nullable value)
{
  [values_ setObject:value forIdentifier:identifier];
}

DEValue *_Nullable PatchInstance::getValue(DEIdentifier identifier)
{
  return values_[identifier];
}

std::string PatchInstance::jsClassName() const
{
  return layerHierarchy_ ? "LayerInstance" : "PatchInstance";
}

std::weak_ptr<Component> PatchInstance::container() const
{
  return weakContainer_;
}

DEPatchInstance *PatchInstance::patchInstance() const
{
  return instance_;
}
} // namespace diamond::editor::scripting
