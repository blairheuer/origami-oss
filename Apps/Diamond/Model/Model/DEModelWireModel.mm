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

#import "DEModelWireModel.h"

#import <objc/runtime.h>

#import <DEReportObjC/DEReportObjC.h>
#import <EngineTypeAdapter/objc_interop.h>
#import <EngineTypeAdapter/unstructuredToObjc.h>
#import <Log/DLog.h>
#import <Model/DComponentReference+Utils.h>
#import <Model/DEColorKitModel.h>
#import <Model/DEColorStyleModel.h>
#import <Model/DEColorStyleModel+JSON.h>
#import <Model/DEColorUsageStyle.h>
#import <Model/DEConnectionModel+Utils.h>
#import <Model/DEFileMetadata+Utils.h>
#import <Model/DELayer.h>
#import <Model/DELayer+Utils.h>
#import <Model/DELayerHierarchy.h>
#import <Model/DEPatchAndValuesModel.h>
#import <Model/DEPatchEditorData+Utils.h>
#import <Model/DEPatchGraph.h>
#import <Model/DEPatchModel+Utils.h>
#import <Model/DEPortEditorData.h>
#import <Model/DEPortModel.h>
#import <Model/DEResourceInfo.h>
#import <Model/DEResourceInfo+Utils.h>
#import <Model/DEStyledSystemInfo.h>
#import <Model/DETextStyleCategory.h>
#import <Model/DETextStyleConfigModel.h>
#import <Model/DETextStyleModel.h>
#import <Model/DETypeInfo.h>
#import <Model/DETypeKitModel.h>
#import <Model/DETypeKitModel+JSON.h>
#import <Model/DEValue+WireDefs.h>
#import <Model/DEVariableValueItem.h>
#import <Model/NSNumber+DEIdentifier.h>
#import <Utils/DEEditorData.h>

#pragma clang diagnostic push
#pragma clang diagnostic ignored "-Wswitch-default"

#import <diamond/core/map.h>
#import <diamond/foundation/graph.h>
#import <diamond/foundation/graph_generated.h>
#import <diamond/utils/dflags.h>

#pragma clang diagnostic pop

#import "DECachedWirePatch.h"

static const char *kCachedWirePatchKey = "cachedWirePatchKey";

namespace diamond {
// editor <-> engine in just diamond

engine::Port wirePortFromPortModel(DEPortModel *port)
{
  engine::Port wirePort = {};
  wirePort.name = fromNSString(port.name);
  wirePort.identifier = port.identifier;
  wirePort.typeInfo = wireTypeInfoFromDETypeInfo(port.typeInfo);
  wirePort.tag = port.tag;

  wirePort.defaultValue =
    port.defaultValue ? port.defaultValue.wireValue : engine::Value::defaultValue(wirePort.typeInfo.type);

  wirePort.editorData = port.editorData
    ? engine::unstructuredFromObject(port.editorData.dictionaryRepresentation).asMap()
    : engine::Unstructured::Map {};

  wirePort.loopBehavior = port.loopBehavior;
  wirePort.virtualPortID = port.virtualPortID;
  return wirePort;
}

static NSDictionary *editorDataFromWire(const engine::Unstructured::Map &map)
{
  if (map.empty()) {
    // Avoid needlessly allocating these editor data
    return nil;
  }

  NSMutableDictionary *d = [[NSMutableDictionary alloc] initWithCapacity:map.size()];
  for (auto &pair : map) {
    d[@(pair.first.c_str())] = objectFromUnstructured(pair.second);
  }

  return d;
};

engine::Connection wireConnectionFromConnectionModel(DEConnectionModel *connection)
{
  engine::Connection wire = {};
  wire.fromPatch = connection.fromPatch;
  wire.toPatch = connection.toPatch;
  wire.fromPort = connection.fromPort;
  wire.toPort = connection.toPort;
  return wire;
};

static engine::PatchKind kindForPatch(DEPatchModel *patch)
{
  if ([patch isMemberOfClass:[DERoot class]]) {
    return engine::PatchKind::ROOT;
  }
  if ([patch isMemberOfClass:[DEComponent class]]) {
    return engine::PatchKind::COMPONENT;
  }
  if ([patch isMemberOfClass:[DEBuiltin class]]) {
    return engine::PatchKind::BUILTIN;
  }
  if ([patch isMemberOfClass:[DEComponentInstance class]]) {
    return engine::PatchKind::COMPONENT_INSTANCE;
  }
  if ([patch isMemberOfClass:[DEBuiltinInstance class]]) {
    return engine::PatchKind::BUILTIN_INSTANCE;
  }
  DECReportMustFix(@"Oh no! we don't know how to map class %@ to PatchKind", NSStringFromClass([patch class]));
  return engine::PatchKind::UNKNOWN;
}

engine::Patch wirePatchFromPatchModel(DEPatchModel *patch)
{
  DECachedWirePatch *cachedPatch = objc_getAssociatedObject(patch, kCachedWirePatchKey);
  if (cachedPatch) {
    return cachedPatch.patch;
  }

  using namespace engine;
  const auto wirePatch = Patch {
    .identifier = patch.identifier,
    .kind = kindForPatch(patch),
    .name = fromNSString(patch.name),
    .builtin = static_cast<enum Builtin>(patch.builtin),
    .prototype = fromNSString(patch.prototype),
    .componentReference = [patch.componentReference toComponentReference],
    .patchIsEphemeral = static_cast<Bool>(patch.isPatchEphemeral),

    .inputs = Array<Port>(NSArrayReader<Port>(patch.inputs, wirePortFromPortModel)),
    .outputs = Array<Port>(NSArrayReader<Port>(patch.outputs, wirePortFromPortModel)),
    .subpatches = Array<Patch>(NSArrayReader<Patch>(patch.subpatches, wirePatchFromPatchModel)),
    .connections =
      Array<Connection>(NSArrayReader<Connection>(patch.patchGraph.connections, wireConnectionFromConnectionModel)),

    .layerHierarchy = wireModelLayerHierarchyFromLayerHierarchyModel(patch.layerHierarchy.root),
    .editorData = patch.editorData ? unstructuredFromObject(patch.editorData.dictionaryRepresentation).asMap()
                                   : Unstructured::Map {},
    .replaceableBuiltins = Array<std::string>(NSArrayReader<std::string>(patch.replaceableBuiltins, fromNSString))};

  cachedPatch = [[DECachedWirePatch alloc] initWithWirePatch:wirePatch];
  objc_setAssociatedObject(patch, kCachedWirePatchKey, cachedPatch, OBJC_ASSOCIATION_RETAIN_NONATOMIC);

  return wirePatch;
}

DEPortModel *portModelFromWirePort(const engine::Port &wirePort)
{
  engine::Value defaultWireValue = wirePort.defaultValue;
  if (diamond::flags::trackValueSourcePorts()) {
    defaultWireValue.setSourcePortID(wirePort.identifier);
  }
  DEValue *defaultValue = [DEValue valueWithWireValue:defaultWireValue];

  DETypeInfo *typeInfo = DETypeInfoFromWireTypeInfo(wirePort.typeInfo);

  DEPortEditorData *editorData =
    [[DEPortEditorData alloc] initWithDictionaryRepresentation:editorDataFromWire(wirePort.editorData)];

  return [[DEPortModel alloc] initWithName:toNSString(wirePort.name)
                                identifier:wirePort.identifier
                                       tag:wirePort.tag
                                  typeInfo:typeInfo
                              defaultValue:defaultValue
                                editorData:editorData
                              loopBehavior:wirePort.loopBehavior
                             virtualPortID:wirePort.virtualPortID];
};

static inline Class klassForPatchKind(engine::PatchKind kind)
{
  switch (kind) {
    case engine::PatchKind::ROOT:
      return [DERoot class];
    case engine::PatchKind::COMPONENT:
      return [DEComponent class];
    case engine::PatchKind::BUILTIN:
      return [DEBuiltin class];
    case engine::PatchKind::COMPONENT_INSTANCE:
      return [DEComponentInstance class];
    case engine::PatchKind::BUILTIN_INSTANCE:
      return [DEBuiltinInstance class];
    case engine::PatchKind::UNKNOWN:
    default: {
      DECReportMustFix(@"Cannot convert a patch unless it has the right kind");
      return nil;
    }
  }
}

__kindof DEPatchModel *patchModelFromWirePatch(const engine::Patch &wirePatch)
{
  Class klass = klassForPatchKind(wirePatch.kind);
  if (!klass) {
    return nil;
  }
  NSArray<DEPortModel *> *inputs = NSArrayWriter(wirePatch.inputs, portModelFromWirePort);
  NSArray<DEPortModel *> *outputs = NSArrayWriter(wirePatch.outputs, portModelFromWirePort);
  NSArray<NSString *> *replaceableBuiltins =
    NSArrayWriter(wirePatch.replaceableBuiltins, [](const std::string &bt) { return toNSString(bt); });

  // Transform to c++ types
  NSArray *subpatches = NSArrayWriter(wirePatch.subpatches,
                                      [](const engine::Patch &subpatch) { return patchModelFromWirePatch(subpatch); });
  NSMutableArray *connections = NSArrayWriter(wirePatch.connections, connectionModelFromWireConnection);

  DELayer *layerHierarchy = layerHierarchyModelFromWireEditorLayerHierarchy(wirePatch.layerHierarchy);
  // If this is the root, we want to return a model even if it is empty, so that the root will have
  // a layer hierarchy to which we can add layers. We do not do this for all patches, otherwise even graph
  // patches would have an empty layer hierarchy.
  if (layerHierarchy == nil && wirePatch.kind == engine::PatchKind::ROOT) {
    layerHierarchy = [DELayer root];
  }

  DEPatchEditorData *editorData =
    [DEPatchEditorData fromDictionaryRepresentation:editorDataFromWire(wirePatch.editorData)];

  DEPatchModel *pm =
    [klass modelWithIdentifier:wirePatch.identifier
                       builtin:static_cast<DEIdentifier>(wirePatch.builtin)
                     prototype:toNSString(wirePatch.prototype)
            componentReference:[DComponentReference fromComponentReference:wirePatch.componentReference]
                          type:diamond::engine::isLayerBuiltin(wirePatch.builtin) ? DEPatchTypeLayer : DEPatchTypeNormal
                          name:toNSString(wirePatch.name)
                        inputs:inputs
                       outputs:outputs
                    patchGraph:[DEPatchGraph patchGraphWithPatches:subpatches connections:connections]
                layerHierarchy:layerHierarchy ? [DELayerHierarchy newWithRoot:layerHierarchy] : nil
                    editorData:editorData
           replaceableBuiltins:replaceableBuiltins
              isPatchEphemeral:wirePatch.patchIsEphemeral];
  objc_setAssociatedObject(pm,
                           kCachedWirePatchKey,
                           [[DECachedWirePatch alloc] initWithWirePatch:wirePatch],
                           OBJC_ASSOCIATION_RETAIN_NONATOMIC);

  return pm;
}

DIdentifierDictionary<DEValue *> *valuesFromWireValues(const engine::DValueMap &values)
{
  return DIdentifierDictionaryWriter(values, [](const auto &pair) -> std::pair<DEIdentifier, DEValue *> {
    return std::pair<DEIdentifier, DEValue *> {pair.first, [DEValue valueWithWireValue:pair.second]};
  });
}

DEConnectionModel *connectionModelFromWireConnection(const engine::Connection &connection)
{
  DEConnectionModel *cm = [DEConnectionModel modelWithFromPortIdentifier:connection.fromPort
                                                       ofPatchIdentifier:connection.fromPatch
                                                        toPortIdentifier:connection.toPort
                                                       ofPatchIdentifier:connection.toPatch];
  return cm;
}

DELayer *layerHierarchyModelFromWireEditorLayerHierarchy(const engine::ModelLayer &layerHierarchy)
{
  if (layerHierarchy.isEmpty()) {
    return nil;
  }
  NSArray *sublayers = NSArrayWriter(layerHierarchy.sublayers, layerHierarchyModelFromWireEditorLayerHierarchy);
  NSArray *maskedLayers = NSArrayWriter(layerHierarchy.maskedLayers, layerHierarchyModelFromWireEditorLayerHierarchy);
  return [DELayer modelWithIdentifier:layerHierarchy.identifier sublayers:sublayers maskedLayers:maskedLayers];
}

engine::ModelLayer wireModelLayerHierarchyFromLayerHierarchyModel(DELayer *layerHierarchy)
{
  engine::ModelLayer l = {};
  l.identifier = layerHierarchy.identifier;
  l.sublayers =
    NSArrayReader<engine::ModelLayer>(layerHierarchy.sublayers, wireModelLayerHierarchyFromLayerHierarchyModel);
  l.maskedLayers =
    NSArrayReader<engine::ModelLayer>(layerHierarchy.maskedLayers, wireModelLayerHierarchyFromLayerHierarchyModel);
  return l;
}

engine::DesignSystem wireDesignSystemFromStyledSystemInfo(DEStyledSystemInfo *styledSystem)
{
  using namespace engine;
  return DesignSystem {
    .name = fromNSString(styledSystem.name),
    .typeKit = wireTypeKitFromTypeKitModel(styledSystem.typeKitModel),
    .colorKit = wireColorKitFromColorKitModel(styledSystem.colorKitModel),
  };
}

engine::TypeKit wireTypeKitFromTypeKitModel(DETypeKitModel *typeKit)
{
  return engine::TypeKit {
    .version = typeKit.version,
    .textStyleCategories =
      NSArrayReader<engine::TextStyleCategory>(typeKit.textStyleCategories, wireTextStyleCategoryFromTextStyleCategory),
  };
}

engine::TextStyleCategory wireTextStyleCategoryFromTextStyleCategory(DETextStyleCategory *category)
{
  return engine::TextStyleCategory {
    .name = fromNSString(category.name),
    .textStyles = NSArrayReader<engine::TextStyle>(category.textStyles, wireTextStyleFromTextStyleModel),
  };
}

engine::TextStyle wireTextStyleFromTextStyleModel(DETextStyleModel *model)
{
  return engine::TextStyle {
    .identifier = fromNSString(model.identifier),
    .name = fromNSString(model.title),
    .supportedColors = NSArrayReader<std::string>(model.supportedColors, fromNSString),
    .platformStyles = NSDictionaryReader<folly::F14FastMap<std::string, engine::TextStyleConfig>>(
      model.platformStyles,
      [](std::pair<NSString *, DETextStyleConfigModel *> &&pair) {
        return std::make_pair(fromNSString(pair.first), wireTextStyleConfigFromTextStyleConfigModel(pair.second));
      }),
  };
}

engine::TextStyleConfig wireTextStyleConfigFromTextStyleConfigModel(DETextStyleConfigModel *model)
{
  return engine::TextStyleConfig {
    .identifier = fromNSString(model.identifier),
    .title = fromNSString(model.title),
    .fontName = fromNSString(model.fontName),
    .weight = fromNSString(model.weight),
    .fontSize = model.fontSize,
    .lineSpacing = model.lineSpacing,
    .characterSpacing = model.characterSpacing,
    .overrideSupportedColors = NSArrayReader<std::string>(model.overrideSupportedColors, fromNSString),
  };
}

engine::ColorKit wireColorKitFromColorKitModel(DEColorKitModel *colorKit)
{
  return engine::ColorKit {
    .version = colorKit.version,
    .colors = NSDictionaryReader<folly::F14FastMap<std::string, engine::ColorStyle>>(
      colorKit.colors,
      [](std::pair<NSString *, DEColorStyleModel *> &&pair) {
        return std::make_pair(fromNSString(pair.first), wireColorStyleFromColorStyleModel(pair.second));
      }),
    .colorUsages = NSDictionaryReader<folly::F14FastMap<std::string, engine::ColorUsageStyle>>(
      colorKit.colorUsages,
      [](std::pair<NSString *, DEColorUsageStyle *> &&pair) {
        return std::make_pair(fromNSString(pair.first), wireColorUsageStyleFromColorUsageStyle(pair.second));
      }),
  };
}

engine::ColorStyle wireColorStyleFromColorStyleModel(DEColorStyleModel *model)
{
  return engine::ColorStyle {
    .name = fromNSString(model.title),
    .hex = fromNSString(model.hex),
    .alpha = model.alpha,
  };
}

engine::ColorUsageStyle wireColorUsageStyleFromColorUsageStyle(DEColorUsageStyle *model)
{
  return engine::ColorUsageStyle {
    .name = fromNSString(model.name),
    .colorIdentifier = fromNSString(model.colorIdentifier),
  };
}

engine::MetadataFile wireMetadataFile(DEFileMetadata *metadata)
{
  engine::MetadataFile m;
  if (metadata.createdWithAppVersion) {
    m.createdWith = fromNSString(metadata.createdWithAppVersion);
  }

  if (metadata.lastUpdatedWithAppVersion) {
    m.lastUpdatedWith = fromNSString(metadata.lastUpdatedWithAppVersion);
  }

  m.previousIdentifier = fromNSString(metadata.previousIdentifier);
  m.createdTime = metadata.createdTime;
  return m;
}

DEStyledSystemInfo *styledSystemInfoFromWireDesignSystem(const std::string &identifier,
                                                         const engine::DesignSystem &designSystem)
{
  return [[DEStyledSystemInfo alloc] initWithIdentifier:toNSString(identifier)
                                                   name:toNSString(designSystem.name)
                                          colorKitModel:colorKitModelFromWireColorKit(designSystem.colorKit)
                                           typeKitModel:typeKitModelFromWireTypeKit(designSystem.typeKit)];
}

DEColorKitModel *colorKitModelFromWireColorKit(const engine::ColorKit &colorKit)
{
  NSDictionary<NSString *, DEColorStyleModel *> *colors =
    NSDictionaryWriter(colorKit.colors, [](const std::pair<std::string, engine::ColorStyle> &pair) {
      return std::pair<NSString *, DEColorStyleModel *>(toNSString(pair.first),
                                                        colorStyleModelFromWireColorStyle(pair.first, pair.second));
    });

  NSDictionary<NSString *, DEColorUsageStyle *> *colorUsages =
    NSDictionaryWriter(colorKit.colorUsages, [](const std::pair<std::string, engine::ColorUsageStyle> &pair) {
      return std::pair<NSString *, DEColorUsageStyle *>(
        toNSString(pair.first), colorUsageStyleFromWireColorUsageStyle(pair.first, pair.second));
    });

  return [[DEColorKitModel alloc] initWithVersion:colorKit.version colors:colors colorUsages:colorUsages palette:nil];
}

DEColorStyleModel *colorStyleModelFromWireColorStyle(const std::string &identifier,
                                                     const engine::ColorStyle &colorStyle)
{
  return [DEColorStyleModel colorStyleWithIdentifier:toNSString(identifier)
                                               title:toNSString(colorStyle.name)
                                                 hex:toNSString(colorStyle.hex)
                                               alpha:colorStyle.alpha];
}

DEColorUsageStyle *colorUsageStyleFromWireColorUsageStyle(const std::string &identifier,
                                                          const engine::ColorUsageStyle &colorUsageStyle)
{
  return [[DEColorUsageStyle alloc] initWithIdentifier:toNSString(identifier)
                                                  name:toNSString(colorUsageStyle.name)
                                       colorIdentifier:toNSString(colorUsageStyle.colorIdentifier)];
}

DETypeKitModel *typeKitModelFromWireTypeKit(const engine::TypeKit &typekit)
{
  NSArray<DETextStyleCategory *> *textCategories =
    NSArrayWriter(typekit.textStyleCategories, [](const engine::TextStyleCategory &category) {
      return textStyleCategoryModelFromWireTextStyleCategory(category);
    });

  return [[DETypeKitModel alloc] initWithVersion:typekit.version textStyleCategories:textCategories];
}

DETextStyleCategory *textStyleCategoryModelFromWireTextStyleCategory(const engine::TextStyleCategory &category)
{
  NSArray<DETextStyleModel *> *textStyles = NSArrayWriter(
    category.textStyles, [](const engine::TextStyle &textStyle) { return textStyleModelFromWireTextStyle(textStyle); });
  return [[DETextStyleCategory alloc] initWithName:toNSString(category.name) textStyles:textStyles];
}

DETextStyleModel *textStyleModelFromWireTextStyle(const engine::TextStyle &textStyle)
{
  NSArray<NSString *> *supportedColors =
    NSArrayWriter(textStyle.supportedColors, [](const std::string &color) { return toNSString(color); });

  NSDictionary<NSString *, DETextStyleConfigModel *> *platformStyles =
    NSDictionaryWriter(textStyle.platformStyles, [](const std::pair<std::string, engine::TextStyleConfig> &pair) {
      return std::pair<NSString *, DETextStyleConfigModel *>(
        toNSString(pair.first), textStyleConfigFromWireTextStyleConfig(pair.first, pair.second));
    });
  return [[DETextStyleModel alloc] initWithIdentifier:toNSString(textStyle.identifier)
                                                title:toNSString(textStyle.name)
                                      supportedColors:supportedColors
                                       platformStyles:platformStyles];
}

DETextStyleConfigModel *textStyleConfigFromWireTextStyleConfig(const std::string &platform,
                                                               const engine::TextStyleConfig &textStyle)
{
  NSArray<NSString *> *supportedColors =
    NSArrayWriter(textStyle.overrideSupportedColors, [](const std::string &color) { return toNSString(color); });

  return [[DETextStyleConfigModel alloc] initWithIdentifier:toNSString(textStyle.identifier)
                                                   platform:toNSString(platform)
                                                      title:toNSString(textStyle.title)
                                                   fontName:toNSString(textStyle.fontName)
                                                     weight:toNSString(textStyle.weight)
                                                   fontSize:textStyle.fontSize
                                                lineSpacing:textStyle.lineSpacing
                                           characterSpacing:textStyle.characterSpacing
                                    overrideSupportedColors:supportedColors];
}

DEVariableValueItem *variableValueItemFromWireVariableValueItem(const engine::VariableValueItem &valueItem)
{
  return [[DEVariableValueItem alloc] initWithTitle:toNSString(valueItem.title)
                                              value:[DEValue valueWithWireValue:valueItem.value]
                                    hasDynamicValue:valueItem.hasDynamicValue
                                         identifier:valueItem.identifier
                                    patchIdentifier:valueItem.patchIdentifier];
}

DEFileMetadata *metadataFileFromWireMetadata(const engine::MetadataFile &metadata,
                                             const std::string &identifier,
                                             const uint32_t fileVersion,
                                             const uint32_t compatibilityVersion)
{
  return [DEFileMetadata metadataWithIdentifier:toNSString(identifier)
                                    fileVersion:fileVersion
                           compatibilityVersion:compatibilityVersion
                          createdWithAppVersion:toNSString(metadata.createdWith)
                      lastUpdatedWithAppVersion:toNSString(metadata.lastUpdatedWith)
                                    createdTime:metadata.createdTime
                             previousIdentifier:toNSString(metadata.previousIdentifier)];
}

engine::ComponentAndValues wireComponentAndValuesFromComponentAndValuesModel(DEComponentAndValues *component)
{
  return {
    .patch = wirePatchFromPatchModel(component.component),
    .values = NSDictionaryReader<folly::F14FastMap<engine::ID, engine::Value>>(
      component.staticValues,
      [](std::pair<NSNumber *, DEValue *> &&pair) {
        return std::make_pair(pair.first.deIdentifierValue, (pair.second).wireValue);
      }),
    .resources = wireResourceInfosfromResourceInfos(component.resources),
  };
}

diamond::map<std::string, engine::ComponentAndValues> wireDocumentComponentsFromDocumentComponentsDictionary(
  NSDictionary<NSString *, DEComponentAndValues *> *documentComponents)
{
  return NSDictionaryReader<diamond::map<std::string, engine::ComponentAndValues>>(
    documentComponents, [](std::pair<NSString *, DEComponentAndValues *> &&pair) {
      return std::make_pair(fromNSString(pair.first), wireComponentAndValuesFromComponentAndValuesModel(pair.second));
    });
}

engine::ExternalComponent wireExternalComponentFromExternalComponent(DEExternalComponent *externalComponent)
{
  return {
    .container = wireComponentAndValuesFromComponentAndValuesModel(externalComponent),
    .directDependencies = wireExternalComponentsFromExternalComponentsDictionary(externalComponent.directDependencies),
  };
}

diamond::map<std::string, engine::ExternalComponent> wireExternalComponentsFromExternalComponentsDictionary(
  NSDictionary<NSString *, DEExternalComponent *> *externalComponents)
{
  return NSDictionaryReader<diamond::map<std::string, engine::ExternalComponent>>(
    externalComponents, [](std::pair<NSString *, DEExternalComponent *> &&pair) {
      return std::make_pair(fromNSString(pair.first), wireExternalComponentFromExternalComponent(pair.second));
    });
}

static DEComponentAndValues *componentAndValuesModelFromWire(const engine::ComponentAndValues &p,
                                                             NSURL *resourceCachePath)
{
  DEComponent *component = patchModelFromWirePatch(p.patch);
  DIdentifierDictionary<DEValue *> *values = valuesFromWireValues(p.values);

  DIdentifierDictionary<DEResourceInfo *> *resources = resourceInfosFromWire(p.resources, nil, resourceCachePath);

  return [[DEComponentAndValues alloc] initWithMain:component staticValues:values resources:resources];
}

static DEExternalComponent *externalComponentFromWire(const engine::ExternalComponent &component,
                                                      NSURL *resourceCachePath)
{
  return [[DEExternalComponent alloc]
     initWithContainer:componentAndValuesModelFromWire(component.container, resourceCachePath)
    directDependencies:externalComponentsFromWireExternalComponents(component.directDependencies, resourceCachePath)];
}

NSDictionary<NSString *, DEComponentAndValues *> *documentComponentsFromWireDocumentComponents(
  const diamond::map<std::string, engine::ComponentAndValues> &documentComponents, NSURL *resourceCachePath)
{
  NSDictionary<NSString *, DEComponentAndValues *> *components = NSDictionaryWriter(
    documentComponents, [&resourceCachePath](const std::pair<std::string, engine::ComponentAndValues> &pair) {
      return std::pair<NSString *, DEComponentAndValues *>(
        toNSString(pair.first), componentAndValuesModelFromWire(pair.second, resourceCachePath));
    });
  return components;
}

NSDictionary<NSString *, DEExternalComponent *> *
externalComponentsFromWireExternalComponents(const diamond::map<std::string, engine::ExternalComponent> &wireComponents,
                                             NSURL *resourceCachePath)
{
  NSDictionary<NSString *, DEExternalComponent *> *externalComponents = NSDictionaryWriter(
    wireComponents, [&resourceCachePath](const std::pair<std::string, engine::ExternalComponent> &pair) {
      return std::pair<NSString *, DEExternalComponent *>(toNSString(pair.first),
                                                          externalComponentFromWire(pair.second, resourceCachePath));
    });
  return externalComponents;
}

// ResourceInfos have no full paths but DEResourceInfos need them
// passing the resourceCachePath lets us transform from relative to absolute
DEResourceInfo *
resourceInfoFromWire(const engine::ResourceInfo &reference, NSString *documentType, NSURL *resourceCachePath)
{
  // Map to DEResourceInfo
  DEResourceType type = DEResourceTypeImage;
  DEIdentifier containerType = 0;
  NSMutableDictionary *urlsByType = [NSMutableDictionary dictionary];
  NSString *file = toNSString(reference.fileName);
  NSString *bookmark = toNSString(reference.bookmarkName);
  NSString *preview = toNSString(reference.previewName);

  if (file.length > 0) {
    urlsByType[@(DEResourceInfoURLTypeFile)] = [resourceCachePath URLByAppendingPathComponent:file isDirectory:NO];
  }
  if (bookmark.length > 0) {
    urlsByType[@(DEResourceInfoURLTypeBookmark)] = [resourceCachePath URLByAppendingPathComponent:bookmark
                                                                                      isDirectory:NO];
  }
  if (preview.length > 0) {
    urlsByType[@(DEResourceInfoURLTypePreview)] = [resourceCachePath URLByAppendingPathComponent:preview
                                                                                     isDirectory:NO];
  }

  switch (reference.resourceType) {
    case engine::Type::IMAGE:
      type = DEResourceTypeImage;
      containerType = (DEIdentifier)reference.imageFormat;
      break;
    case engine::Type::VIDEO:
      type = DEResourceTypeVideo;
      containerType = (DEIdentifier)reference.mediaContainer;
      break;
    case engine::Type::SOUND:
      type = DEResourceTypeSound;
      containerType = (DEIdentifier)reference.mediaContainer;
      break;
    case engine::Type::KEYFRAMES:
      type = DEResourceTypeKeyframes;
      break;
    case engine::Type::DATAFILE:
      type = DEResourceTypeDataFile;
      break;
    case engine::Type::SCRIPT:
      type = DEResourceTypeScript;
      break;
    case engine::Type::SPARK_EFFECT:
      type = DEResourceTypeSparkEffect;
      break;
    case engine::Type::LOTTIE_ANIMATION:
      type = DEResourceTypeLottieAnimation;
      break;
    case engine::Type::MODEL_3D:
      type = DEResourceTypeModel3D;
      break;

    case engine::Type::FLOAT:
    case engine::Type::VEC2:
    case engine::Type::VEC3:
    case engine::Type::VEC4:
    case engine::Type::BOOLEAN:
    case engine::Type::INTEGER:
    case engine::Type::PATH:
    case engine::Type::STRING:
    case engine::Type::UNSTRUCTURED:
    case engine::Type::DIMENSION:
    case engine::Type::DIMENSION_VEC2:
    case engine::Type::TEXT_ATTRIBUTES:
    case engine::Type::SPACING:
    case engine::Type::SPACING_VEC2:
    case engine::Type::PHOTO_LIBRARY_ASSET:
    case engine::Type::PATCH_INDEX_PATH:
    case engine::Type::LAYER_EFFECTS:
    case engine::Type::RAW_DATA:
    case engine::Type::COLOR:
    default:
      assert(!typeIsResource(reference.resourceType));
      // We're using default here because these types aren't restricted to only the resource-types :(
  }
  return [[DEResourceInfo alloc] initWithOpaque:reference.opaque
                                           type:type
                                  containerType:containerType
                                           size:(CGSize) {(CGFloat)reference.width, (CGFloat)reference.height}
                                          scale:reference.scale
                                       duration:reference.duration
                                           name:[NSString stringWithCString:reference.name.c_str()
                                                                   encoding:NSUTF8StringEncoding]
                                            key:nil
                                   documentType:documentType
                                    urlsForType:urlsByType
                                       fileSize:nil
                                     fileUTType:nil];
}

engine::ResourceInfo wireResourceInfoFromResourceInfo(DEResourceInfo *resource)
{
  // Map to ResourceInfo
  engine::Type type = engine::Type::IMAGE;
  engine::ImageFormat imageFormat = engine::ImageFormat::INVALID;
  engine::MediaContainer mediaContainer = engine::MediaContainer::INVALID;
  NSMutableDictionary *urlsByType = [NSMutableDictionary dictionary];
  std::string file;
  std::string bookmark;
  std::string preview;

  if (NSURL *fileUrl = urlsByType[@(DEResourceInfoURLTypeFile)]) {
    file = fromNSString(fileUrl.lastPathComponent);
  }
  if (NSURL *bookmarkUrl = urlsByType[@(DEResourceInfoURLTypeBookmark)]) {
    bookmark = fromNSString(bookmarkUrl.lastPathComponent);
  }
  if (NSURL *previewUrl = urlsByType[@(DEResourceInfoURLTypePreview)]) {
    preview = fromNSString(previewUrl.lastPathComponent);
  }

  switch (resource.type) {
    case DEResourceTypeImage:
      type = engine::Type::IMAGE;
      imageFormat = (engine::ImageFormat)resource.containerType;
      break;
    case DEResourceTypeVideo:
      type = engine::Type::VIDEO;
      mediaContainer = (engine::MediaContainer)resource.containerType;
      break;
    case DEResourceTypeSound:
      type = engine::Type::SOUND;
      mediaContainer = (engine::MediaContainer)resource.containerType;
      break;
    case DEResourceTypeKeyframes:
      type = engine::Type::KEYFRAMES;
      break;
    case DEResourceTypeDataFile:
      type = engine::Type::DATAFILE;
      break;
    case DEResourceTypeScript:
      type = engine::Type::SCRIPT;
      break;
    case DEResourceTypeSparkEffect:
      type = engine::Type::SPARK_EFFECT;
      break;
    case DEResourceTypeLottieAnimation:
      type = engine::Type::LOTTIE_ANIMATION;
      break;
    case DEResourceTypeModel3D:
      type = engine::Type::MODEL_3D;
      break;
    case DEResourceTypeUnknown:
    default: {
      // We're using default here because these types aren't restricted to only the resource-types :(
    }
  }
  return {
    .opaque = resource.opaque,
    .resourceType = type,
    .imageFormat = imageFormat,
    .mediaContainer = mediaContainer,
    .width = static_cast<uint64_t>(std::floor(resource.size.width)),
    .height = static_cast<uint64_t>(std::floor(resource.size.height)),
    .scale = resource.scale,
    .duration = resource.duration,
    .name = fromNSString(resource.name),
    .fileName = file,
    .bookmarkName = bookmark,
    .previewName = preview,
  };
}

folly::F14FastMap<engine::ID, engine::ResourceInfo>
wireResourceInfosfromResourceInfos(DIdentifierDictionary<DEResourceInfo *> *resources)
{
  folly::F14FastMap<engine::ID, engine::ResourceInfo> result;
  for (DEResourceInfo *resource in resources.objectEnumerator) {
    result.emplace(resource.opaque, wireResourceInfoFromResourceInfo(resource));
  }
  return result;
}

folly::F14FastMap<engine::ID, engine::ResourceInfo>
wireResourceInfosfromResourceInfos(NSArray<DEResourceInfo *> *resources)
{
  folly::F14FastMap<engine::ID, engine::ResourceInfo> result;
  for (DEResourceInfo *resource in resources) {
    result.emplace(resource.opaque, wireResourceInfoFromResourceInfo(resource));
  }
  return result;
}

/// ResourceInfos don't have full paths for the files but DEResourceInfo do
NSArray<DEResourceInfo *> *resourceInfosFromWire(const std::vector<engine::ResourceInfo> &references,
                                                 NSString *documentType,
                                                 NSURL *resourceCachePath)
{
  return NSArrayWriter(references, [&documentType, &resourceCachePath](const engine::ResourceInfo &reference) {
    return resourceInfoFromWire(reference, documentType, resourceCachePath);
  });
}

DIdentifierDictionary<DEResourceInfo *> *
resourceInfosFromWire(const folly::F14FastMap<engine::ID, engine::ResourceInfo> &references,
                      NSString *documentType,
                      NSURL *resourceCachePath)
{
  return DIdentifierDictionaryWriter(
    references, [&documentType, &resourceCachePath](const auto &pair) -> std::pair<DEIdentifier, DEResourceInfo *> {
      return std::pair<DEIdentifier, DEResourceInfo *> {
        pair.first, resourceInfoFromWire(pair.second, documentType, resourceCachePath)};
    });
}
} // namespace diamond
