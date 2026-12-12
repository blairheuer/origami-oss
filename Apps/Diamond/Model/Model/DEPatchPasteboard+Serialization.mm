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

#import "DEPatchPasteboard+Serialization.h"

#import <vector>

#import <DEReportObjC/DEReportObjC.h>
#import <EngineTypeAdapter/objc_interop.h>
#import <FlatBuffersUtils/DEFlatBuffersJSONConverter.h>
#import <Model/DELayerHierarchy.h>
#import <Model/DEModelWireModel.h>
#import <Model/DEPatchGraph.h>
#import <Model/DEPatchModel.h>
#import <Model/DEResourceInfo+Utils.h>
#import <Model/DEValue+WireDefs.h>
#import <Model/NSNumber+DEIdentifier.h>
#import <Utils/NSArray+DAdditions.h>

#pragma clang diagnostic push
#pragma clang diagnostic ignored "-Wswitch-default"

#import <diamond/core/map.h>
#import <diamond/foundation/flatbuffers_verifier.h>
#import <diamond/foundation/pasteboard_generated.h>
#import <diamond/foundation/wire_editor_generated.h>

#pragma clang diagnostic pop

NS_ASSUME_NONNULL_BEGIN

static NSString *const kDEPasteboardJSONFormat = @"origami-pasteboard-json";
static const int32_t kDEPasteboardJSONVersion = 1;

static NSString *const kDECopyPatchGraphConnectionsKey = @"kDECopyPatchGraphConnectionsKey";
static NSString *const kDECopyPatchGraphInstancesKey = @"kDECopyPatchGraphInstancesKey";
static NSString *const kDECopyLayerHierarchyKey = @"kDECopyLayerHierarchyKey";
static NSString *const kDECopyValuesKey = @"kDECopyValuesKey";
static NSString *const kDECopyExternalComponentsKey = @"kDECopyExternalComponentsKey";
static NSString *const kDECopyDocumentComponentsKey = @"kDECopyDocumentComponentsKey";
static NSString *const kDECopyResourceCachePath = @"kDECopyResourceCachePath";
static NSString *const kDECopyResourcesInfoKey = @"kDECopyResourcesInfoKey";

using namespace diamond::engine;
using namespace diamond;

static NSData *_Nullable _dataFromFBBuilder(dflatbuffers::FlatBufferBuilder &builder)
{
  auto serialized = std::vector<uint8_t>(builder.GetBufferPointer(), builder.GetBufferPointer() + builder.GetSize());
  NSMutableData *outbuf = [NSMutableData dataWithLength:serialized.size()];
  memcpy(outbuf.mutableBytes, serialized.data(), serialized.size());
  return outbuf;
}

static NSArray<DEConnectionModel *> *_Nullable _connectionsFromData(NSData *const _Nullable data)
{
  if (!data) {
    return nil;
  }

  auto serialized = std::vector<uint8_t>((const uint8_t *)data.bytes, ((const uint8_t *)data.bytes) + data.length);

  NSMutableArray<DEConnectionModel *> *connections = [NSMutableArray array];
  auto fbConnections =
    dflatbuffers::GetRoot<dflatbuffers::Vector<dflatbuffers::Offset<ConnectionF>>>(serialized.data());
  for (dflatbuffers::uoffset_t i = 0; i < fbConnections->size(); i++) {
    if (DEConnectionModel *c = connectionModelFromWireConnection(unpack(fbConnections->Get(i)))) {
      [connections addObject:c];
    }
  }
  return connections;
}

static NSData *_Nullable _dataFromConnections(NSArray<DEConnectionModel *> *const _Nullable connections)
{
  if (connections == nil || connections.count < 1) {
    return nil;
  }

  Array<engine::Connection> engineConnections =
    Array<engine::Connection>(NSArrayReader<engine::Connection>(connections, wireConnectionFromConnectionModel));

  dflatbuffers::FlatBufferBuilder builder;
  std::vector<dflatbuffers::Offset<ConnectionF>> connectionsFlatVector(engineConnections.size());
  const auto &connectionsTmp = engineConnections;
  dflatbuffers::uoffset_t index = 0;
  for (auto it = connectionsTmp.begin(); it != connectionsTmp.end(); ++it, index++) {
    connectionsFlatVector[index] = pack(builder, *it);
  }
  auto connectionsFlatBuffer = !connectionsFlatVector.empty() ? builder.CreateVector(connectionsFlatVector) : 0;
  builder.Finish(connectionsFlatBuffer);
  return _dataFromFBBuilder(builder);
}

static NSArray<DEPatchInstance *> *_Nullable _subpatchesFromData(NSData *const _Nullable data)
{
  if (!data) {
    return nil;
  }

  auto serialized = std::vector<uint8_t>((const uint8_t *)data.bytes, ((const uint8_t *)data.bytes) + data.length);

  NSMutableArray<DEPatchInstance *> *patches = [NSMutableArray array];
  auto fbPatches = dflatbuffers::GetRoot<dflatbuffers::Vector<dflatbuffers::Offset<PatchF>>>(serialized.data());
  for (dflatbuffers::uoffset_t i = 0; i < fbPatches->size(); i++) {
    auto enginePatch = unpack(fbPatches->Get(i));
    DEPatchInstance *p = patchModelFromWirePatch(enginePatch);
    if (p) {
      [patches addObject:p];
    }
  }
  return patches;
}

static NSData *_Nullable _dataFromSubpatches(NSArray<DEPatchInstance *> *const _Nullable subpatches)
{
  if (subpatches == nil || subpatches.count < 1) {
    return nil;
  }

  Array<engine::Patch> engineSubpatches =
    Array<engine::Patch>(NSArrayReader<engine::Patch>(subpatches, wirePatchFromPatchModel));
  dflatbuffers::FlatBufferBuilder builder;
  std::vector<dflatbuffers::Offset<PatchF>> patchesFlatVector(engineSubpatches.size());
  const auto &patchesTmp = engineSubpatches;
  dflatbuffers::uoffset_t index = 0;
  for (auto it = patchesTmp.begin(); it != patchesTmp.end(); ++it, index++) {
    patchesFlatVector[index] = pack(builder, *it);
  }
  auto patchesFlatBuffer = !patchesFlatVector.empty() ? builder.CreateVector(patchesFlatVector) : 0;
  builder.Finish(patchesFlatBuffer);
  return _dataFromFBBuilder(builder);
}

static DELayerHierarchy *_Nullable _layerHierarchyFromData(NSData *const _Nullable data)
{
  if (!data) {
    return nil;
  }

  auto serialized = std::vector<uint8_t>((const uint8_t *)data.bytes, ((const uint8_t *)data.bytes) + data.length);
  auto verifier = dflatbuffers::OrigamiVerifier((const uint8_t *)serialized.data(), serialized.size());
  if (verifier.VerifyBuffer<engine::ModelLayerF>()) {
    engine::ModelLayer modelLayer = unpack(dflatbuffers::GetRoot<engine::ModelLayerF>(serialized.data()));
    if (DELayer *layer = layerHierarchyModelFromWireEditorLayerHierarchy(modelLayer)) {
      return [DELayerHierarchy newWithRoot:layer];
    }
  }
  return nil;
}

static NSData *_Nullable _dataFromLayerHierarchy(DELayerHierarchy *const _Nullable hierarchy)
{
  if (!hierarchy) {
    return nil;
  }

  ModelLayer layerHierarchy = wireModelLayerHierarchyFromLayerHierarchyModel(hierarchy.root);
  dflatbuffers::FlatBufferBuilder builder;
  builder.Finish(pack(builder, layerHierarchy));
  return _dataFromFBBuilder(builder);
}

static NSDictionary<NSString *, DEComponentAndValues *> *_Nullable _documentComponentsFromData(
  NSData *const _Nullable data, NSURL *resourceDestination)
{
  if (!data) {
    return nil;
  }

  auto serialized = std::vector<uint8_t>((const uint8_t *)data.bytes, ((const uint8_t *)data.bytes) + data.length);
  auto verifier = dflatbuffers::OrigamiVerifier((const uint8_t *)serialized.data(), serialized.size());
  if (verifier.VerifyBuffer<engine::MapStringComponentAndValues>()) {
    diamond::map<std::string, ComponentAndValues> engineComponentAndValues =
      unpack(dflatbuffers::GetRoot<engine::MapStringComponentAndValues>(serialized.data()));
    return documentComponentsFromWireDocumentComponents(engineComponentAndValues, resourceDestination);
  }
  return nil;
}

static NSData *_Nullable _dataFromDocumentComponents(
  NSDictionary<NSString *, DEComponentAndValues *> *const documentComponents)
{
  if (documentComponents == nil || documentComponents.count < 1) {
    return nil;
  }

  auto engineDocumentComponents = wireDocumentComponentsFromDocumentComponentsDictionary(documentComponents);
  dflatbuffers::FlatBufferBuilder builder;
  builder.Finish(pack(builder, engineDocumentComponents));
  return _dataFromFBBuilder(builder);
}

static NSDictionary<NSString *, DEExternalComponent *> *_Nullable _externalComponentsFromData(
  NSData *const _Nullable data, NSURL *resourceDestination)
{
  if (!data) {
    return nil;
  }

  auto serialized = std::vector<uint8_t>((const uint8_t *)data.bytes, ((const uint8_t *)data.bytes) + data.length);
  auto verifier = dflatbuffers::OrigamiVerifier((const uint8_t *)serialized.data(), serialized.size());
  if (verifier.VerifyBuffer<engine::MapStringExternalComponent>()) {
    diamond::map<std::string, ExternalComponent> externalComponents =
      unpack(dflatbuffers::GetRoot<engine::MapStringExternalComponent>(serialized.data()));
    return externalComponentsFromWireExternalComponents(externalComponents, resourceDestination);
  }
  return nil;
}

static NSData *_Nullable _dataFromExternalComponents(
  NSDictionary<NSString *, DEExternalComponent *> *const externalComponents)
{
  if (externalComponents == nil || externalComponents.count < 1) {
    return nil;
  }

  auto engineExternalComponents = wireExternalComponentsFromExternalComponentsDictionary(externalComponents);
  dflatbuffers::FlatBufferBuilder builder;
  builder.Finish(pack(builder, engineExternalComponents));
  return _dataFromFBBuilder(builder);
}

static DIdentifierDictionary<DEValue *> *_Nullable _valuesFromData(NSData *const _Nullable data)
{
  if (!data) {
    return nil;
  }

  auto serialized = std::vector<uint8_t>((const uint8_t *)data.bytes, ((const uint8_t *)data.bytes) + data.length);
  auto verifier = dflatbuffers::OrigamiVerifier((const uint8_t *)serialized.data(), serialized.size());
  if (verifier.VerifyBuffer<engine::MapIDValue>()) {
    DValueMap engineValues = unpack(dflatbuffers::GetRoot<engine::MapIDValue>(serialized.data()));

    DIdentifierDictionary<DEValue *> *values =
      DIdentifierDictionaryWriter(engineValues, [](const auto &pair) -> std::pair<DEIdentifier, DEValue *> {
        return std::pair<DEIdentifier, DEValue *> {pair.first, [DEValue valueWithWireValue:pair.second]};
      });

    return values;
  }
  return nil;
}

static NSData *_Nullable _dataFromValues(DIdentifierDictionary<DEValue *> *const values)
{
  if (values == nil || values.count < 1) {
    return nil;
  }

  engine::DValueMap engineValues = NSDictionaryReader<folly::F14FastMap<engine::ID, engine::Value>>(
    values, [](std::pair<NSNumber *, DEValue *> &&pair) {
      return std::make_pair(pair.first.deIdentifierValue, (pair.second).wireValue);
    });
  dflatbuffers::FlatBufferBuilder builder;
  builder.Finish(pack(builder, engineValues));
  return _dataFromFBBuilder(builder);
}

static NSData *_Nullable _dataFromResources(NSArray<DEResourceInfo *> *resourceInfos)
{
  if (resourceInfos.count < 1) {
    return nil;
  }

  NSArray<NSDictionary<NSString *, id> *> *references = [resourceInfos map:^id(DEResourceInfo *object) {
    return [object dictionaryRepresentation];
  }];

  return [NSJSONSerialization dataWithJSONObject:references options:0 error:nil];
}

static NSArray<DEResourceInfo *> *_Nullable _resourcesFromData(NSData *const _Nullable data)
{
  if (!data) {
    return nil;
  }
  NSArray<NSDictionary<NSString *, id> *> *resourceDictionaryRepresentations =
    [NSJSONSerialization JSONObjectWithData:data options:0 error:nil];

  return [resourceDictionaryRepresentations map:^id(NSDictionary *obj) {
    return [[DEResourceInfo alloc] initWithDictionaryRepresentation:obj];
  }];
}

static NSURL *_Nullable _urlFromData(NSData *_Nullable data)
{
  if (!data || data.length == 0) {
    DECReportMustFix(@"couldn't deserialize the resource url!");
    return nil;
  }
  return [NSURL fileURLWithPath:[[NSString alloc] initWithData:data encoding:NSUTF8StringEncoding]];
}

@implementation DEPatchPasteboard (Serialization)

+ (nullable DEPatchPasteboard *)patchPasteboardWithData:(nullable NSData *)data
                                    resourceDestination:(NSURL *)resourceDestination
{
  if (!data) {
    return nil;
  }

  NSError *error = nil;
  NSDictionary<NSString *, NSData *> *dictionary = [NSPropertyListSerialization propertyListWithData:data
                                                                                             options:0
                                                                                              format:nil
                                                                                               error:&error];
  if (error) {
    DECReportMustFix(@"NSData could not be converted to DEPatchPasteboard %@", error);
    return nil;
  }

  BOOL hasRequiredFields = NO;

  NSArray<DEPatchInstance *> *subpatches = _subpatchesFromData(dictionary[kDECopyPatchGraphInstancesKey]);
  NSArray<DEConnectionModel *> *connections = _connectionsFromData(dictionary[kDECopyPatchGraphConnectionsKey]);
  DEPatchGraph *graph;

  if (subpatches && subpatches.count > 0) {
    hasRequiredFields = YES;
    graph = [DEPatchGraph patchGraphWithPatches:subpatches connections:connections ?: @[]];
  }

  DELayerHierarchy *hierarchy = _layerHierarchyFromData(dictionary[kDECopyLayerHierarchyKey]);
  DIdentifierDictionary<DEValue *> *values = _valuesFromData(dictionary[kDECopyValuesKey]);
  NSDictionary<NSString *, DEExternalComponent *> *externalComponents =
    _externalComponentsFromData(dictionary[kDECopyExternalComponentsKey], resourceDestination);
  NSDictionary<NSString *, DEComponentAndValues *> *documentComponents =
    _documentComponentsFromData(dictionary[kDECopyDocumentComponentsKey], resourceDestination);
  NSURL *resourceCachePath = _urlFromData(dictionary[kDECopyResourceCachePath]);
  NSArray<DEResourceInfo *> *resources = _resourcesFromData(dictionary[kDECopyResourcesInfoKey]);

  if (documentComponents && documentComponents.count > 0) {
    hasRequiredFields = YES;
  }

  if (!hasRequiredFields) {
    return nil;
  }

  return [[DEPatchPasteboard alloc] initWithGraph:graph
                                        hierarchy:hierarchy
                                           values:values
                                        resources:resources
                               resourcesCachePath:resourceCachePath
                               externalComponents:externalComponents ?: @{}
                               documentComponents:documentComponents ?: @{}];
}

- (nullable NSData *)serializedData
{
  NSMutableDictionary<NSString *, NSData *> *dictionary = [NSMutableDictionary dictionary];
  if (NSData *d = _dataFromSubpatches(self.graph.patches)) {
    dictionary[kDECopyPatchGraphInstancesKey] = d;
  }
  if (NSData *d = _dataFromConnections(self.graph.connections)) {
    dictionary[kDECopyPatchGraphConnectionsKey] = d;
  }
  if (NSData *d = _dataFromLayerHierarchy(self.hierarchy)) {
    dictionary[kDECopyLayerHierarchyKey] = d;
  }
  if (NSData *d = _dataFromValues(self.values)) {
    dictionary[kDECopyValuesKey] = d;
  }
  if (NSData *d = _dataFromExternalComponents(self.externalComponents)) {
    dictionary[kDECopyExternalComponentsKey] = d;
  }
  if (NSData *d = _dataFromDocumentComponents(self.documentComponents)) {
    dictionary[kDECopyDocumentComponentsKey] = d;
  }
  if (NSData *d = [self.resourcesCachePath.path dataUsingEncoding:NSUTF8StringEncoding]) {
    dictionary[kDECopyResourceCachePath] = d;
  }
  if (NSData *d = _dataFromResources(self.resources)) {
    dictionary[kDECopyResourcesInfoKey] = d;
  }

  NSError *error = nil;
  NSData *data = [NSPropertyListSerialization dataWithPropertyList:dictionary
                                                            format:NSPropertyListBinaryFormat_v1_0
                                                           options:0
                                                             error:&error];
  if (!data) {
    DECReportMustFix(@"DEPatchPasteboard could not be converted to NSData %@", error);
    return nil;
  }

  return data;
}

- (nullable NSData *)serializedFlatBufferData
{
  dflatbuffers::FlatBufferBuilder builder;

  auto formatOffset = builder.CreateString(kDEPasteboardJSONFormat.UTF8String);

  // Patches
  dflatbuffers::Offset<dflatbuffers::Vector<dflatbuffers::Offset<PatchF>>> patchesOffset = 0;
  if (self.graph.patches.count > 0) {
    std::vector<dflatbuffers::Offset<PatchF>> patchesVec;
    patchesVec.reserve(self.graph.patches.count);
    for (DEPatchInstance *patch in self.graph.patches) {
      patchesVec.push_back(pack(builder, wirePatchFromPatchModel(patch)));
    }
    patchesOffset = builder.CreateVector(patchesVec);
  }

  // Connections
  dflatbuffers::Offset<dflatbuffers::Vector<dflatbuffers::Offset<ConnectionF>>> connectionsOffset = 0;
  if (self.graph.connections.count > 0) {
    std::vector<dflatbuffers::Offset<ConnectionF>> connectionsVec;
    connectionsVec.reserve(self.graph.connections.count);
    for (DEConnectionModel *connection in self.graph.connections) {
      connectionsVec.push_back(pack(builder, wireConnectionFromConnectionModel(connection)));
    }
    connectionsOffset = builder.CreateVector(connectionsVec);
  }

  // Layer hierarchy
  dflatbuffers::Offset<engine::ModelLayerF> layerHierarchyOffset = 0;
  if (self.hierarchy) {
    ModelLayer layerHierarchy = wireModelLayerHierarchyFromLayerHierarchyModel(self.hierarchy.root);
    layerHierarchyOffset = pack(builder, layerHierarchy);
  }

  // Values
  dflatbuffers::Offset<engine::MapIDValue> valuesOffset = 0;
  if (self.values && self.values.count > 0) {
    engine::DValueMap engineValues = NSDictionaryReader<folly::F14FastMap<engine::ID, engine::Value>>(
      self.values, [](std::pair<NSNumber *, DEValue *> &&pair) {
        return std::make_pair(pair.first.deIdentifierValue, (pair.second).wireValue);
      });
    valuesOffset = pack(builder, engineValues);
  }

  // Document components
  dflatbuffers::Offset<engine::MapStringComponentAndValues> documentComponentsOffset = 0;
  if (self.documentComponents && self.documentComponents.count > 0) {
    auto engineDocComponents = wireDocumentComponentsFromDocumentComponentsDictionary(self.documentComponents);
    documentComponentsOffset = pack(builder, engineDocComponents);
  }

  // External components
  dflatbuffers::Offset<engine::MapStringExternalComponent> externalComponentsOffset = 0;
  if (self.externalComponents && self.externalComponents.count > 0) {
    auto engineExtComponents = wireExternalComponentsFromExternalComponentsDictionary(self.externalComponents);
    externalComponentsOffset = pack(builder, engineExtComponents);
  }

  // Resources path
  dflatbuffers::Offset<dflatbuffers::String> resourcesPathOffset = 0;
  if (self.resourcesCachePath.path) {
    resourcesPathOffset = builder.CreateString(self.resourcesCachePath.path.UTF8String);
  }

  // Resources dict (serialized as JSON string)
  dflatbuffers::Offset<dflatbuffers::String> resourcesDictOffset = 0;
  if (self.resources.count > 0) {
    NSData *resourcesData = _dataFromResources(self.resources);
    if (resourcesData) {
      NSString *resourcesJSON = [[NSString alloc] initWithData:resourcesData encoding:NSUTF8StringEncoding];
      if (resourcesJSON) {
        resourcesDictOffset = builder.CreateString(resourcesJSON.UTF8String);
      }
    }
  }

  auto pasteboard = CreatePasteboard(builder,
                                     formatOffset,
                                     kDEPasteboardJSONVersion,
                                     patchesOffset,
                                     connectionsOffset,
                                     layerHierarchyOffset,
                                     valuesOffset,
                                     documentComponentsOffset,
                                     externalComponentsOffset,
                                     resourcesPathOffset,
                                     resourcesDictOffset);

  FinishPasteboardBuffer(builder, pasteboard);
  return _dataFromFBBuilder(builder);
}

+ (nullable DEPatchPasteboard *)patchPasteboardWithFlatBufferData:(NSData *)data
                                              resourceDestination:(NSURL *)resourceDestination
{
  if (!data || data.length == 0) {
    return nil;
  }

  auto verifier = dflatbuffers::Verifier(static_cast<const uint8_t *>(data.bytes), data.length);
  if (!VerifyPasteboardBuffer(verifier)) {
    return nil;
  }

  auto fb = GetPasteboard(data.bytes);
  if (!fb) {
    return nil;
  }

  // Validate format
  if (fb->format()) {
    NSString *format = [NSString stringWithUTF8String:fb->format()->c_str()];
    if (![format isEqualToString:kDEPasteboardJSONFormat]) {
      return nil;
    }
  }

  BOOL hasRequiredFields = NO;

  // Patches & connections
  NSMutableArray<DEPatchInstance *> *patches = [NSMutableArray array];
  if (fb->patches()) {
    for (dflatbuffers::uoffset_t i = 0; i < fb->patches()->size(); i++) {
      auto enginePatch = unpack(fb->patches()->Get(i));
      DEPatchInstance *p = patchModelFromWirePatch(enginePatch);
      if (p) {
        [patches addObject:p];
      }
    }
  }

  NSMutableArray<DEConnectionModel *> *connections = [NSMutableArray array];
  if (fb->connections()) {
    for (dflatbuffers::uoffset_t i = 0; i < fb->connections()->size(); i++) {
      DEConnectionModel *c = connectionModelFromWireConnection(unpack(fb->connections()->Get(i)));
      if (c) {
        [connections addObject:c];
      }
    }
  }

  DEPatchGraph *graph = nil;
  if (patches.count > 0) {
    hasRequiredFields = YES;
    graph = [DEPatchGraph patchGraphWithPatches:patches connections:connections ?: @[]];
  }

  // Layer hierarchy
  DELayerHierarchy *hierarchy = nil;
  if (fb->layerHierarchy()) {
    engine::ModelLayer modelLayer = unpack(fb->layerHierarchy());
    DELayer *layer = layerHierarchyModelFromWireEditorLayerHierarchy(modelLayer);
    if (layer) {
      hierarchy = [DELayerHierarchy newWithRoot:layer];
    }
  }

  // Values
  DIdentifierDictionary<DEValue *> *values = nil;
  if (fb->values()) {
    DValueMap engineValues = unpack(fb->values());
    values = DIdentifierDictionaryWriter(engineValues, [](const auto &pair) -> std::pair<DEIdentifier, DEValue *> {
      return std::pair<DEIdentifier, DEValue *> {pair.first, [DEValue valueWithWireValue:pair.second]};
    });
  }

  // Document components
  NSDictionary<NSString *, DEComponentAndValues *> *documentComponents = nil;
  if (fb->documentComponents()) {
    diamond::map<std::string, ComponentAndValues> engineDocComponents = unpack(fb->documentComponents());
    documentComponents = documentComponentsFromWireDocumentComponents(engineDocComponents, resourceDestination);
  }

  // External components
  NSDictionary<NSString *, DEExternalComponent *> *externalComponents = nil;
  if (fb->externalComponents()) {
    diamond::map<std::string, ExternalComponent> engineExtComponents = unpack(fb->externalComponents());
    externalComponents = externalComponentsFromWireExternalComponents(engineExtComponents, resourceDestination);
  }

  // Resources path
  NSURL *resourceCachePath = nil;
  if (fb->resourcesPath()) {
    NSString *path = [NSString stringWithUTF8String:fb->resourcesPath()->c_str()];
    if (path.length > 0) {
      resourceCachePath = [NSURL fileURLWithPath:path];
    }
  }

  // Resources dict
  NSArray<DEResourceInfo *> *resources = nil;
  if (fb->resourcesDict()) {
    NSString *resourcesJSON = [NSString stringWithUTF8String:fb->resourcesDict()->c_str()];
    NSData *resourcesData = [resourcesJSON dataUsingEncoding:NSUTF8StringEncoding];
    resources = _resourcesFromData(resourcesData);
  }

  if (documentComponents && documentComponents.count > 0) {
    hasRequiredFields = YES;
  }

  if (!hasRequiredFields) {
    return nil;
  }

  return [[DEPatchPasteboard alloc] initWithGraph:graph
                                        hierarchy:hierarchy
                                           values:values
                                        resources:resources
                               resourcesCachePath:resourceCachePath
                               externalComponents:externalComponents ?: @{}
                               documentComponents:documentComponents ?: @{}];
}

- (nullable NSString *)serializedJSONString
{
  NSData *flatBufferData = [self serializedFlatBufferData];
  if (!flatBufferData) {
    return nil;
  }

  NSError *error = nil;
  NSString *json = [[DEFlatBuffersJSONConverter pasteboardConverter] jsonFromFlatBufferData:flatBufferData
                                                                                      error:&error];
  if (!json) {
    DECReportMustFix(@"Failed to convert pasteboard to JSON: %@", error);
  }
  return json;
}

+ (nullable DEPatchPasteboard *)patchPasteboardWithJSONString:(NSString *)jsonString
                                          resourceDestination:(NSURL *)resourceDestination
{
  if (!jsonString || jsonString.length == 0) {
    return nil;
  }

  NSError *error = nil;
  NSData *flatBufferData = [[DEFlatBuffersJSONConverter pasteboardConverter] flatBufferDataFromJSON:jsonString
                                                                                              error:&error];
  if (error || !flatBufferData) {
    return nil;
  }

  return [self patchPasteboardWithFlatBufferData:flatBufferData resourceDestination:resourceDestination];
}

@end

NS_ASSUME_NONNULL_END
