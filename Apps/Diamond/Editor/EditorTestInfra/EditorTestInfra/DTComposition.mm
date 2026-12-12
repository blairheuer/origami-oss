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

#import "DTComposition.h"

#import <algorithm>

#import <ComponentLibraryModel/DESystemInfoModel.h>
#import <ComponentLibraryModel/DESystemSemanticVersionModel.h>
#import <DEDevice/DEDeviceInfo.h>
#import <DEReportObjC/DEReportObjC.h>
#import <EditorLib/DEPatchLibrary.h>
#import <EditorLib/DEPatchLibraryMain.h>
#import <EngineTypeAdapter/objc_collections_interop.h>
#import <EngineTypeAdapter/objc_interop.h>
#import <EngineTypeAdapter/textAttributesFromJSON.h>
#import <Model/DComponentReference+Utils.h>
#import <Model/DEBuiltinInstance+Creation.h>
#import <Model/DECanvasEditorData.h>
#import <Model/DEComponentAndValues+Utils.h>
#import <Model/DEComposition.h>
#import <Model/DEConnectionModel+Utils.h>
#import <Model/DELayer+Mutations.h>
#import <Model/DELayer+Utils.h>
#import <Model/DELayerHierarchy.h>
#import <Model/DEModelUpgradeUtils.h>
#import <Model/DEModelWireModel.h>
#import <Model/DEPatchAndValuesModel.h>
#import <Model/DEPatchEditorData+Mutations.h>
#import <Model/DEPatchEditorData+Utils.h>
#import <Model/DEPatchModel+Classifications.h>
#import <Model/DEPatchModel+Mutations.h>
#import <Model/DEPatchModel+Search.h>
#import <Model/DEPatchModel+UnsafeMutations.h>
#import <Model/DEPatchModel+Utils.h>
#import <Model/DEPortEditorData.h>
#import <Model/DEPortModel.h>
#import <Model/DEPortModel+Mutations.h>
#import <Model/DEPortModelArraySearch.h>
#import <Model/DETypeInfo+Factories.h>
#import <Model/DEValue+DefaultValue.h>
#import <Model/DEValue+WireDefs.h>
#import <Model/DEValueType.h>
#import <Model/DEVirtualPortSyncer.h>
#import <Model/DEWirelessBroadcastState.h>
#import <DiamondPreferences/DEPreferences.h>
#import <Renderer/DREditingLayerInfo.h>
#import <Utils/DDefines.h>
#import <Utils/DESafeAccess.h>
#import <Utils/DPair.h>
#import <Utils/NSArray+DAdditions.h>
#import <Utils/NSDictionary+DAdditions.h>
#import <Utils/NSEnumerator+DAdditions.h>
#include <boost/random/mersenne_twister.hpp>
#include <boost/uuid/uuid.hpp>
#include <boost/uuid/uuid_generators.hpp>
#include <boost/uuid/uuid_io.hpp>
#import <diamond/foundation/layer_defaults.h>
#import <folly/MapUtil.h>

#import "DEPatchTestInterface.h"
#import "DEPortModelArraySearchTest.h"
#import "DEValue+TestUtils.h"
#import "DTUtils.h"

using namespace diamond::engine;

#pragma mark - Private Classes/Structs

class _DTHiddenVecPatch : public DTPatch {
public:
  _DTHiddenVecPatch(const Type type, ID identifier = IDInvalid)
    : DTPatch(identifier)
    , type_(type) { };

  [[nodiscard]] const Type type() const
  {
    return type_;
  };

  [[nodiscard]] NSString *prototype() const override
  {
    D_NON_EXHAUSTIVE_SWITCH_BEGIN
    switch (type_) {
      case Type::VEC2:
        return DEPatchPrototypePoint;
      case Type::VEC3:
        return DEPatchPrototypePoint3D;
      case Type::VEC4:
        return DEPatchPrototypeVec4;
      case Type::DIMENSION_VEC2:
        return DEPatchPrototypePoint;
      case Type::SPACING_VEC2:
        return DEPatchPrototypeSpacing;

      default:
        return nil; // Not allowed
    }
    D_NON_EXHAUSTIVE_SWITCH_END
  }

  [[nodiscard]] const ID outputPortTag() const
  {
    D_NON_EXHAUSTIVE_SWITCH_BEGIN
    switch (type_) {
      case Type::VEC2:
        return 3;
      case Type::VEC3:
        return 4;
      case Type::VEC4:
        return 5;
      case Type::DIMENSION_VEC2:
        return 3;
      case Type::SPACING_VEC2:
        return 100;

      default:
        return 0; // Not allowed
    }
    D_NON_EXHAUSTIVE_SWITCH_END
  }

  [[nodiscard]] const ID inputPortTagForComponentIndex(NSUInteger index) const
  {
    return index + 1; // This happens to be true for all supported vec patches
  }

  void addPatchToDeleteWith(ID patchToDeleteWithID)
  {
    deleteWith_.insert(patchToDeleteWithID);
  }

  [[nodiscard]] std::set<DEIdentifier> patchesToDeleteWith() const
  {
    return deleteWith_;
  }

private:
  Type type_;
  std::set<DEIdentifier> deleteWith_;
};

class _DTInputPatch : public DTPatch {
public:
  _DTInputPatch(const DTPort &port)
    : DTPatch(port.groupPatchID)
    , port_(port) { };

  [[nodiscard]] const DTPort &port() const
  {
    return port_;
  };

  [[nodiscard]] NSString *prototype() const override
  {
    return DEPatchPrototypeGroupInput;
  }

private:
  DTPort port_;
};

class _DTOutputPatch : public DTPatch {
public:
  _DTOutputPatch(const DTPort &port, std::optional<Value> defaultValue = std::nullopt)
    : DTPatch(port.groupPatchID)
    , port_(port)
    , defaultValue_(std::move(defaultValue))
  {
  }

  [[nodiscard]] const DTPort &port() const
  {
    return port_;
  };

  [[nodiscard]] const std::optional<Value> &defaultValue(void) const
  {
    return defaultValue_;
  };

  [[nodiscard]] NSString *prototype() const override
  {
    return DEPatchPrototypeGroupOutput;
  }

private:
  DTPort port_;
  std::optional<Value> defaultValue_;
};

struct _DTBindingCreationStruct {
  DEBuiltinInstance *binding;
  DEBuiltinInstance *hiddenVecPatch;
  NSArray<DEConnectionModel *> *connections;
};

#pragma mark - Patch Creation

static __kindof DEPatchContainer *_connectLocalBroadcastersAndReceivers(__kindof DEPatchContainer *container)
{
  // Find all local wireless broadcasters and receivers and put into corresponding map with key.
  NSMutableDictionary<DPair<NSString *, DETypeInfo *> *, NSMutableArray<DEPatchInstance *> *> *broadcasterMap =
    [NSMutableDictionary new];
  NSMutableDictionary<DPair<NSString *, DETypeInfo *> *, NSMutableArray<DEPatchInstance *> *> *receiverMap =
    [NSMutableDictionary new];
  for (DEPatchInstance *subpatch in container.patchGraph.patches) {
    if (subpatch.isLocalWirelessBroadcaster) {
      DEPortModel *broadcasterPort = [DEWirelessBroadcastState broadcasterPort:subpatch];
      DPair<NSString *, DETypeInfo *> *key = [DPair newWithFirst:subpatch.name second:broadcasterPort.typeInfo];
      if (broadcasterMap[key]) {
        [broadcasterMap[key] addObject:subpatch];
      } else {
        broadcasterMap[key] = [@[ subpatch ] mutableCopy];
      }
    } else if (subpatch.isLocalWirelessReceiver) {
      DEPortModel *receiverPort = [DEWirelessBroadcastState receiverPort:subpatch];
      DPair<NSString *, DETypeInfo *> *key = [DPair newWithFirst:subpatch.name second:receiverPort.typeInfo];
      if (receiverMap[key]) {
        [receiverMap[key] addObject:subpatch];
      } else {
        receiverMap[key] = [@[ subpatch ] mutableCopy];
      }
    }
  }

  // For each broadcaster, connect to all relevant receivers.
  NSMutableArray<DEConnectionModel *> *newConnections = [NSMutableArray new];
  [broadcasterMap enumerateKeysAndObjectsUsingBlock:^(DPair<NSString *, DETypeInfo *> *_Nonnull key,
                                                      NSMutableArray<DEPatchInstance *> *_Nonnull broadcasters,
                                                      BOOL *_Nonnull stop) {
    // Should only have one broadcaster per name/type so just grab first one.
    DEPatchInstance *const broadcaster = broadcasters.firstObject;
    DEPortModel *broadcasterPort = [DEWirelessBroadcastState broadcasterPort:broadcaster];
    // Connect to any receivers with the same name/type key
    if (NSArray<DEPatchInstance *> *receivers = receiverMap[key]) {
      for (DEPatchInstance *const receiver in receivers) {
        DEPortModel *receiverPort = [DEWirelessBroadcastState receiverPort:receiver];
        [newConnections addObject:[DEConnectionModel modelWithFromPortIdentifier:broadcasterPort.identifier
                                                               ofPatchIdentifier:broadcaster.identifier
                                                                toPortIdentifier:receiverPort.identifier
                                                               ofPatchIdentifier:receiver.identifier]];
      }
    }
  }];

  // Add connections to patch if any
  if (newConnections.count) {
    NSArray<DEConnectionModel *> *connections =
      [(container.patchGraph.connections ?: @[]) arrayByAddingObjectsFromArray:newConnections];
    container = [container modelWithConnections:connections];
  }

  return container;
}

static DEPatchInstance *_genericPatch(DEPatchLibrary *const l,
                                      NSString *const prototype,
                                      DEIdentifier identifier = DEIdentifierInvalid,
                                      std::optional<DEValueType> valueType = std::nullopt,
                                      NSString *name = nil)
{
  DEPatchInstance *instance;
  if (valueType.has_value()) {
    DETypeInfo *typeInfo = [DETypeInfo typeInfoWithType:*valueType];
    instance = [[l variantPatchForPrototype:prototype withPortType:typeInfo.type
                          preferPortSubtype:typeInfo.subtype] newInstanceWithID:identifier]
                 .instance;
  } else {
    instance = [[l defaultMainForPrototype:prototype] newInstanceWithID:identifier].instance;
  }

  if (name.length > 0) {
    instance = [instance modelByChangingName:name];
  }

  return instance;
}

static DEBuiltinInstance *_Nullable _builtinPatch(DEPatchLibrary *_Nonnull l,
                                                  const DTBuiltinPatch &builtinPatch,
                                                  NSError **error)
{
  DEPatchInstance *patch = _genericPatch(l,
                                         builtinPatch.prototype(),
                                         builtinPatch.identifier(),
                                         static_cast<DEValueType>(builtinPatch.type()),
                                         diamond::toNSString(builtinPatch.name()));
  if (patch.isLayer) {
    if (error) {
      *error = DTError(@"Prototype \"%@\" corresponds to a layer patch, please use DTGenericLayer instead.",
                       builtinPatch.prototype());
    }
    return nil;
  }

  return static_cast<DEBuiltinInstance *>(patch);
}

static DEComponent *_Nonnull _componentPatch(DEIdentifier identifier,
                                             NSString *_Nonnull prototype,
                                             DComponentReference *_Nonnull componentReference,
                                             NSString *_Nonnull name,
                                             BOOL hasLayers,
                                             NSArray<DEPortModel *> *_Nonnull inputs,
                                             NSArray<DEPortModel *> *_Nonnull outputs)
{
  DEIdentifier builtin = hasLayers ? static_cast<DEIdentifier>(diamond::engine::Builtin::LAYER)
                                   : static_cast<DEIdentifier>(diamond::engine::Builtin::DO_NOTHING);
  return [DEComponent modelWithIdentifier:identifier
                                  builtin:builtin
                                prototype:prototype
                       componentReference:componentReference
                                     type:hasLayers ? DEPatchTypeLayer : DEPatchTypeNormal
                                     name:name
                                   inputs:inputs
                                  outputs:outputs
                               patchGraph:[DEPatchGraph empty]
                           layerHierarchy:nil
                               editorData:[DEPatchEditorData emptyRootEditorData]
                      replaceableBuiltins:nil
                         isPatchEphemeral:NO];
}

static DEExternalComponent *_artboardMain(DEPatchLibrary *const l, const CGSize screenSize)
{
  static DEExternalComponent *externalMain = nil;
  static CGSize currentScreenSize = CGSizeZero;

  if (externalMain == nil || !CGSizeEqualToSize(screenSize, currentScreenSize)) {
    const DEIdentifier groupID = DEIdentifierCreate();
    const DEIdentifier placeholderID = DEIdentifierCreate();
    const DEIdentifier artboardID = DEIdentifierCreate();
    const Value screenSizeValue = Value(DimensionVec2Make({screenSize.width, screenSize.height}));

    DTComposition c = DTComposition().mainComponent(
      DTMainComponent("Artboard 1", artboardID)
        .child(DTGroup(groupID)
                 .input(DELayerPortTag::Size, screenSizeValue)
                 .child(DTGenericLayer(DEPatchPrototypeSublayerContainer, placeholderID)
                          .input(DELayerPortTag::Size, screenSizeValue)))
        .input(DTCommonPorts::ENABLE, Value(true))
        .connect({.from = {.patch = artboardID, .port = "Enable"}, .to = {.patch = groupID, .port = "Enable"}})
        .input({.tag = DELayerPortTag::FlexLayoutEnabled, .name = "Layout", .type = Type::BOOLEAN}, Value(false))
        .connect({.from = {.patch = artboardID, .port = "Layout"}, .to = {.patch = placeholderID, .port = "Layout"}})
        .input({.tag = DELayerPortTag::FlexDirection, .name = "Direction", .type = Type::INTEGER},
               Value(static_cast<Integer>(FlexDirection::COLUMN)))
        .connect(
          {.from = {.patch = artboardID, .port = "Direction"}, .to = {.patch = placeholderID, .port = "Direction"}})
        .input({.tag = DELayerPortTag::FlexAlignItems, .name = "Alignment", .type = Type::VEC2},
               Value(FloatVec2 {0., 0.}))
        .connect(
          {.from = {.patch = artboardID, .port = "Alignment"}, .to = {.patch = placeholderID, .port = "Alignment"}})
        .input({.tag = DELayerPortTag::FlexSpacing, .name = "Spacing", .type = Type::SPACING_VEC2},
               Value(SpacingVec2()))
        .connect({.from = {.patch = artboardID, .tag = DELayerPortTag::FlexSpacing},
                  .to = {.patch = placeholderID, .tag = DELayerPortTag::FlexSpacing}})
        .input({.tag = DELayerPortTag::FlexPadding, .name = "Padding", .type = Type::VEC4},
               Value(FloatVec4 {0., 0., 0., 0.}))
        .connect({.from = {.patch = artboardID, .tag = DELayerPortTag::FlexPadding},
                  .to = {.patch = placeholderID, .tag = DELayerPortTag::FlexPadding}})
        .input({.tag = DELayerPortTag::LayoutWithCapHeightBaseline, .name = "Cap & Baseline", .type = Type::BOOLEAN},
               Value(false))
        .connect({.from = {.patch = artboardID, .tag = DELayerPortTag::LayoutWithCapHeightBaseline},
                  .to = {.patch = placeholderID, .tag = DELayerPortTag::LayoutWithCapHeightBaseline}}));

    auto compAndValues = c.buildCompositionAndValues(l);
    auto componentMain = compAndValues.composition.documentComponents.anyObject;
    componentMain = [componentMain modelByChangingPrototype:DEPatchPrototypeScreenTest];

    const auto componentAndValues = [[DEComponentAndValues alloc] initWithMain:componentMain
                                                                  staticValues:compAndValues.values
                                                                     resources:nil];

    externalMain = [[DEExternalComponent alloc] initWithContainer:componentAndValues directDependencies:@ {}];

    currentScreenSize = screenSize;
  }
  return externalMain;
}

static DELibraryInstance
_artboardPatch(DEPatchLibrary *const l, const CGSize screenSize, DEIdentifier identifier = DEIdentifierInvalid)
{
  DEExternalComponent *artboardMain = _artboardMain(l, screenSize);
  DEIdentifier artboardID = identifier == DEIdentifierInvalid ? DEIdentifierCreate() : identifier;
  return {
    .instance = [artboardMain newInstanceWithIdentifier:artboardID],
    .main = artboardMain,
    .values = [artboardMain staticValuesForInstance:artboardID],
  };
}

static DEBuiltinInstance *_splitterTypePatch(DEPatchLibrary *_Nonnull l,
                                             NSString *prototype,
                                             DEValueType type,
                                             NSString *_Nullable name,
                                             DEIdentifier identifier = DEIdentifierInvalid,
                                             std::optional<Value> defaultValue = std::nullopt)
{
  DEBuiltinInstance *splitterPatch =
    static_cast<DEBuiltinInstance *>(_genericPatch(l, DEPatchPrototypeSplitter, identifier, type, name));

  splitterPatch = [splitterPatch modelByChangingPrototype:prototype];

  if (defaultValue.has_value()) {
    DEPortModel *input = splitterPatch.firstVisibleInputPort;
    input = [input modelWithDefaultValue:[DEValue valueWithEngineValue:defaultValue.value()]];
    splitterPatch = [splitterPatch modelWithInputs:@[ input ]];
  }

  return splitterPatch;
}

static DEPortModel *_findInputPortWithLocation(DEPatchInstance *const patchInstance, const DTConnectionLocation &loc)
{
  DEPortModel *port;
  if (loc.tag != DEIdentifierInvalid) {
    port = [patchInstance findInputPortWithTag:loc.tag];
  } else if (!loc.port.empty()) {
    port = [DEPortModelArraySearchTest findPortWithCaseInsensitiveNameAndStrippedWhitespaces:loc.port
                                                                                     inPorts:patchInstance.inputs];
  } else if (loc.index.has_value() && patchInstance.inputs.count > loc.index) {
    port = patchInstance.inputs[*loc.index];
  }
  return port;
}

static DEPortModel *_findInputPortFromContainerWithLocation(DEPatchContainer *const component,
                                                            const DTConnectionLocation &loc)
{
  DEPortModel *port;
  if (loc.tag != DEIdentifierInvalid) {
    port = [component findInputPortWithTag:loc.tag];
  } else if (!loc.port.empty()) {
    port = [DEPortModelArraySearchTest findPortWithCaseInsensitiveNameAndStrippedWhitespaces:loc.port
                                                                                     inPorts:component.inputs];
  } else if (loc.index.has_value() && component.inputs.count > loc.index) {
    port = component.inputs[*loc.index];
  }
  return port;
}

static DEPortModel *_findOutputPortWithLocation(DEPatchInstance *const patchInstance, const DTConnectionLocation &loc)
{
  DEPortModel *port;
  if (loc.tag != DEIdentifierInvalid) {
    port = [patchInstance findOutputPortWithTag:loc.tag];
  } else if (!loc.port.empty()) {
    port = [DEPortModelArraySearchTest findPortWithCaseInsensitiveNameAndStrippedWhitespaces:loc.port
                                                                                     inPorts:patchInstance.outputs];
  } else if (loc.index.has_value() && patchInstance.outputs.count > loc.index) {
    port = patchInstance.outputs[*loc.index];
  }
  return port;
}

static DEPortModel *_findOutputPortFromContainerWithLocation(DEPatchContainer *const component,
                                                             const DTConnectionLocation &loc)
{
  DEPortModel *port;
  if (loc.tag != DEIdentifierInvalid) {
    port = [component findOutputPortWithTag:loc.tag];
  } else if (!loc.port.empty()) {
    port = [DEPortModelArraySearchTest findPortWithCaseInsensitiveNameAndStrippedWhitespaces:loc.port
                                                                                     inPorts:component.inputs];
  } else if (loc.index.has_value() && component.outputs.count > loc.index) {
    port = component.outputs[*loc.index];
  }
  return port;
}

static DEBuiltinInstance *_hiddenVecPatch(DEPatchLibrary *_Nonnull l, const _DTHiddenVecPatch &hiddenVec)
{
  DEBuiltinInstance *vecPatch =
    static_cast<DEBuiltinInstance *>(_genericPatch(l, hiddenVec.prototype(), hiddenVec.identifier()));

  NSMutableSet<NSNumber *> *deleteWithIDs = [NSMutableSet set];
  for (const auto deleteWithID : hiddenVec.patchesToDeleteWith()) {
    [deleteWithIDs addObject:@(deleteWithID)];
  }

  DEPatchEditorData *vectorEditorData = vecPatch.editorData;
  vectorEditorData = [vectorEditorData withDeleteWith:deleteWithIDs];
  vectorEditorData = [vectorEditorData withHidden:YES];
  vecPatch = [vecPatch modelByApplyingEditorData:vectorEditorData];

  return vecPatch;
}

static _DTBindingCreationStruct
_bindingCreation(DEPatchLibrary *_Nonnull l, DEPatchContainer *_Nullable container, const DTBinding &binding)
{
  // HACK: We use this method to create bindings with a stable identifier that comes from the library, instead of the current creation where everything is random.
  // This doesn't seem needed for the product, but for tests is really convenient to be able to generate the same identifiers if using the exact same DSL.
  DEBuiltinInstance * (^remapBindingModel)(DEBuiltinInstance *, const DEIdentifier) =
    ^DEBuiltinInstance *(DEBuiltinInstance *bindingModel, const DEIdentifier identifier) {
      // We just use this basePatch for the stable identifiers, so it really doesn't matter much the type, name or prototype, but we just need to fill those.
      auto basePatch = _splitterTypePatch(l, DEPatchPrototypeLayerBinding, DEValueType::FLOAT, @"binding", identifier);
      auto tmpEditorData = bindingModel.editorData;
      bindingModel = static_cast<DEBuiltinInstance *>([bindingModel unsafe_modelReusingIdentifiersFromPatch:basePatch]);
      return [bindingModel modelByApplyingEditorData:tmpEditorData];
    };

  DEPatchInstance *_Nullable layer = (binding.layerIdentifier() != DEIdentifierInvalid)
    ? [container findPatchWithIdentifier:binding.layerIdentifier()]
    : nil;

  BOOL isInput = YES;
  DEPortModel *port = _findInputPortWithLocation(layer, binding.location());
  if (!port) {
    port = _findOutputPortWithLocation(layer, binding.location());
    isInput = NO;
  }

  if (!port) {
    // Error
    return {};
  }

  DEBuiltinInstance *bindingModel;
  DEBuiltinInstance *hiddenVecPatch;
  NSMutableArray<DEConnectionModel *> *connections = [NSMutableArray array];

  if (isInput) {
    bindingModel =
      [DEBuiltinInstance bindingPatchModelBasedOffPort:port
                                            vectorPort:nil
                                          onLayerPatch:layer
                                             component:binding.location().componentIndex.value_or(NSNotFound)
                                              position:CGPointZero];

    bindingModel = remapBindingModel(bindingModel, binding.identifier());

    DEIdentifier fromPort = [bindingModel findOutputPortWithTag:DESplitterPortTagResult].identifier;
    DEIdentifier fromPatch = binding.identifier();
    // If we need a hiddenVecPatch, create it.
    if (binding.location().componentIndex.has_value()) {
      // TODO(54645576): If the vecport already exist we should reuse it, and just do the connection to the proper index.
      _DTHiddenVecPatch hiddenVec = _DTHiddenVecPatch(static_cast<Type>(port.typeInfo.type));
      hiddenVec.addPatchToDeleteWith(binding.identifier());
      hiddenVecPatch = _hiddenVecPatch(l, hiddenVec);

      [connections
        addObject:[DEConnectionModel
                    modelWithFromPortIdentifier:fromPort
                              ofPatchIdentifier:fromPatch
                               toPortIdentifier:[hiddenVecPatch
                                                  findInputPortWithTag:hiddenVec.inputPortTagForComponentIndex(
                                                                         *binding.location().componentIndex)]
                                                  .identifier
                              ofPatchIdentifier:hiddenVecPatch.identifier]];

      fromPatch = hiddenVecPatch.identifier;
      fromPort = [hiddenVecPatch findOutputPortWithTag:hiddenVec.outputPortTag()].identifier;
    }

    [connections addObject:[DEConnectionModel modelWithFromPortIdentifier:fromPort
                                                        ofPatchIdentifier:fromPatch
                                                         toPortIdentifier:port.identifier
                                                        ofPatchIdentifier:layer.identifier]];
  } else {
    bindingModel = [DEBuiltinInstance layerOutputPatchForPort:port onLayerPatch:layer position:CGPointZero];

    bindingModel = remapBindingModel(bindingModel, binding.identifier());

    [connections
      addObject:[DEConnectionModel
                  modelWithFromPortIdentifier:port.identifier
                            ofPatchIdentifier:layer.identifier
                             toPortIdentifier:[bindingModel findInputPortWithTag:DESplitterPortTagInput].identifier
                            ofPatchIdentifier:binding.identifier()]];
  }

  return {
    .binding = bindingModel,
    .hiddenVecPatch = hiddenVecPatch,
    .connections = connections,
  };
}

static DEPortModel *_portModelFromTestPort(const _DTPortInternal &i, std::optional<Value> defaultValue)
{
  DETypeInfo *typeInfo = [DETypeInfo typeInfoWithType:static_cast<DEValueType>(i.port().type)
                                              subtype:DEValueSubtype {.raw = i.port().subtype}];
  DEValue *value;
  if (defaultValue.has_value()) {
    value = [DEValue valueWithWireValue:defaultValue.value()];
  } else {
    value = [DEValue defaultValueWithType:typeInfo.type hint:typeInfo.subtype];
  }
  return [[DEPortModel alloc] initWithName:diamond::toNSString(i.port().name)
                                identifier:i.identifier()
                                       tag:i.port().tag
                                  typeInfo:typeInfo
                              defaultValue:value
                                editorData:[DEPortEditorData defaultEditorData]
                              loopBehavior:i.port().behavior
                             virtualPortID:DEIdentifierInvalid];
}

#pragma mark - Conversion

static DEConnectionModel *_connectionModelFromTestConnection(DEPatchContainer *const component,
                                                             const DTConnection &connection)
{
  DEPortModel *fromPort;

  if (component.identifier == connection.from.patch) {
    fromPort = _findInputPortFromContainerWithLocation(component, connection.from);
  } else {
    DEPatchInstance *fromPatchInstance = [component findPatchWithIdentifier:connection.from.patch];
    fromPort = _findOutputPortWithLocation(fromPatchInstance, connection.from);
  }

  DEPortModel *toPort;

  if (component.identifier == connection.to.patch) {
    toPort = _findOutputPortFromContainerWithLocation(component, connection.to);
  } else {
    DEPatchInstance *toPatchInstance = [component findPatchWithIdentifier:connection.to.patch];
    toPort = _findInputPortWithLocation(toPatchInstance, connection.to);
  }

  // Don't attempt to create a connection if either port is not found.
  if (!fromPort || !toPort) {
    return nil;
  }

  return [DEConnectionModel modelWithFromPortIdentifier:fromPort.identifier
                                      ofPatchIdentifier:connection.from.patch
                                       toPortIdentifier:toPort.identifier
                                      ofPatchIdentifier:connection.to.patch];
}

static void _setValue(NSMutableDictionary<NSNumber *, DEValue *> *values, DEPortModel *port, Value val)
{
  if (!port) {
    return;
  }
  values[@(port.identifier)] = [DEValue valueWithWireValue:val];
}

static void
_setValue(NSMutableDictionary<NSNumber *, DEValue *> *values, ID tag, Value val, DEPatchInstance *const patchModel)
{
  _setValue(values, [patchModel findInputPortWithTag:tag], val);
}

static void _setValue(NSMutableDictionary<NSNumber *, DEValue *> *values,
                      std::string name,
                      Value val,
                      DEPatchInstance *const patchModel)
{
  _setValue(values,
            [DEPortModelArraySearchTest findPortWithCaseInsensitiveNameAndStrippedWhitespaces:name
                                                                                      inPorts:patchModel.inputs],
            val);
}

static void _setValueByIndex(NSMutableDictionary<NSNumber *, DEValue *> *values,
                             NSUInteger index,
                             Value val,
                             DEPatchInstance *const patchModel)
{
  _setValue(values, patchModel.inputs[index], val);
}

static NSDictionary<NSNumber *, DEValue *> *
_textValues(const std::string &text, const std::string &attributes, DEPatchInstance *const patchModel)
{
  NSMutableDictionary<NSNumber *, DEValue *> *v = [NSMutableDictionary dictionary];

  if (text.empty()) {
    return v;
  }

  _setValue(v, DELayerPortTag::Text, text, patchModel);

  if (!attributes.empty()) {
    NSString *strAttributes = diamond::toNSString(attributes);
    NSArray<NSDictionary<NSString *, id> *> *textAttributesJSON =
      [NSJSONSerialization JSONObjectWithData:[strAttributes dataUsingEncoding:NSUTF8StringEncoding]
                                      options:0
                                        error:nil];

    TextAttributes convertedTextAttributes =
      diamond::engine::textAttributesFromJSON(diamond::toNSString(text), textAttributesJSON);
    _setValue(v, DELayerPortTag::TextAttributes, convertedTextAttributes, patchModel);
  }
  return v;
}

static NSDictionary<NSNumber *, DEValue *> *_layerBasicValues(const DTLayerInfo &l, DEPatchInstance *const patchModel)
{
  NSMutableDictionary<NSNumber *, DEValue *> *v = [NSMutableDictionary dictionary];

  if (l.position.has_value()) {
    auto position = l.position.value();
    if (position.isRelative()) {
      _setValue(v, DELayerPortTag::PositionType, static_cast<Integer>(DTPositionType::RELATIVE), patchModel);
    } else {
      _setValue(v, DELayerPortTag::PositionType, static_cast<Integer>(DTPositionType::ABSOLUTE), patchModel);
      _setValue(v, DELayerPortTag::Position, FloatVec3 {position.x, position.y, 0.}, patchModel);
    }
  }

  if (l.size.has_value()) {
    auto size = l.size.value();
    _setValue(v, DELayerPortTag::Size, diamond::test::dimensionVec2FromSize(size), patchModel);
  }

  if (l.anchor.has_value()) {
    auto anchor = l.anchor.value();
    _setValue(v, DELayerPortTag::Anchor, FloatVec2 {anchor.x, anchor.y}, patchModel);
  }

  return v;
}

static NSDictionary<NSNumber *, DEValue *> *_layerTransformValues(const DTTransform &t,
                                                                  DEPatchInstance *const patchModel)
{
  NSMutableDictionary<NSNumber *, DEValue *> *v = [NSMutableDictionary dictionary];
  if (t.pivot.has_value()) {
    auto pivot = t.pivot.value();
    _setValue(v, DELayerPortTag::Pivot, FloatVec2 {pivot.x, pivot.y}, patchModel);
  }

  if (t.rotation.has_value()) {
    auto rotation = t.rotation.value();
    _setValue(v, DELayerPortTag::Rotation, FloatVec3 {0, 0, rotation * M_PI / 180.0}, patchModel);
  }

  if (t.scale.has_value()) {
    auto scale = t.scale.value();
    _setValue(v, DELayerPortTag::Scale, (Float)scale, patchModel);
  }

  return v;
}

static NSDictionary<NSNumber *, DEValue *> *
_layoutValues(const DTLayerInfo &info, const DTLayoutInfo &layout, DEPatchInstance *const patchModel)
{
  NSMutableDictionary<NSNumber *, DEValue *> *v = [NSMutableDictionary dictionary];

  BOOL sizeHasAuto = info.size.has_value() &&
    (info.size.value().width.type == DTSizeDimensionType::AUTO ||
     info.size.value().height.type == DTSizeDimensionType::AUTO);

  // If we have enough signal, like the container has some of its dimensions as Auto, we should turn on layout.
  if (layout.enable || sizeHasAuto) {
    _setValue(v, DELayerPortTag::FlexLayoutEnabled, (Boolean) true, patchModel);
  } else {
    _setValue(v, DELayerPortTag::FlexLayoutEnabled, (Boolean) false, patchModel);
  }

  if (layout.direction.has_value()) {
    auto direction = layout.direction.value();
    _setValue(v, DELayerPortTag::FlexDirection, (Integer)direction, patchModel);
  }

  if (layout.alignment.has_value()) {
    FloatVec2 alignment = diamond::test::alignmentToFloatVec2(layout.alignment.value());
    _setValue(v, DELayerPortTag::FlexAlignItems, alignment, patchModel);
  }

  if (layout.spacing.has_value()) {
    auto spacing = layout.spacing.value();
    _setValue(v, DELayerPortTag::FlexSpacing, spacing, patchModel);
  }

  if (layout.padding.has_value()) {
    auto padding = layout.padding.value();
    _setValue(v, DELayerPortTag::FlexPadding, padding, patchModel);
  }

  return v;
}

static NSDictionary<NSNumber *, DEValue *> *_pendingTagValues(const std::map<PortTag, Value> &tagValues,
                                                              DEPatchInstance *const patchModel)
{
  NSMutableDictionary<NSNumber *, DEValue *> *v = [NSMutableDictionary dictionary];
  for (auto const &tagVal : tagValues) {
    _setValue(v, tagVal.first, tagVal.second, patchModel);
  }
  return v;
}

static NSDictionary<NSNumber *, DEValue *> *_pendingNamedValues(const std::map<std::string, Value> &namedValues,
                                                                DEPatchInstance *const patchModel)
{
  NSMutableDictionary<NSNumber *, DEValue *> *v = [NSMutableDictionary dictionary];
  for (auto const &nameVal : namedValues) {
    _setValue(v, nameVal.first, nameVal.second, patchModel);
  }
  return v;
}

static NSDictionary<NSNumber *, DEValue *> *_pendingIndexValues(const std::map<NSUInteger, Value> &indexValues,
                                                                DEPatchInstance *const patchModel)
{
  NSMutableDictionary<NSNumber *, DEValue *> *v = [NSMutableDictionary dictionary];
  for (auto const &indexVal : indexValues) {
    _setValueByIndex(v, indexVal.first, indexVal.second, patchModel);
  }
  return v;
}

static __kindof DEPatchContainer *
dePatchAndValues(DEPatchLibrary *const l,
                 NSDictionary<NSString *, DEComponentAndValues *> *const mc,
                 const CGSize &screenSize,
                 DTPatch *const p,
                 DEPatchContainer *currentContainer,
                 DIdentifierMutableDictionary<DEValue *> *values,
                 NSMutableDictionary<NSString *, id<DEPatchMain>> *externalComponentsUsed,
                 NSError **error)
{
  ID identifier = p->identifier();
  DEPatchInstance *patch;
  DEPatchContainer *newPatch = currentContainer;

  if (nullptr != dynamic_cast<DTPatchComponentInstance *const>(p)) {
    auto *c = dynamic_cast<DTPatch *const>(p);
    DTPatchComponentInstance *const pc = dynamic_cast<DTPatchComponentInstance *const>(p);

    DEComponentAndValues *main = mc[c->prototype()];
    if (!main) {
      if (error) {
        *error = DTError(@"Main component not found for test component.");
      }
      return nil;
    }

    if (pc && main.component.type != DEPatchTypeNormal) {
      if (error) {
        *error = DTError(
          @"DTPatchComponentInstance was used for a main component with layers. Use DTLayerComponentInstance instead.");
      }
      return nil;
    }
    const ID instanceID = c->identifier();
    patch = [main.component newInstanceWithIdentifier:instanceID];
    [values addEntriesFrom:[main staticValuesForInstance:instanceID]];
  }

  if (DTLayer *const layer = dynamic_cast<DTLayer *const>(p)) {
    DTScreen *const s = dynamic_cast<DTScreen *const>(p);
    if (s) {
      DELibraryInstance screenLibraryInstance = _artboardPatch(l, screenSize, identifier);
      DEComponentInstance *screenInstance = static_cast<DEComponentInstance *>(screenLibraryInstance.instance);

      DEPatchEditorData *ed = screenInstance.editorData ?: [DEPatchEditorData editorDataWithPosition:CGPointZero];

      ID metadataIdentifier;
      if (s->canvasMetadata().identifier == IDInvalid) {
        metadataIdentifier = DEIdentifierCreate();
      } else {
        metadataIdentifier = s->canvasMetadata().identifier;
      }

      DECanvasEditorData *canvasEditorData = [[DECanvasEditorData alloc] initWithIdentifier:metadataIdentifier
                                                                                   position:s->canvasMetadata().position
                                                                              resizableSize:s->canvasMetadata().size];

      screenInstance = [screenInstance modelByApplyingEditorData:[ed withCanvasEditorData:canvasEditorData]];
      patch = screenInstance;

      [values addEntriesFrom:screenLibraryInstance.values];
      [values addEntriesFromNSDictionary:_layoutValues(layer->layerInfo(), layer->layoutInfo(), screenInstance)];

      // Make sure that we have the screen set in extern components.
      if ([externalComponentsUsed valueForKey:DEPatchPrototypeScreenTest] == nil) {
        id<DEPatchMain> artboardMain = _artboardMain(l, screenSize);
        [externalComponentsUsed setValue:artboardMain forKey:DEPatchPrototypeScreenTest];
      }
    }

    for (const auto &sub : layer->sublayers()) {
      newPatch = dePatchAndValues(l, mc, screenSize, sub.get(), newPatch, values, externalComponentsUsed, error);
      if (*error) {
        return nil;
      }
    }

    for (const auto &m : layer->masks()) {
      newPatch = dePatchAndValues(l, mc, screenSize, m.get(), newPatch, values, externalComponentsUsed, error);
      if (*error) {
        return nil;
      }
    }

    if (DTGroup *const g = dynamic_cast<DTGroup *const>(p)) {
      patch = _genericPatch(
        l, g->prototype(), identifier, std::nullopt, g->name().empty() ? nil : diamond::toNSString(g->name()));
    } else if (DTRectangle *const r = dynamic_cast<DTRectangle *const>(p)) {
      patch = _genericPatch(
        l, r->prototype(), identifier, std::nullopt, r->name().empty() ? nil : diamond::toNSString(r->name()));
    } else if (DTText *const t = dynamic_cast<DTText *const>(p)) {
      patch = _genericPatch(l, t->prototype(), identifier);
      [values addEntriesFromNSDictionary:_textValues(t->text(), t->attributes(), patch)];
    } else if (DTGenericLayer *const gl = dynamic_cast<DTGenericLayer *const>(p)) {
      patch = _genericPatch(l, gl->prototype(), identifier);
    } else if (nullptr != dynamic_cast<DTLayerComponentInstance *const>(p) ||
               nullptr != dynamic_cast<DTPatchComponentInstance *const>(p)) {
      auto *c = dynamic_cast<DTPatch *const>(p);
      DTLayerComponentInstance *const lc = dynamic_cast<DTLayerComponentInstance *const>(p);
      DTPatchComponentInstance *const pc = dynamic_cast<DTPatchComponentInstance *const>(p);

      BOOL isExternalComponent = NO;
      id<DEPatchMain> mainComponent = mc[c->prototype()];
      if (!mainComponent) {
        isExternalComponent = YES;
        mainComponent = [l defaultMainForPrototype:c->prototype()].main;
      }

      if (isExternalComponent) {
        [externalComponentsUsed setValue:mainComponent forKey:mainComponent.prototype];
      }

      if (!mainComponent) {
        if (error) {
          *error = DTError(@"Main component with prototype %@ not found for test component.", c->prototype());
        }
        return nil;
      }

      if (lc && mainComponent.type != DEPatchTypeLayer) {
        if (error) {
          *error = DTError(
            @"DTLayerComponentInstance was used for a main component with no layers. Use DTPatchComponentInstance instead.");
        }
        return nil;
      }
      if (pc && mainComponent.type != DEPatchTypeNormal) {
        if (error) {
          *error = DTError(
            @"DTPatchComponentInstance was used for a main component with layers. Use DTLayerComponentInstance instead.");
        }
        return nil;
      }
      const ID instanceID = c->identifier();
      patch = [mainComponent newInstanceWithIdentifier:instanceID];
      [values addEntriesFrom:[mainComponent staticValuesForInstance:instanceID]];
    }
    if (patch == nil) {
      if (error) {
        *error = DTError(@"Unable to determine patch model for test layer.");
      }
      return nil;
    }

    if (!s) {
      [values addEntriesFromNSDictionary:_layoutValues(layer->layerInfo(), layer->layoutInfo(), patch)];
      [values addEntriesFromNSDictionary:_layerTransformValues(layer->transform(), patch)];
      [values addEntriesFromNSDictionary:_layerBasicValues(layer->layerInfo(), patch)];
    }
  } else {
    if (DTBinding *const binding = dynamic_cast<DTBinding *const>(p)) {
      auto bindingCreationSt = _bindingCreation(l, currentContainer, *binding);
      if (bindingCreationSt.hiddenVecPatch) {
        newPatch = [newPatch
          modelWithSubpatches:[newPatch.patchGraph.patches arrayByAddingObject:bindingCreationSt.hiddenVecPatch]];
      }

      patch = bindingCreationSt.binding;

      if (newPatch.patchGraph.connections) {
        newPatch = [newPatch modelWithConnections:[newPatch.patchGraph.connections
                                                    arrayByAddingObjectsFromArray:bindingCreationSt.connections]];
      } else {
        newPatch = [newPatch modelWithConnections:bindingCreationSt.connections];
      }
    } else if (DTSplitter *const splitter = dynamic_cast<DTSplitter *const>(p)) {
      patch = _splitterTypePatch(l,
                                 splitter->prototype(),
                                 static_cast<DEValueType>(splitter->type()),
                                 diamond::toNSString(splitter->name()),
                                 p->identifier());
    } else if (_DTInputPatch *const inputPatch = dynamic_cast<_DTInputPatch *const>(p)) {
      patch = _splitterTypePatch(l,
                                 inputPatch->prototype(),
                                 static_cast<DEValueType>(inputPatch->port().type),
                                 diamond::toNSString(inputPatch->port().name),
                                 p->identifier());
    } else if (_DTOutputPatch *const outputPatch = dynamic_cast<_DTOutputPatch *const>(p)) {
      patch = _splitterTypePatch(l,
                                 outputPatch->prototype(),
                                 static_cast<DEValueType>(outputPatch->port().type),
                                 diamond::toNSString(outputPatch->port().name),
                                 p->identifier(),
                                 outputPatch->defaultValue());
    } else if (DTBuiltinPatch *const builtinPatch = dynamic_cast<DTBuiltinPatch *const>(p)) {
      patch = _builtinPatch(l, *builtinPatch, error);
    } else if (DTWirelessBroadcasterPatch *const broadcasterPatch =
                 dynamic_cast<DTWirelessBroadcasterPatch *const>(p)) {
      patch = _splitterTypePatch(l,
                                 broadcasterPatch->prototype(),
                                 static_cast<DEValueType>(broadcasterPatch->type()),
                                 diamond::toNSString(broadcasterPatch->name()),
                                 p->identifier());

      // Set Local vs Global scope
      DEPatchEditorData *editorData = patch.editorData;
      editorData = [editorData modelWithVariableScope:broadcasterPatch->scope()];
      patch = [patch modelByApplyingEditorData:editorData];
    } else if (DTWirelessReceiverPatch *const receiverPatch = dynamic_cast<DTWirelessReceiverPatch *const>(p)) {
      patch = _splitterTypePatch(l,
                                 receiverPatch->prototype(),
                                 static_cast<DEValueType>(receiverPatch->type()),
                                 diamond::toNSString(receiverPatch->name()),
                                 p->identifier());

      // Set Local vs Global scope
      DEPatchEditorData *editorData = patch.editorData;
      editorData = [editorData modelWithVariableScope:receiverPatch->scope()];
      patch = [patch modelByApplyingEditorData:editorData];

      // As the real receiver, its link to a broadcaster is a hidden input.
      DEPortModel *const link = patch.inputs.firstObject;
      patch = [patch modelWithInputs:@[ [link modelByApplyingEditorData:[link.editorData withHidden:YES]] ]];
    }

    if (patch == nil) {
      if (error && !*error) {
        *error = DTError(@"Unable to determine patch model for test patch.");
      }
      return nil;
    }
  }

  newPatch = [newPatch modelWithSubpatches:[newPatch.patchGraph.patches arrayByAddingObject:patch]];

  [values addEntriesFromNSDictionary:_pendingNamedValues(p->pendingInputsByName(), patch)];
  [values addEntriesFromNSDictionary:_pendingTagValues(p->pendingInputsByTag(), patch)];
  [values addEntriesFromNSDictionary:_pendingIndexValues(p->pendingInputsByIndex(), patch)];

  return newPatch;
}

DTPosition DTRelative(CGFloat x, CGFloat y)
{
  return {DTPositionType::RELATIVE, x, y};
}

DTPosition DTAbsolute(CGFloat x, CGFloat y)
{
  return {DTPositionType::ABSOLUTE, x, y};
}

DTSizeDimension DTGrow(CGFloat v)
{
  return {DTSizeDimensionType::GROW, v};
}

DTSizeDimension DTAuto(CGFloat v)
{
  return {DTSizeDimensionType::AUTO, v};
}

DTSizeDimension DTPercentage(CGFloat v)
{
  return {DTSizeDimensionType::PERCENTAGE, v};
}

DEDeviceInfo *DeviceInfoFromDTDevice(const DTDevice &d)
{
  NSMutableDictionary<NSString *, id> *serialized = [NSMutableDictionary new];
  serialized[@"key"] = diamond::toNSString(d.key);
  serialized[@"displayName"] = diamond::toNSString(d.displayName);
  serialized[@"screenSize"] = @[ @(d.screenSize.width), @(d.screenSize.height) ];
  serialized[@"screenScale"] = @(d.screenScale);
  serialized[@"platform"] = diamond::toNSString(d.platform);
  return [[DEDeviceInfo alloc] initWithSerializedRepresentation:serialized];
}

static std::vector<DTMainComponent> orderedComponentsByDependencies(const std::vector<DTMainComponent> &mainComponents)
{
  std::vector<DTMainComponent> orderedMainComponents;
  std::set<std::string> addedComponent;

  for (const auto &c : mainComponents) {
    auto it = std::find(orderedMainComponents.begin(), orderedMainComponents.end(), c);
    if (it == orderedMainComponents.end()) {
      it = orderedMainComponents.begin();
    }

    std::vector<std::shared_ptr<DTPatch>> totalSubpatches;
    totalSubpatches.insert(totalSubpatches.end(), c.subpatches().begin(), c.subpatches().end());

    for (auto jt = c.subpatches().rbegin(); jt != c.subpatches().rend(); ++jt) {
      const auto &sub = jt->get();
      DTLayer *const layer = dynamic_cast<DTLayer *const>(sub);
      if (layer) {
        auto fl = layer->flattenedPatchList();
        totalSubpatches.insert(totalSubpatches.end(), fl.begin(), fl.end());
      }
    }

    for (const auto &s : totalSubpatches) {
      if (DTLayerComponentInstance *const p = dynamic_cast<DTLayerComponentInstance *const>(s.get())) {
        if (!addedComponent.contains(p->name())) {
          addedComponent.emplace(p->name());
          auto mc = std::find_if(mainComponents.begin(), mainComponents.end(), [p](const DTMainComponent &component) {
            return (component.name() == p->name());
          });
          if (mc != mainComponents.end()) {
            orderedMainComponents.insert(it, *mc);
          }
        }
      } else if (DTPatchComponentInstance *const instance = dynamic_cast<DTPatchComponentInstance *const>(s.get())) {
        if (!addedComponent.contains(instance->name())) {
          addedComponent.emplace(instance->name());
          auto mc =
            std::find_if(mainComponents.begin(), mainComponents.end(), [instance](const DTMainComponent &component) {
              return (component.name() == instance->name());
            });
          if (mc != mainComponents.end()) {
            orderedMainComponents.insert(it, *mc);
          }
        }
      }
    }

    if (!addedComponent.contains(c.name())) {
      addedComponent.emplace(c.name());
      orderedMainComponents.push_back(c);
    }
  }
  return orderedMainComponents;
}

static NSDictionary<NSString *, DEComponentAndValues *> *
convertComponentsToPatchAndValues(const std::vector<DTMainComponent> &mainComponents,
                                  DEPatchLibrary *const l,
                                  const CGSize &screenSize,
                                  const BOOL shouldGenerateComponentReferences,
                                  DIdentifierMutableDictionary<DEValue *> *values,
                                  NSMutableDictionary<NSString *, id<DEPatchMain>> *externalComponentsUsed,
                                  NSError *__autoreleasing *error)
{
  // First order the components so you start solving the dependencies first.
  std::vector<DTMainComponent> orderedMainComponents = orderedComponentsByDependencies(mainComponents);
  NSMutableDictionary<NSString *, DEComponentAndValues *> *components = [NSMutableDictionary dictionary];

  for (const auto &c : orderedMainComponents) {
    auto component = c.deMainComponent(
      l, components, screenSize, shouldGenerateComponentReferences, nil, externalComponentsUsed, error);
    if (*error) {
      return nil;
    }

    components[component.component.prototype] = component;
    [values addEntriesFrom:component.staticValues];
  }

  return components;
}

#pragma mark - Patch

void DTPatch::setInput(const std::string &inputName, const Value &value)
{
  // Remove whitespaces and make it lowercase to search it more easily.
  std::string str = inputName;
  auto f = [](unsigned char const c) { return std::isspace(c); };
  str.erase(std::remove_if(str.begin(), str.end(), f), str.end());
  std::transform(str.begin(), str.end(), str.begin(), ::tolower);
  pendingInputsByName_.emplace(str, value);
}

void DTPatch::setInput(ID tag, const Value &value)
{
  pendingInputsByTag_.emplace(tag, value);
}

void DTPatch::setInputByIndex(NSUInteger index, const Value &value)
{
  pendingInputsByIndex_.emplace(index, value);
}

#pragma mark - Layer

std::vector<std::shared_ptr<DTLayer>> DTLayer::flattenedPatchList() const
{
  std::vector<std::shared_ptr<DTLayer>> flattenedPatchList;

  for (const auto &sub : sublayers_) {
    flattenedPatchList.push_back(sub);
    auto l = sub->flattenedPatchList();
    flattenedPatchList.insert(flattenedPatchList.end(), l.begin(), l.end());
  }

  for (const auto &mask : masks_) {
    flattenedPatchList.push_back(mask);
    auto l = mask->flattenedPatchList();
    flattenedPatchList.insert(flattenedPatchList.end(), l.begin(), l.end());
  }

  return flattenedPatchList;
}

DELayer *DTLayer::hierarchyModel() const
{
  // Iterate both masks and sublayers in reverse order so you can write them in top-down order.

  NSMutableArray<DELayer *> *sublayerHierarchies = [NSMutableArray array];
  for (auto it = sublayers_.rbegin(); it != sublayers_.rend(); ++it) {
    [sublayerHierarchies addObject:it->get()->hierarchyModel()];
  }

  NSMutableArray<DELayer *> *maskedLayerHierarchies = [NSMutableArray array];
  for (auto it = masks_.rbegin(); it != masks_.rend(); ++it) {
    [maskedLayerHierarchies addObject:it->get()->hierarchyModel()];
  }

  return [DELayer modelWithIdentifier:identifier_ sublayers:sublayerHierarchies maskedLayers:maskedLayerHierarchies];
}

DTGenericLayer &DTGenericLayer::input(const std::string &inputName, const Value &value)
{
  setInput(inputName, value);
  return *this;
}

DTGenericLayer &DTGenericLayer::input(ID tag, const Value &value)
{
  setInput(tag, value);
  return *this;
}

#pragma mark - Rectangle

DTRectangle &DTRectangle::position(const DTPosition &p)
{
  layerInfo_.position = p;
  return *this;
}

DTRectangle &DTRectangle::size(const DTSize &s)
{
  layerInfo_.size = s;
  return *this;
}

DTRectangle &DTRectangle::anchor(const CGPoint &a)
{
  layerInfo_.anchor = a;
  return *this;
}

DTRectangle &DTRectangle::transform(const DTTransform &t)
{
  transform_ = t;
  return *this;
}

DTRectangle &DTRectangle::input(const std::string &inputName, const Value &value)
{
  setInput(inputName, value);
  return *this;
}

DTRectangle &DTRectangle::input(ID tag, const Value &value)
{
  setInput(tag, value);
  return *this;
}

#pragma mark - Group

DTGroup &DTGroup::position(const DTPosition &p)
{
  layerInfo_.position = p;
  return *this;
}

DTGroup &DTGroup::size(const DTSize &s)
{
  layerInfo_.size = s;
  return *this;
}

DTGroup &DTGroup::anchor(const CGPoint &a)
{
  layerInfo_.anchor = a;
  return *this;
}

DTGroup &DTGroup::transform(const DTTransform &t)
{
  transform_ = t;
  return *this;
}

DTGroup &DTGroup::layout(const DTLayoutInfo &l)
{
  layoutInfo_ = l;
  return *this;
}

DTGroup &DTGroup::input(const std::string &inputName, const Value &value)
{
  setInput(inputName, value);
  return *this;
}

DTGroup &DTGroup::input(ID tag, const Value &value)
{
  setInput(tag, value);
  return *this;
}

#pragma mark - Text

DTText &DTText::position(const DTPosition &p)
{
  layerInfo_.position = p;
  return *this;
}

DTText &DTText::size(const DTSize &s)
{
  layerInfo_.size = s;
  return *this;
}

DTText &DTText::anchor(const CGPoint &a)
{
  layerInfo_.anchor = a;
  return *this;
}

DTText &DTText::transform(const DTTransform &t)
{
  transform_ = t;
  return *this;
}

DTText &DTText::text(const std::string &str)
{
  text_ = str;
  return *this;
}

DTText &DTText::attributes(const std::string &att)
{
  attributes_ = att;
  return *this;
}

DTText &DTText::input(const std::string &inputName, const Value &value)
{
  setInput(inputName, value);
  return *this;
}

DTText &DTText::input(ID tag, const Value &value)
{
  setInput(tag, value);
  return *this;
}

#pragma mark - Screen

DTScreen &DTScreen::input(const std::string &inputName, const Value &value)
{
  setInput(inputName, value);
  return *this;
}

#pragma mark - Component

NSString *DTPatchComponentInstance::prototype() const
{
  return [NSString stringWithFormat:@"%s.%s", prototypePrefix_.c_str(), name_.c_str()];
}

void DTPatchComponentInstance::overridePrototypePrefix(std::string prototypePrefix)
{
  prototypePrefix_ = std::move(prototypePrefix);
}

DTPatchComponentInstance &DTPatchComponentInstance::fromSystem(std::string systemIdentifier)
{
  overridePrototypePrefix(std::move(systemIdentifier));
  fromSystem_ = true;
  return *this;
}

DTLayerComponentInstance &DTLayerComponentInstance::position(const DTPosition &p)
{
  layerInfo_.position = p;
  return *this;
}

DTLayerComponentInstance &DTLayerComponentInstance::size(const DTSize &s)
{
  layerInfo_.size = s;
  return *this;
}

DTLayerComponentInstance &DTLayerComponentInstance::anchor(const CGPoint &a)
{
  layerInfo_.anchor = a;
  return *this;
}

DTLayerComponentInstance &DTLayerComponentInstance::transform(const DTTransform &t)
{
  transform_ = t;
  return *this;
}

DTLayerComponentInstance &DTLayerComponentInstance::layout(const DTLayoutInfo &l)
{
  layoutInfo_ = l;
  return *this;
}

DTLayerComponentInstance &DTLayerComponentInstance::input(const std::string &inputName, const Value &value)
{
  setInput(inputName, value);
  return *this;
}

DTLayerComponentInstance &DTLayerComponentInstance::input(ID tag, const Value &value)
{
  setInput(tag, value);
  return *this;
}

NSString *DTLayerComponentInstance::prototype() const
{
  return [NSString stringWithFormat:@"%s.%s", prototypePrefix_.c_str(), name_.c_str()];
}

void DTLayerComponentInstance::overridePrototypePrefix(std::string prototypePrefix)
{
  prototypePrefix_ = std::move(prototypePrefix);
}

DTLayerComponentInstance &DTLayerComponentInstance::fromSystem(std::string systemIdentifier)
{
  overridePrototypePrefix(std::move(systemIdentifier));
  fromSystem_ = true;
  return *this;
}

#pragma mark - Builtin

DTBuiltinPatch &DTBuiltinPatch::input(const std::string &inputName, const Value &value)
{
  setInput(inputName, value);
  return *this;
}

DTBuiltinPatch &DTBuiltinPatch::input(ID tag, const Value &value)
{
  setInput(tag, value);
  return *this;
}

DTBuiltinPatch &DTBuiltinPatch::inputByIndex(NSUInteger index, const Value &value)
{
  setInputByIndex(index, value);
  return *this;
}

#pragma mark - Main Components Ports

static Value _defaultValueFromCommonPorts(const DTCommonPorts i)
{
  switch (i) {
    case DTCommonPorts::POSITION:
      return diamond::engine::LayerDefaults::POSITION;
    case DTCommonPorts::ENABLE:
      return diamond::engine::LayerDefaults::ENABLE;
    case DTCommonPorts::SIZE:
      return DimensionVec2Make(
        {diamond::engine::LayerDefaults::SCALAR_SIZE, diamond::engine::LayerDefaults::SCALAR_SIZE});
    case DTCommonPorts::ANCHOR:
      return diamond::engine::LayerDefaults::ANCHOR;
    case DTCommonPorts::TEXT:
      return diamond::engine::LayerDefaults::TEXT;
    case DTCommonPorts::POSITION_TYPE:
      return diamond::engine::LayerDefaults::POSITION_TYPE;
    default:
      DE_SWITCH_UNEXPECTED_VALUE_REPORT_AND_ABORT(DTCommonPorts, i);
  }
}

static DTPort _portFromCommonPorts(const DTCommonPorts i)
{
  switch (i) {
    case DTCommonPorts::POSITION:
      return {
        .name = "Position",
        .tag = DELayerPortTag::Position,
        .type = Type::VEC3,
      };
    case DTCommonPorts::ENABLE:
      return {
        .name = "Enable",
        .tag = DELayerPortTag::Enable,
        .type = Type::BOOLEAN,
      };
    case DTCommonPorts::SIZE:
      return {
        .name = "Size",
        .tag = DELayerPortTag::Size,
        .type = Type::DIMENSION_VEC2,
      };
    case DTCommonPorts::ANCHOR:
      return {
        .name = "Anchor",
        .tag = DELayerPortTag::Anchor,
        .type = Type::VEC2,
      };
    case DTCommonPorts::TEXT:
      return {
        .name = "Text",
        .tag = DELayerPortTag::Text,
        .type = Type::STRING,
      };
    case DTCommonPorts::POSITION_TYPE:
      return {
        .name = "Position Type",
        .tag = DELayerPortTag::PositionType,
        .type = Type::INTEGER,
      };
    default:
      return DTPort {};
  }
}

#pragma mark - Sublayer Container

DTSublayerContainer &DTSublayerContainer::virtualInput(const DTPort &i, std::optional<Value> defaultValue)
{
  virtualInputs_.emplace_back(i, defaultValue);
  return *this;
}

DTSublayerContainer &DTSublayerContainer::virtualInput(const DTCommonPorts i, std::optional<Value> defaultValue)
{
  return virtualInput(_portFromCommonPorts(i),
                      defaultValue.has_value() ? defaultValue : _defaultValueFromCommonPorts(i));
}

DTSublayerContainer &DTSublayerContainer::virtualOutput(const DTPort &o, std::optional<Value> defaultValue)
{
  virtualOutputs_.emplace_back(o, defaultValue);
  return *this;
}

#pragma mark - Main Components

DTMainComponent &DTMainComponent::input(const DTPort &i, std::optional<Value> defaultValue)
{
  inputs_.emplace_back(i);
  auto ip = std::make_shared<_DTInputPatch>(i);
  subpatches_.emplace_back(ip);
  connections_.push_back({
    .from =
      {
        .patch = identifier_,
        .tag = i.tag,
        .port = i.name,
      },
    .to =
      {
        .patch = ip->identifier(),
        .tag = DESplitterPortTagInput,
      },
  });
  if (defaultValue.has_value()) {
    inputDefaultValues_.emplace(i.tag, defaultValue.value());
  }
  return *this;
}

DTMainComponent &DTMainComponent::input(const DTCommonPorts i, std::optional<Value> defaultValue)
{
  return input(_portFromCommonPorts(i), defaultValue.has_value() ? defaultValue : _defaultValueFromCommonPorts(i));
}

DTMainComponent &DTMainComponent::output(const DTPort &o, std::optional<Value> defaultValue)
{
  outputs_.emplace_back(o);
  auto op = std::make_shared<_DTOutputPatch>(o, defaultValue);
  subpatches_.emplace_back(op);
  connections_.push_back({.from =
                            {
                              .patch = op->identifier(),
                              .tag = DESplitterPortTagResult,
                            },
                          .to = {
                            .patch = identifier_,
                            .tag = o.tag,
                            .port = o.name,
                          }});
  if (defaultValue.has_value()) {
    outputDefaultValues_.emplace(o.tag, defaultValue.value());
  }
  return *this;
}

static DTPatch *const _findPatch(DTPatch *const p, ID identifier)
{
  if (p->identifier() == identifier) {
    return p;
  }

  DTLayer *const layer = dynamic_cast<DTLayer *const>(p);
  if (layer) {
    for (const auto &sub : layer->sublayers()) {
      if (auto *found = _findPatch(sub.get(), identifier)) {
        return found;
      }
    }

    for (const auto &m : layer->masks()) {
      if (auto *found = _findPatch(m.get(), identifier)) {
        return found;
      }
    }
  }

  return nullptr;
}

static DTPatch *const _findPatch(ID identifier, const std::vector<std::shared_ptr<DTPatch>> &subpatches)
{
  for (const auto &sub : subpatches) {
    if (auto *found = _findPatch(sub.get(), identifier)) {
      return found;
    }
  }
  return nullptr;
}

static void updateConnection(const DTConnection &c,
                             std::vector<DTConnection> &connections,
                             std::vector<std::shared_ptr<DTPatch>> &subpatches)
{
  DTPatch *const toPatch = _findPatch(c.to.patch, subpatches);
  if (toPatch == nullptr) {
    // Error, patch does not exist, don't add the connection.
    return;
  }

  DTLayer *const layer = dynamic_cast<DTLayer *const>(toPatch);

  DTPatch *const fromPatch = _findPatch(c.from.patch, subpatches);
  if (fromPatch == nullptr) {
    // Error, patch does not exist, don't add the connection.
    return;
  }

  bool originIsNotBinding = (nullptr == dynamic_cast<DTBinding *const>(fromPatch));

  // If Connection goes to a layer, we need to create a binding and make a connection
  std::shared_ptr<DTBinding> binding = nullptr;
  if (layer && originIsNotBinding) {
    binding = std::make_shared<DTBinding>(c.to);
    subpatches.emplace_back(binding);
    connections.push_back({.from = c.from, .to = {.patch = binding->identifier(), .tag = DESplitterPortTagInput}});
  } else {
    connections.push_back({.from = c.from, .to = c.to});
  }
}

DTMainComponent &DTMainComponent::connect(const DTConnection &c)
{
  DTConnectionLocation from = c.from;
  DTConnectionLocation to = c.to;

  // If connection starts from an input on the component
  // we need to find the right input splitter.
  // Connections should go like:
  // component -> splitter(input) -> binding -> (hiddenVecPatch, if bound to componentIndex) -> layer
  if (c.from.patch == identifier_) {
    auto input = std::find_if(inputs_.begin(), inputs_.end(), [&](_DTPortInternal &obj) {
      return (obj.port().tag != IDInvalid && obj.port().tag == c.from.tag) ||
        diamond::test::caseInsensitiveCompare(obj.port().name, c.from.port);
    });

    if (input == inputs_.end()) {
      // Error, input does not exist, don't add the connection.
      return *this;
    }

    auto connection = std::find_if(connections_.begin(), connections_.end(), [c](DTConnection &connection) {
      return (connection.from.patch == c.from.patch) &&
        ((c.from.tag != IDInvalid && connection.from.tag == c.from.tag) ||
         diamond::test::caseInsensitiveCompare(connection.from.port, c.from.port));
    });
    if (connection == connections_.end()) {
      // Error, should be a connection.
      return *this;
    }
    from.patch = connection->to.patch;
    from.port = "";
    from.tag = DESplitterPortTagResult;
  }

  updateConnection({.from = from, .to = to}, connections_, subpatches_);

  return *this;
}

DTMainComponent &DTMainComponent::metadata(const DTPosition &p, const DTSize &s)
{
  metadataPosition_ = p;
  metadataSize_ = s;
  return *this;
}

DTMainComponent &DTMainComponent::componentReference(DComponentReference *const componentReference)
{
  componentReference_ = componentReference;
  return *this;
}

DComponentReference *DTMainComponent::componentReference(void) const
{
  return componentReference_;
}

DTMainComponent &DTMainComponent::fromSystem(std::string systemIdentifier)
{
  overridePrototypePrefix(std::move(systemIdentifier));
  fromSystem_ = true;
  return *this;
}

bool DTMainComponent::hasLayers() const
{
  // Treat the virtual sublayer container component as one with layers.
  if (prototypePrefix_ == prototypes::VIRTUAL_SUBLAYER_PREFIX) {
    return true;
  }

  for (auto jt = this->subpatches_.rbegin(); jt != this->subpatches_.rend(); ++jt) {
    const auto &sub = jt->get();
    DTLayer *const layer = dynamic_cast<DTLayer *const>(sub);
    if (layer) {
      return true;
    }
  }
  return false;
}

DTPatch *const DTMainComponent::operator[](ID identifier) const
{
  return _findPatch(identifier, subpatches_);
}

bool DTMainComponent::operator==(const DTMainComponent &other)
{
  return identifier_ == other.identifier_ && name_ == other.name_;
}

static DComponentReferenceMainUUID *_mainUUIDForPrototype(NSString *const prototype)
{
  /// This seeds a random number generator with the prototype so that the generated
  /// mainUUID will be the same for the same prototype. This makes the tests easier,
  /// but if you need to avoid this, then specify the component reference on components
  /// in your test directly.
  boost::mt19937 random;
  random.seed(std::hash<std::string> {}(diamond::fromNSString(prototype)));
  boost::uuids::basic_random_generator<boost::mt19937> generator(&random);
  const std::string uuid = boost::uuids::to_string(generator());
  return [DComponentReferenceMainUUID newWithUUID:diamond::toNSString(uuid)];
}

DEComponentAndValues *
DTMainComponent::deMainComponent(DEPatchLibrary *const l,
                                 NSDictionary<NSString *, DEComponentAndValues *> *const mainComponents,
                                 const CGSize &screenSize,
                                 const BOOL shouldGenerateComponentReferences,
                                 DComponentReferenceSourceUUID *const systemSourceUUID,
                                 NSMutableDictionary<NSString *, id<DEPatchMain>> *externalComponentsUsed,
                                 NSError **error) const
{
  DIdentifierMutableDictionary<DEValue *> *values = [DIdentifierMutableDictionary new];

  NSArray<DEPortModel *> *inputs = diamond::NSArrayWriter(inputs_, [this](const _DTPortInternal &i) {
    std::optional<Value> v = folly::get_optional<std::optional>(inputDefaultValues_, i.port().tag);
    return _portModelFromTestPort(i, v);
  });

  NSArray<DEPortModel *> *outputs = diamond::NSArrayWriter(outputs_, [this](const _DTPortInternal &o) {
    std::optional<Value> v = folly::get_optional<std::optional>(outputDefaultValues_, o.port().tag);
    return _portModelFromTestPort(o, v);
  });

  const auto isLayerType = hasLayers();

  // If we want to generate component references AND the preference is enabled, then generate one here.
  // This exists so that we can generate components without these for migration tests.
  DComponentReference *componentReference = nil;
  if (componentReference_) {
    componentReference = componentReference_;
  } else if (shouldGenerateComponentReferences) {
    if (fromSystem_) {
      // For tests, external components get a fully generated component reference. This may need to be
      // more precised depending on what we are testing, since the MainUUID could be shared with other
      // versions of this and the SourceUUID could use DComponentReferenceMigratedExternalComponentSourceUUID()
      // if we know that this is migrated, but for most tests, just having this be fully filled out
      // should be sufficient.
      componentReference = [[DComponentReference alloc]
        initWithMainUUID:_mainUUIDForPrototype(prototype())
              sourceUUID:(systemSourceUUID ?: [DComponentReferenceSourceUUID generate])versionUUID
                        :[DComponentReferenceVersionUUID generate]
         legacyPrototype:nil];
    } else {
      componentReference = [[DComponentReference alloc] initWithMainUUID:_mainUUIDForPrototype(prototype())
                                                              sourceUUID:[DComponentReferenceSourceUUID empty]
                                                             versionUUID:[DComponentReferenceVersionUUID generate]
                                                         legacyPrototype:nil];
    }
  } else {
    // Nothing specified and not desired to be generated.
    componentReference = [DComponentReference emptyButShouldBeComponentMain];
  }

  DEComponent *componentModel = _componentPatch(
    identifier_, prototype(), componentReference, diamond::toNSString(name_), isLayerType, inputs, outputs);

  NSMutableArray<DELayer *> *sublayerHierarchies = [NSMutableArray array];
  if (isLayerType) {
    // First Iterate through the layers in reverse order so you can write them in top-down order.
    for (auto it = subpatches_.rbegin(); it != subpatches_.rend(); ++it) {
      if (DTLayer *const sublayer = dynamic_cast<DTLayer *const>(it->get())) {
        componentModel = dePatchAndValues(
          l, mainComponents, screenSize, it->get(), componentModel, values, externalComponentsUsed, error);

        if (*error) {
          return nil;
        }

        [sublayerHierarchies addObject:sublayer->hierarchyModel()];
      }
    }
  }

  // Then go through the rest of the patches in regular order
  for (const auto &subpatch : subpatches_) {
    if (nullptr == dynamic_cast<DTLayer *const>(subpatch.get())) {
      componentModel = dePatchAndValues(
        l, mainComponents, screenSize, subpatch.get(), componentModel, values, externalComponentsUsed, error);

      if (*error) {
        return nil;
      }
    }
  }

  NSArray<DEConnectionModel *> *connectionsModel =
    diamond::NSArrayWriter(connections_, [componentModel](const DTConnection &connection) {
      return _connectionModelFromTestConnection(componentModel, connection);
    });

  if (componentModel.connections) {
    componentModel =
      [componentModel modelWithConnections:[componentModel.connections arrayByAddingObjectsFromArray:connectionsModel]];
  } else {
    componentModel = [componentModel modelWithConnections:connectionsModel];
  }

  if (isLayerType) {
    DELayer *hierarchyModel = [DELayer modelWithIdentifier:identifier_ sublayers:sublayerHierarchies maskedLayers:@[]];
    componentModel = [componentModel modelByUpdatingLayerHierarchyRoot:hierarchyModel];
  }

  DEPatchEditorData *ed = componentModel.editorData ?: [DEPatchEditorData editorDataWithPosition:CGPointZero];
  DECanvasEditorData *canvasEditorData =
    [[DECanvasEditorData alloc] initWithIdentifier:componentModel.identifier
                                          position:CGPointMake(metadataPosition_.x, metadataPosition_.y)
                                     resizableSize:CGSizeMake(metadataSize_.width.value, metadataSize_.height.value)];

  componentModel = [componentModel modelByApplyingEditorData:[ed withCanvasEditorData:canvasEditorData]];

  componentModel = _connectLocalBroadcastersAndReceivers(componentModel);

  return [DEComponentAndValues mainComponentModelWithFilteredStaticValuesFromPatch:componentModel
                                                                 changedPortValues:nil
                                                              baseStaticPortValues:values.immutableCopy
                                                            generateNewIdentifiers:NO];
}

ID DTMainComponent::identifier() const
{
  return identifier_;
}

bool DTMainComponent::idHasBeenGenerated() const
{
  return autoGenIdentifier_;
}

NSString *DTMainComponent::prototype() const
{
  return [NSString stringWithFormat:@"%s.%s", prototypePrefix_.c_str(), name_.c_str()];
}

void DTMainComponent::overridePrototypePrefix(std::string prototypePrefix)
{
  prototypePrefix_ = std::move(prototypePrefix);
}

bool DTMainComponent::isSystemComponent() const
{
  return fromSystem_;
}

const std::string &DTMainComponent::name() const
{
  return name_;
}

const std::vector<std::shared_ptr<DTPatch>> &DTMainComponent::subpatches() const
{
  return subpatches_;
}

const std::vector<DTConnection> &DTMainComponent::connections() const
{
  return connections_;
}

const std::vector<_DTPortInternal> &DTMainComponent::inputs() const
{
  return inputs_;
}

const std::vector<_DTPortInternal> &DTMainComponent::outputs() const
{
  return outputs_;
}

const std::vector<DTMainComponent> &DTMainComponent::childComponents(void) const
{
  return childComponents_;
}

void DTMainComponent::addChildComponent(const DTMainComponent &childComponent)
{
  return childComponents_.push_back(childComponent);
}

#pragma mark - Basic Layer (main) Component

DTBasicLayerComponent::DTBasicLayerComponent(std::string key, ID identifier, ID groupID)
  : DTMainComponent(key, identifier)
{
  group = std::make_shared<DTGroup>(groupID);
  this->subpatches_.emplace_back(group);

  this->input(DTCommonPorts::ENABLE)
    .input(DTCommonPorts::POSITION)
    .input(DTCommonPorts::POSITION_TYPE)
    .input(DTCommonPorts::ANCHOR)
    .connect(
      {.from = {.patch = this->identifier_, .port = "Enable"}, .to = {.patch = group->identifier(), .port = "Enable"}})
    .connect(
      {.from = {.patch = this->identifier_, .port = "Anchor"}, .to = {.patch = group->identifier(), .port = "Anchor"}})
    .connect({.from = {.patch = this->identifier_, .port = "Position"},
              .to = {.patch = group->identifier(), .port = "Position"}})
    .connect({.from = {.patch = this->identifier_, .port = "Position Type"},
              .to = {.patch = group->identifier(), .port = "Position Type"}});
}

DTBasicLayerComponent &DTBasicLayerComponent::size(const DTSize &s)
{
  *group = group->size(s);
  return *this;
}

DTBasicLayerComponent &DTBasicLayerComponent::layout(const DTLayoutInfo &l)
{
  *group = group->layout(l);
  return *this;
}

DTBasicLayerComponent &DTBasicLayerComponent::componentReference(DComponentReference *const componentReference)
{
  componentReference_ = componentReference;
  return *this;
}

DTBasicLayerComponent &DTBasicLayerComponent::sublayerContainer(void)
{
  return sublayerContainer(DTSublayerContainer());
}

DTBasicLayerComponent &DTBasicLayerComponent::sublayerContainer(const DTSublayerContainer &p)
{
  // Append to name of component to get virtual sublayer name.
  std::string virtualSublayerName = name() + "VirtualSublayer";

  // Create Virtual Sublayer main component and register as a child.
  DTVirtualSublayerComponent virtualSublayer = DTVirtualSublayerComponent(virtualSublayerName);
  for (const auto &inputPair : p.virtualInputs_) {
    virtualSublayer.input(inputPair.first, inputPair.second);
  }
  for (const auto &outputPair : p.virtualOutputs_) {
    virtualSublayer.output(outputPair.first, outputPair.second);
  }
  addChildComponent(virtualSublayer);

  // Copy placeholder, add instance of virtual sublayer as sublayer and add as sublayer in this component.
  DTSublayerContainer placeholderLayer = p;
  // DTSublayerContainer removes child method to avoid people adding children on the outside,
  // so cast to parent class DTGroup to be able to add the child here only.
  dynamic_cast<DTGroup *>(&placeholderLayer)->child(DTVirtualSublayerComponentInstance(virtualSublayerName));
  sublayer(placeholderLayer);

  return *this;
}

#pragma mark - System

DTSystem &DTSystem::systemSourceUUID(DComponentReferenceSourceUUID *const systemSourceUUID)
{
  systemSourceUUID_ = systemSourceUUID;
  return *this;
}

DComponentReferenceSourceUUID *DTSystem::systemSourceUUID(void) const
{
  return systemSourceUUID_;
}

DTSystem &DTSystem::publicComponent(const DTMainComponent &c)
{
  DTMainComponent copy = c;
  copy.fromSystem(systemIdentifier_);
  publicComponents_.push_back(copy);

  return *this;
}

DESystemInfoModel *DTSystem::deSystemInfoModel() const
{
  NSString *systemIdentifierString = diamond::toNSString(systemIdentifier_);
  auto *const semanticVersion = [[DESystemSemanticVersionModel alloc] initWithMajor:1 minor:0 revision:0];
  return [DESystemInfoModel newWithName:systemIdentifierString
                    detailedDescription:@""
                                 author:@"Your friends at Origami"
                        semanticVersion:semanticVersion
                               systemID:systemIdentifierString
                         legacySystemID:nil
                            packageName:@""
                                 colors:nil
                             textStyles:nil
                      iconImagesByScale:{ }
                 thumbnailImagesByScale: {}];
}

static DEExternalComponent *_externalComponent(const DTMainComponent &c,
                                               DEPatchLibrary *const l,
                                               NSDictionary<NSString *, DEComponentAndValues *> *const components,
                                               const BOOL shouldGenerateComponentReferences,
                                               DComponentReferenceSourceUUID *const systemSourceUUID,
                                               const std::string &systemIdentifier,
                                               NSError **error)
{
  NSMutableDictionary<NSString *, DEExternalComponent *> *directDependencies = [NSMutableDictionary new];
  NSMutableDictionary<NSString *, DEComponentAndValues *> *componentsPlusDirectDependencies = [components mutableCopy];

  // Recurse to build out direct dependencies first and include them in what we can access to build our components.
  if (!c.childComponents().empty()) {
    std::vector<DTMainComponent> orderedDirectDependencies = orderedComponentsByDependencies(c.childComponents());
    for (auto d : orderedDirectDependencies) {
      // Avoid changing the prototype of virtual sublayer.
      if (!prototypes::isVirtualSublayerPrototype(diamond::fromNSString(d.prototype()))) {
        d.fromSystem(systemIdentifier);
      }

      auto *const directDependency = _externalComponent(
        d, l, components, shouldGenerateComponentReferences, systemSourceUUID, systemIdentifier, error);
      directDependencies[directDependency.component.prototype] = directDependency;
      componentsPlusDirectDependencies[directDependency.component.prototype] = directDependency.container;
    }
  }

  auto *const componentAndValues = c.deMainComponent(
    l, componentsPlusDirectDependencies, CGSizeZero, shouldGenerateComponentReferences, systemSourceUUID, nil, error);
  if (*error) {
    return nil;
  }

  return [[DEExternalComponent alloc] initWithContainer:componentAndValues directDependencies:directDependencies];
}

NSArray<DEExternalComponent *> *
DTSystem::deComponents(DEPatchLibrary *const l, const BOOL shouldGenerateComponentReferences, NSError **error) const
{
  std::vector<DTMainComponent> orderedMainComponents = orderedComponentsByDependencies(publicComponents_);

  NSMutableDictionary<NSString *, DEComponentAndValues *> *allComponents = [NSMutableDictionary new];
  NSMutableArray<DEExternalComponent *> *externalComponents = [NSMutableArray new];

  DComponentReferenceSourceUUID *const sourceUUID = systemSourceUUID() ?: [DComponentReferenceSourceUUID generate];

  for (const auto &c : orderedMainComponents) {
    auto *const externalComponent =
      _externalComponent(c, l, allComponents, shouldGenerateComponentReferences, sourceUUID, systemIdentifier_, error);

    allComponents[externalComponent.component.prototype] = externalComponent.container;
    if (!externalComponent.component.isLocalComponent) {
      [externalComponents addObject:externalComponent];
    }
  }

  return [externalComponents copy];
}

#pragma mark - Composition

DTComposition &DTComposition::device(const DTDevice &d)
{
  device_ = d;
  return *this;
}

DTDevice DTComposition::device() const
{
  return device_;
}

DTComposition &DTComposition::connect(const DTConnection &c)
{
  updateConnection(c, connections_, subpatches_);
  return *this;
}

DTComposition &DTComposition::mainComponent(const DTMainComponent &c)
{
  mainComponents_.push_back(c);
  // Add any child components that this component generates recursively.
  for (const auto &childComponent : c.childComponents()) {
    mainComponent(childComponent);
  }
  return *this;
}

DTComposition &DTComposition::componentSourceUUID(ComponentReference::SourceUUID uuid)
{
  componentReferenceSourceUUID_ = std::move(uuid);
  return *this;
}

const ComponentReference::SourceUUID &DTComposition::componentSourceUUID(void) const
{
  return componentReferenceSourceUUID_;
}

DEComposition *DTComposition::deCompositionAndValues(DEPatchLibrary *const l,
                                                     const BOOL shouldGenerateComponentReferences,
                                                     DIdentifierMutableDictionary<DEValue *> *values,
                                                     NSError **error) const
{
  NSMutableDictionary<NSString *, id<DEPatchMain>> *externalComponentsUsed = [NSMutableDictionary dictionary];

  NSDictionary<NSString *, DEComponentAndValues *> *components = convertComponentsToPatchAndValues(
    mainComponents_, l, device_.screenSize, shouldGenerateComponentReferences, values, externalComponentsUsed, error);

  NSMutableArray<DELayer *> *sublayerHierarchies = [NSMutableArray array];

  DERoot *rootModel = [DERoot rootWithIdentifier:identifier_ patchGraph:nil layerHierarchy:nil];

  // First add all the layers in reverse order
  for (auto it = subpatches_.rbegin(); it != subpatches_.rend(); ++it) {
    if (DTLayer *const layer = dynamic_cast<DTLayer *const>(it->get())) {
      rootModel = dePatchAndValues(
        l, components, device_.screenSize, it->get(), rootModel, values, externalComponentsUsed, error);

      if (*error) {
        return nil;
      }

      [sublayerHierarchies addObject:layer->hierarchyModel()];
    }
  }

  DELayer *hierarchyModel = [DELayer modelWithIdentifier:identifier_ sublayers:sublayerHierarchies maskedLayers:@[]];

  rootModel = [rootModel modelByUpdatingLayerHierarchyRoot:hierarchyModel];

  // Then go through the rest of the patches in regular order
  for (const auto &subpatch : subpatches_) {
    if (nullptr == dynamic_cast<DTLayer *const>(subpatch.get())) {
      rootModel = dePatchAndValues(
        l, components, device_.screenSize, subpatch.get(), rootModel, values, externalComponentsUsed, error);

      if (*error) {
        return nil;
      }
    }
  }

  NSArray<DEConnectionModel *> *connectionsModel =
    diamond::NSArrayWriter(connections_, [rootModel](const DTConnection &connection) {
      return _connectionModelFromTestConnection(rootModel, connection);
    });

  if (rootModel.patchGraph.connections) {
    rootModel = [rootModel
      modelWithConnections:[rootModel.patchGraph.connections arrayByAddingObjectsFromArray:connectionsModel]];
  } else {
    rootModel = [rootModel modelWithConnections:connectionsModel];
  }

  rootModel = _connectLocalBroadcastersAndReceivers(rootModel);

  NSDictionary<NSString *, DEComponent *> *componentContainers =
    [components mapObjects:^id(NSString *key, DEComponentAndValues *obj, BOOL *stop) {
      return obj.component;
    }];

  NSDictionary<NSString *, DEExternalComponent *> *legacyExternalComponents = [externalComponentsUsed
    mapObjects:^DEExternalComponent *(NSString *_Nonnull key, id<DEPatchMain> _Nonnull value, BOOL *_Nonnull stop) {
      DEExternalComponent *externalComponent = DESafeCastToClass(value, DEExternalComponent);
      assert(externalComponent);
      return externalComponent;
    }];

  DEComposition *composition =
    [[DEComposition alloc] initWithRoot:rootModel
               legacyDocumentComponents:componentContainers
               legacyExternalComponents:legacyExternalComponents
                    componentSourceUUID:[DComponentReferenceSourceUUID
                                          newWithUUID:diamond::toNSString(componentReferenceSourceUUID_)]];
  composition = [DEVirtualPortSyncer syncComposition:composition];

  { // Add the ordered components to the root editor data.
    NSMutableOrderedSet<NSString *> *updatedOrderedComponents = [NSMutableOrderedSet new];
    for (const auto &mc : mainComponents_) {
      if (mc.hasLayers() && !mc.isSystemComponent()) {
        [updatedOrderedComponents addObject:mc.prototype()];
      }
    }

    DERoot *updatedRoot = composition.root;
    updatedRoot = [updatedRoot
      modelByApplyingEditorData:[updatedRoot.editorData withDocumentComponentOrdering:[updatedOrderedComponents copy]]];

    composition = [composition compositionWithRoot:updatedRoot];
  }

  return composition;
}

DTCompositionAndValues DTComposition::buildCompositionAndValues(DEPatchLibrary *const l,
                                                                const BOOL shouldGenerateComponentReferences,
                                                                NSError **error)
{
  DIdentifierMutableDictionary<DEValue *> *values = [DIdentifierMutableDictionary new];

  // Error can be null, so pass a non-null error down to helpers so we don't have to do null checks everywhere.
  NSError *outError = nil;

  DEComposition *composition = deCompositionAndValues(l, shouldGenerateComponentReferences, values, &outError);

  if (error && outError) {
    *error = outError;
  }

  return {
    .composition = composition,
    .values = values.immutableCopy,
  };
}

#pragma mark - Error

NSError *DTError(NSString *format, ...)
{
  va_list args;
  va_start(args, format);
  NSString *description = [[NSString alloc] initWithFormat:format arguments:args];
  va_end(args);

  NSDictionary *userInfo = @ {
    NSLocalizedDescriptionKey : description,
  };

  return [NSError errorWithDomain:@"com.facebook.DiamondTest" code:1 userInfo:userInfo];
}

#pragma mark - Comparison

/**
 We use a map of sets when trying to figure out which identifier corresponds to another.
 In many cases we can have several possible matches (that's why the map has a set and not just one element)

 After building this matches, if we can determine one of the unknowns
 we can update the rest of the map where that variable was used, in order to reduce the search scope for those other elements.
 example:

 Imagine that X1 can have three different matches
 X1 => {Y1, Y2, Y3}

 This means this array should have something like this:

 X1 => {Y1, Y2, Y3}
 X2 => {Y1, Y2, Y3}
 X3 => {Y1, Y2, Y3}

 Otherwise the cardinality would be wrong...

 Now, when we figure out that X1 => {Y2}
 We can remove Y2 from any of the other possible matches
 X2 => {Y1, Y3}
 X3 => {Y1, Y3}

 @param ini The left side of the map, in this example X1
 @param val The one element on the right side of the map, in this case Y2
 @param map to be updated.
 */
static void _updateMapWithFoundIdentifier(ID ini, ID val, std::map<ID, std::set<ID>> &map)
{
  std::set<ID> currentSet = map[ini];

  if (currentSet.size() > 1) {
    map[ini] = {val};
    currentSet.erase(val);

    for (auto &element : map) {
      std::set<ID> &s1 = element.second;
      if (s1.count(val)) {
        s1.erase(val);
      }
    }
  }
}

static bool _compareHierarchies(DELayer *a, DELayer *b, std::map<ID, std::set<ID>> &map)
{
  if ((a.sublayers.count != b.sublayers.count) || (a.maskedLayers.count != b.maskedLayers.count)) {
    NSLog(@"sublayers/maskedlayers don't match");
    return false;
  }

  for (NSUInteger s = 0; s < a.sublayers.count; s++) {
    DELayer *sa = a.sublayers[s];
    DELayer *sb = b.sublayers[s];

    map.emplace(sa.identifier, std::set<ID> {sb.identifier});

    if (!_compareHierarchies(sa, sb, map)) {
      return false;
    }
  }

  for (NSUInteger m = 0; m < a.maskedLayers.count; m++) {
    DELayer *ma = a.maskedLayers[m];
    DELayer *mb = b.maskedLayers[m];

    map.emplace(ma.identifier, std::set<ID> {mb.identifier});

    if (!_compareHierarchies(ma, mb, map)) {
      return false;
    }
  }

  return true;
}

static BOOL _comparePort(DEPortModel *portModel, const DTPort &port)
{
  const BOOL isNameEq = [portModel.name isEqualToString:diamond::toNSString(port.name)];
  if (!isNameEq) {
    return NO;
  }

  const BOOL isTypeEq = (portModel.typeInfo.type == static_cast<DEValueType>(port.type));
  if (!isTypeEq) {
    return NO;
  }

  BOOL isPortTagEq = YES;
  if (port.tag != IDInvalid) {
    isPortTagEq = port.tag == portModel.tag;
  }

  if (!isPortTagEq) {
    return NO;
  }

  return YES;
}

static BOOL
_comparePorts(NSArray<DEPortModel *> *const portsModel, const std::vector<_DTPortInternal> &ports, NSString *prefix)
{
  if (portsModel.count != ports.size()) {
    NSLog(@"Number of %@ don't match", prefix);
    return NO;
  }

  // The order of inputs and outputs matter.
  for (NSUInteger i = 0; i < portsModel.count; i++) {
    DEPortModel *portModel = portsModel[i];
    DTPort port = ports[i].port();

    if (!_comparePort(portModel, port)) {
      NSLog(@"%@ don't match", prefix);
      return NO;
    }
  }

  return YES;
}

BOOL DTComposition::checkLayerHierarchy_(DELayer *const layerHierarchy,
                                         const ID identifier,
                                         const std::vector<std::shared_ptr<DTPatch>> &subpatches,
                                         std::vector<std::shared_ptr<DTPatch>> &totalSubpatches,
                                         std::map<ID, std::set<ID>> &mapIDToPossiblePatchesID)
{
  NSMutableArray<DELayer *> *sublayerHierarchies = [NSMutableArray array];
  totalSubpatches.insert(totalSubpatches.end(), subpatches.begin(), subpatches.end());

  // Iterate in reverse order so you can write them in top-down order.
  for (auto it = subpatches.rbegin(); it != subpatches.rend(); ++it) {
    const auto &sub = it->get();
    DTLayer *const layer = dynamic_cast<DTLayer *const>(sub);
    if (layer) {
      auto l = layer->flattenedPatchList();
      totalSubpatches.insert(totalSubpatches.end(), l.begin(), l.end());
      [sublayerHierarchies addObject:layer->hierarchyModel()];
    }
  }

  DELayer *hierarchyModel = [DELayer modelWithIdentifier:identifier sublayers:sublayerHierarchies maskedLayers:@[]];

  return _compareHierarchies(hierarchyModel, layerHierarchy, mapIDToPossiblePatchesID);
}

NSArray<DEPatchInstance *> *
DTComposition::matchingPatchesWithValues_(DTPatch *const testPatch,
                                          NSArray<DEPatchInstance *> *const patches,
                                          NSDictionary<NSNumber *, DEValue *> *const portValues)
{
  BOOL (^compareTagValueBlock)(
    DEValue *v, DEIdentifier tag, DEPatchInstance *p, NSDictionary<NSNumber *, DEValue *> *values) =
    ^BOOL(DEValue *value, DEIdentifier tag, DEPatchInstance *patch, NSDictionary<NSNumber *, DEValue *> *values) {
      const auto port = [patch findInputPortWithTag:tag];
      return [value isKindOfEqual:values[@(port.identifier)]];
    };

  DTLayer *const layer = dynamic_cast<DTLayer *const>(testPatch);

  return [patches objectsPassingTest:^BOOL(DEPatchInstance *patch, NSUInteger idx, BOOL *stop) {
    for (auto const &tagVal : testPatch->pendingInputsByTag()) {
      if (!compareTagValueBlock([DEValue valueWithWireValue:tagVal.second], tagVal.first, patch, portValues)) {
        return NO;
      }
    }

    for (auto const &nameVal : testPatch->pendingInputsByName()) {
      const auto port = [DEPortModelArraySearchTest findPortWithCaseInsensitiveNameAndStrippedWhitespaces:nameVal.first
                                                                                                  inPorts:patch.inputs];
      if (nil == port) {
        return NO;
      }

      if (![[DEValue valueWithWireValue:nameVal.second] isEqualToDEValue:portValues[@(port.identifier)]]) {
        return NO;
      }
    }

    for (auto const &indexVal : testPatch->pendingInputsByIndex()) {
      const auto port = patch.inputs[indexVal.first];
      if (nil == port) {
        return NO;
      }

      if (![[DEValue valueWithWireValue:indexVal.second] isEqualToDEValue:portValues[@(port.identifier)]]) {
        return NO;
      }
    }

    if (layer) {
      if (layer->layerInfo().position.has_value()) {
        const auto position = layer->layerInfo().position.value();
        if (position.isRelative()) {
          if (!compareTagValueBlock([DEValue valueWithInteger:static_cast<DEInteger>(PositionType::RELATIVE)],
                                    DELayerPortTag::PositionType,
                                    patch,
                                    portValues)) {
            return NO;
          }
        } else {
          const auto positionPort = [patch findInputPortWithTag:DELayerPortTag::Position];
          DEValue *posVal = portValues[@(positionPort.identifier)];
          if (!(posVal.floatVec2Value.x == position.x && posVal.floatVec2Value.y == position.y)) {
            return NO;
          }
        }
      }

      if (layer->layerInfo().size.has_value()) {
        const auto size = layer->layerInfo().size.value();
        if (!compareTagValueBlock([DEValue valueWithDimensionVec2:diamond::test::dimensionVec2FromSize(size)],
                                  DELayerPortTag::Size,
                                  patch,
                                  portValues)) {
          return NO;
        }
      }

      if (layer->layerInfo().anchor.has_value()) {
        const auto anchor = layer->layerInfo().anchor.value();
        if (!compareTagValueBlock(
              [DEValue valueWithFloatVec2: {anchor.x, anchor.y}], DELayerPortTag::Anchor, patch, portValues)) {
          return NO;
        }
      }

      if (layer->transform().rotation.has_value()) {
        if (!compareTagValueBlock([DEValue valueWithFloatVec3: {0, 0, layer->transform().rotation.value()}],
                                  DELayerPortTag::Rotation,
                                  patch,
                                  portValues)) {
          return NO;
        }
      }

      if (layer->transform().scale.has_value()) {
        if (!compareTagValueBlock(
              [DEValue valueWithFloat:layer->transform().scale.value()], DELayerPortTag::Scale, patch, portValues)) {
          return NO;
        }
      }

      if (layer->transform().pivot.has_value()) {
        const auto pivot = layer->transform().pivot.value();
        if (!compareTagValueBlock(
              [DEValue valueWithFloatVec2: {pivot.x, pivot.y}], DELayerPortTag::Pivot, patch, portValues)) {
          return NO;
        }
      }

      if (layer->layoutInfo().enable) {
        if (!compareTagValueBlock([DEValue valueWithBool:true], DELayerPortTag::FlexLayoutEnabled, patch, portValues)) {
          return NO;
        }
      }

      if (layer->layoutInfo().direction.has_value()) {
        const auto direction = layer->layoutInfo().direction.value();
        if (!compareTagValueBlock([DEValue valueWithInteger:static_cast<DEInteger>(direction)],
                                  DELayerPortTag::FlexDirection,
                                  patch,
                                  portValues)) {
          return NO;
        }
      }

      if (layer->layoutInfo().alignment.has_value()) {
        const auto alignment = diamond::test::alignmentToFloatVec2(layer->layoutInfo().alignment.value());
        if (!compareTagValueBlock([DEValue valueWithFloatVec2: {alignment.x, alignment.y}],
                                  DELayerPortTag::FlexAlignItems,
                                  patch,
                                  portValues)) {
          return NO;
        }
      }

      if (layer->layoutInfo().spacing.has_value()) {
        const auto spacing = layer->layoutInfo().spacing.value();
        if (!compareTagValueBlock(
              [DEValue valueWithSpacingVec2:spacing], DELayerPortTag::FlexSpacing, patch, portValues)) {
          return NO;
        }
      }

      if (layer->layoutInfo().padding.has_value()) {
        const auto padding = layer->layoutInfo().padding.value();
        if (!compareTagValueBlock([DEValue valueWithFloatVec4: {padding.x, padding.y, padding.z, padding.w}],
                                  DELayerPortTag::FlexPadding,
                                  patch,
                                  portValues)) {
          return NO;
        }
      }
    }
    return YES;
  }];
}

BOOL DTComposition::compareSubpatches_(NSArray<DEPatchInstance *> *const subpatches,
                                       std::vector<std::shared_ptr<DTPatch>> testSubpatches,
                                       std::map<ID, std::set<ID>> &mapIDToPossiblePatchesID,
                                       NSDictionary<NSNumber *, DEValue *> *const portValues)
{
  NSUInteger supplementalPatches = 0;

  // subpatches is an array, but the order doesn't really matter.
  for (const auto &sub : testSubpatches) {
    auto layerSet = folly::get_optional<std::optional>(mapIDToPossiblePatchesID, sub->identifier());
    ID mappedLayerID = IDInvalid;
    if (layerSet.has_value() && layerSet.value().size() == 1) {
      mappedLayerID = *layerSet.value().begin();
    }

    DTLayer *const layer = dynamic_cast<DTLayer *const>(sub.get());
    if (layer && mappedLayerID == IDInvalid) {
      NSLog(@"layer could not be mapped to a patch");
      return NO;
    }

    DTBinding *const binding = dynamic_cast<DTBinding *const>(sub.get());
    if (binding) {
      if (binding->location().componentIndex.has_value()) {
        // We need to add a count for the hidden vec patch if the binding is connected to only one component.
        // TODO(54645576): If the vecport already exist we should be able to handle that case and don't increment the count.
        supplementalPatches += 1;
      }
    }

    NSArray<DEPatchInstance *> *patches =
      [subpatches objectsPassingTest:^BOOL(DEPatchInstance *obj, NSUInteger idx, BOOL *stop) {
        if (!sub->idHasBeenGenerated()) {
          // If an ID was passed try to match it exactly.
          return obj.identifier == sub->identifier();
        } else if (mappedLayerID != IDInvalid) {
          // When we have a mapped layer we should use it.
          return obj.identifier == mappedLayerID;
        } else {
          // If ID was not provided, then return all matches by prototype.
          return ([obj.prototype isEqualToString:sub->prototype()]);
        }
      }];

    // If we have port values then use them to try to find a closer match.
    if (portValues) {
      NSArray<DEPatchInstance *> *patchesBeforeFilteringWithPortValues = patches;
      patches = matchingPatchesWithValues_(sub.get(), patches, portValues);
      if (patches.count == 0 && patchesBeforeFilteringWithPortValues.count > 0) {
        NSLog(@"No patches matching port values found");
      }
    }

    if (patches.count < 1) {
      NSLog(@"patch not found");
      return NO;
    } else if (patches.count > 1 && (!sub->idHasBeenGenerated() || mappedLayerID != IDInvalid)) {
      NSLog(@"Error more than one match with explicit ID");
      return NO;
    }

    if (mappedLayerID == IDInvalid) {
      NSSet<DEPatchInstance *> *possibleSubpatchesSet = [NSSet setWithArray:patches];
      mapIDToPossiblePatchesID.emplace(
        sub->identifier(),
        diamond::NSSetReader<std::set<ID>>(possibleSubpatchesSet, [](DEPatchInstance *m) { return m.identifier; }));
    }
  }

  if (subpatches.count != testSubpatches.size() + supplementalPatches) {
    NSLog(@"Number of subpatches don't match");
    return NO;
  }

  return YES;
}

static NSArray<id<DEPatchTestInterface>> *
_filterAvailablePatchesByPortName(NSArray<id<DEPatchTestInterface>> *const patches, const std::string portName)
{
  NSArray<id<DEPatchTestInterface>> *resultPatches = patches;
  if (patches.count != 1 && !portName.empty()) {
    resultPatches = [patches objectsPassingTest:^BOOL(id<DEPatchTestInterface> patchObj, NSUInteger idx, BOOL *stop) {
      if ([DEPortModelArraySearchTest findPortWithCaseInsensitiveNameAndStrippedWhitespaces:portName
                                                                                    inPorts:patchObj.outputs]) {
        return YES;
      }

      if ([DEPortModelArraySearchTest findPortWithCaseInsensitiveNameAndStrippedWhitespaces:portName
                                                                                    inPorts:patchObj.inputs]) {
        return YES;
      }

      return NO;
    }];
  }

  return resultPatches;
}

static NSArray<id<DEPatchTestInterface>> *_filterAvailablePatchesByTag(NSArray<id<DEPatchTestInterface>> *const patches,
                                                                       const ID tag)
{
  if (patches.count != 1 && tag != IDInvalid) {
    NSArray<id<DEPatchTestInterface>> *newPatches =
      [patches objectsPassingTest:^BOOL(id<DEPatchTestInterface> patchObj, NSUInteger idx, BOOL *stop) {
        auto outputObj =
          [patchObj.outputs de_firstObjectPassingTest:^BOOL(DEPortModel *portObj, NSUInteger portIdx, BOOL *portStop) {
            return (portObj.tag == tag);
          }];
        if (outputObj) {
          return YES;
        }

        auto inputObj =
          [patchObj.inputs de_firstObjectPassingTest:^BOOL(DEPortModel *portObj, NSUInteger portIdx, BOOL *portStop) {
            return (portObj.tag == tag);
          }];
        if (inputObj) {
          return YES;
        }

        return NO;
      }];
    return newPatches;
  }
  return patches;
}

static NSArray<id<DEPatchTestInterface>> *
_filterAvailablePatchesOnConnectionLocation(NSArray<id<DEPatchTestInterface>> *const patches,
                                            const DTConnectionLocation &loc)
{
  NSArray<id<DEPatchTestInterface>> *newPatches = _filterAvailablePatchesByTag(patches, loc.tag);
  return _filterAvailablePatchesByPortName(newPatches, loc.port);
}

static NSArray<id<DEPatchTestInterface>> *_possiblePatchesThatMatchConnectionLocation(
  DEPatchContainer *const root, const DTConnectionLocation &loc, std::map<ID, std::set<ID>> &mapIDToPossiblePatchesID)
{
  auto layerSet = folly::get_optional<std::optional>(mapIDToPossiblePatchesID, loc.patch);
  if (!layerSet.has_value()) {
    NSLog(@"Connection could not retrieve patch (source/dest)");
    return nil;
  }

  NSArray<id<DEPatchTestInterface>> *patches;
  const auto setCount = layerSet.value().size();
  if (setCount == 0) {
    NSLog(@"Connection could not retrieve patch (source/dest)");
    return nil;
  } else if (setCount == 1) {
    // All good if we only have one.
    // just fill the patches array with either the current component or a subpatch
    ID patchID = *layerSet.value().begin();
    if (patchID == root.identifier) {
      patches = @[ root ];
    } else {
      if (auto tmpPatch = [root.patchGraph findPatchWithIdentifier:patchID]) {
        patches = @[ tmpPatch ];
      } else {
        NSLog(@"Patch not found");
        return nil;
      }
    }
  } else {
    // If we have more than one, try to find a closer match.
    patches = [root.patchGraph.patches objectsPassingTest:^BOOL(DEPatchInstance *obj, NSUInteger idx, BOOL *stop) {
      return layerSet.value().count(obj.identifier) > 0;
    }];

    patches = _filterAvailablePatchesOnConnectionLocation(patches, loc);

    if (patches.count == 0) {
      NSLog(@"No patch found for connection");
      return nil;
    } else if (patches.count == 1) {
      // Great, now we can update the mapset.
      _updateMapWithFoundIdentifier(loc.patch, patches.firstObject.identifier, mapIDToPossiblePatchesID);
    }
  }

  return patches;
}

static BOOL
_patchMapHasOneMemberMatchingConnection(NSDictionary<NSNumber *, id<DEPatchTestInterface>> *const patchesMap,
                                        const DEIdentifier patchID,
                                        const DEIdentifier portID,
                                        const ID tag,
                                        const std::string &port)
{
  if (auto patch = patchesMap[@(patchID)]) {
    auto portObj = [DEPortModelArraySearch findPortByIdentifier:portID inPorts:patch.inputs];
    if (nil == portObj) {
      portObj = [DEPortModelArraySearch findPortByIdentifier:portID inPorts:patch.outputs];
    }

    if (tag != IDInvalid) {
      return (portObj.tag == tag);
    }

    if (!port.empty()) {
      return diamond::test::caseInsensitiveCompare(port, diamond::fromNSString(portObj.name));
    }
  }
  return NO;
}

static BOOL _compareConnections(DEPatchContainer *const container,
                                const std::vector<DTConnection> &testConnections,
                                std::map<ID, std::set<ID>> &mapIDToPossiblePatchesID)
{
  for (const auto &connection : testConnections) {
    NSArray<id<DEPatchTestInterface>> *fromPatches =
      _possiblePatchesThatMatchConnectionLocation(container, connection.from, mapIDToPossiblePatchesID);
    NSArray<id<DEPatchTestInterface>> *toPatches =
      _possiblePatchesThatMatchConnectionLocation(container, connection.to, mapIDToPossiblePatchesID);

    if (fromPatches.count == 0 || toPatches.count == 0) {
      return NO;
    }

    NSDictionary<NSNumber *, id<DEPatchTestInterface>> *fromPatchesMap =
      [NSDictionary dictionaryWithObjects:fromPatches
                                  forKeys:[fromPatches map:^id(id<DEPatchTestInterface> obj) {
                                    return @(obj.identifier);
                                  }]];

    NSDictionary<NSNumber *, id<DEPatchTestInterface>> *toPatchesMap =
      [NSDictionary dictionaryWithObjects:toPatches
                                  forKeys:[toPatches map:^id(id<DEPatchTestInterface> obj) {
                                    return @(obj.identifier);
                                  }]];

    NSArray<DEConnectionModel *> *connections =
      [container.patchGraph.connections objectsPassingTest:^BOOL(DEConnectionModel *obj, NSUInteger idx, BOOL *stop) {
        BOOL fromHasMatches = _patchMapHasOneMemberMatchingConnection(
          fromPatchesMap, obj.fromPatch, obj.fromPort, connection.from.tag, connection.from.port);
        BOOL toHasMatches = _patchMapHasOneMemberMatchingConnection(
          toPatchesMap, obj.toPatch, obj.toPort, connection.to.tag, connection.to.port);
        return (fromHasMatches && toHasMatches);
      }];

    if (connections.count == 0) {
      NSLog(@"Connection not found");
      return NO;
    }
  }

  return YES;
}

BOOL DTComposition::compareMainComponent_(DEPatchContainer *const mainComponent,
                                          const DTMainComponent &testComponent,
                                          NSDictionary<NSNumber *, DEValue *> *const portValues)
{
  if (!testComponent.idHasBeenGenerated() && testComponent.identifier() != mainComponent.identifier) {
    NSLog(@"identifiers don't match");
    return NO;
  }

  std::map<ID, std::set<ID>> mapIDToPossiblePatchesID;

  // We need to add the component itself to the map, since the component can have a connection that refers to itself.
  mapIDToPossiblePatchesID.emplace(testComponent.identifier(), std::set<ID> {mainComponent.identifier});
  std::vector<std::shared_ptr<DTPatch>> totalSubpatches;

  // 1. Check the layer hierarchy...
  if (!checkLayerHierarchy_(mainComponent.layerHierarchy.root,
                            testComponent.identifier(),
                            testComponent.subpatches(),
                            totalSubpatches,
                            mapIDToPossiblePatchesID)) {
    NSLog(@"layer hierarchies don't match");
    return NO;
  }

  // 2. Check inputs & outputs
  if (!_comparePorts(mainComponent.inputs, testComponent.inputs(), @"inputs") ||
      !_comparePorts(mainComponent.outputs, testComponent.outputs(), @"outputs")) {
    return NO;
  }

  // 3. Check subpatches & values
  if (!compareSubpatches_(mainComponent.patchGraph.patches, totalSubpatches, mapIDToPossiblePatchesID, portValues)) {
    return NO;
  }

  // 4. Check connections.
  if (!_compareConnections(mainComponent, testComponent.connections(), mapIDToPossiblePatchesID)) {
    return NO;
  }

  // 5. Make sure the type (layer or patch) matches
  DEPatchType testComponentType = testComponent.hasLayers() ? DEPatchTypeLayer : DEPatchTypeNormal;
  if (mainComponent.type != testComponentType) {
    NSLog(@"The main components' types (layer or normal) don't match");
    return NO;
  }

  return YES;
}

BOOL DTComposition::equalsComposition(DEComposition *const c, NSDictionary<NSNumber *, DEValue *> *const portValues)
{
  // 1.- Check main components
  for (const auto &mc : mainComponents_) {
    // First try to find it by prototype.
    DEPatchContainer *compositionComponent = [c documentComponentWithPrototype:mc.prototype()];

    // If that fails, try to find it by name.
    if (compositionComponent == nil) {
      compositionComponent =
        [c.documentComponents.objectEnumerator de_firstObjectPassingTest:^BOOL(DEPatchContainer *obj) {
          return [obj.name isEqualToString:diamond::toNSString(mc.name())];
        }];
      if (compositionComponent) {
        remapMainComponentPrototype_.emplace(diamond::fromNSString(mc.prototype()),
                                             diamond::fromNSString(compositionComponent.prototype));
      }
    }

    if (compositionComponent == nil) {
      NSLog(@"Component not found");
      return NO;
    }

    if (!compareMainComponent_(compositionComponent, mc, portValues)) {
      return NO;
    }
  }

  std::map<ID, std::set<ID>> mapIDToPossiblePatchesID;
  std::vector<std::shared_ptr<DTPatch>> totalSubpatches;

  // 2.- Check the layer hierarchy...
  if (!checkLayerHierarchy_(
        c.root.layerHierarchy.root, identifier_, subpatches_, totalSubpatches, mapIDToPossiblePatchesID)) {
    NSLog(@"layer hierarchies don't match");
    return NO;
  }

  // 3. Check subpatches & values
  if (!compareSubpatches_(c.root.patchGraph.patches, totalSubpatches, mapIDToPossiblePatchesID, portValues)) {
    return NO;
  }

  // 4. Check connections.
  if (!_compareConnections(c.root, connections_, mapIDToPossiblePatchesID)) {
    return NO;
  }

  return YES;
}
