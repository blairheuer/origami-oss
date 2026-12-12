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

#import "DEPatchModel+TestUtils.h"

#import <EditorModel/DEModel.h>
#import <EditorRemodel/DEEditorFocus.h>
#import <Model/DComponentReference+Utils.h>
#import <Model/DEConnectionModel+Utils.h>
#import <Model/DELayer+Utils.h>
#import <Model/DELayerHierarchy.h>
#import <Model/DEPatchEditorData+Utils.h>
#import <Model/DEPatchModel+Utils.h>
#import <Model/DETypeInfo+Factories.h>
#import <Model/NSNumber+DEIdentifier.h>
#import <Utils/NSArray+DAdditions.h>

@implementation DEPatchModel (TestUtils)

+ (instancetype)_fakePatch:(DEIdentifier)identifier withConfig:(NSDictionary *)patchConfig
{
  return [[self class] _fakePatch:identifier
                      patchConfig:patchConfig
                  subpatchConfigs:patchConfig[@"subpatches"]
                   portToPatchMap:nil];
}

+ (instancetype)_fakePatch:(DEIdentifier)identifier
               patchConfig:(NSDictionary *)patchConfig
           subpatchConfigs:(NSDictionary *)subpatchConfigs
            portToPatchMap:(NSDictionary **)outPortToPatchMap
{
  NSMutableArray *patches = [NSMutableArray array];
  NSMutableArray *connections = [NSMutableArray array];
  NSMutableDictionary *portToPatchMap = [NSMutableDictionary dictionary];

  // Grab connections out of the subpatch configs.
  NSDictionary *_Nullable conns = nil;
  if (subpatchConfigs[@"conns"]) {
    conns = subpatchConfigs[@"conns"];
    NSMutableDictionary *mutableSubpatchConfigs = [subpatchConfigs mutableCopy];
    [mutableSubpatchConfigs removeObjectForKey:@"conns"];
    subpatchConfigs = [mutableSubpatchConfigs copy];
  }

  NSArray *patchIdentifiers =
    [[subpatchConfigs allKeys] sortedArrayUsingComparator:^NSComparisonResult(id obj1, id obj2) {
      return [obj1 compare:obj2];
    }];

  NSArray *inputs = [patchConfig[@"inputs"] mapObjects:^id(id obj, NSUInteger idx, BOOL *stop) {
    portToPatchMap[obj] = @(identifier);
    if ([obj isKindOfClass:[NSNumber class]]) {
      return [[DEPortModel alloc] initWithName:@""
                                    identifier:[obj deIdentifierValue]
                                           tag:idx
                                      typeInfo:[DETypeInfo typeInfoWithType:DEValueType::FLOAT]
                                  defaultValue:[DEValue valueWithFloat:0]
                                    editorData:[DEPortEditorData defaultEditorData]
                                  loopBehavior:DEPortLoopBehavior::Default
                                 virtualPortID:DEIdentifierInvalid];
    } else {
      NSNumber *portId = obj[@"identifier"];
      DETypeInfo *typeInfo = obj[@"type_info"];
      DEValue *defaultValue = obj[@"default_value"];
      return [[DEPortModel alloc] initWithName:@""
                                    identifier:[portId deIdentifierValue]
                                           tag:0
                                      typeInfo:typeInfo
                                  defaultValue:defaultValue
                                    editorData:[DEPortEditorData defaultEditorData]
                                  loopBehavior:DEPortLoopBehavior::Default
                                 virtualPortID:DEIdentifierInvalid];
    }
  }];

  NSArray *outputs = [patchConfig[@"outputs"] mapObjects:^id(id obj, NSUInteger idx, BOOL *stop) {
    portToPatchMap[obj] = @(identifier);
    return [[DEPortModel alloc] initWithName:@""
                                  identifier:[obj deIdentifierValue]
                                         tag:100 + idx
                                    typeInfo:[DETypeInfo typeInfoWithType:DEValueType::FLOAT]
                                defaultValue:[DEValue valueWithFloat:0]
                                  editorData:[DEPortEditorData defaultEditorData]
                                loopBehavior:DEPortLoopBehavior::Default
                               virtualPortID:DEIdentifierInvalid];
  }];

  [patchIdentifiers enumerateObjectsUsingBlock:^(id patchIdentifier, NSUInteger idx, BOOL *stop) {
    NSDictionary *subpatchConfig = subpatchConfigs[patchIdentifier];

    NSDictionary *subPortToPatchMap;
    auto *patch = [DEBuiltinInstance _fakePatch:[patchIdentifier deIdentifierValue]
                                    patchConfig:subpatchConfig
                                subpatchConfigs:subpatchConfig[@"subpatches"]
                                 portToPatchMap:&subPortToPatchMap];
    [patches addObject:patch];

    if (subPortToPatchMap) {
      [portToPatchMap addEntriesFromDictionary:subPortToPatchMap];
    }
  }];

  [conns enumerateKeysAndObjectsUsingBlock:^(id toPortIdentifier, id fromPortIdentifier, BOOL *innerStop) {
    [connections
      addObject:[DEConnectionModel modelWithFromPortIdentifier:[fromPortIdentifier deIdentifierValue]
                                             ofPatchIdentifier:[portToPatchMap[fromPortIdentifier] deIdentifierValue]
                                              toPortIdentifier:[toPortIdentifier deIdentifierValue]
                                             ofPatchIdentifier:[portToPatchMap[toPortIdentifier] deIdentifierValue]]];
  }];

  if (outPortToPatchMap) {
    *outPortToPatchMap = portToPatchMap;
  }

  NSString *_Nullable prototype = patchConfig[@"prototype"];
  DEPatchType type = (DEPatchType)[(patchConfig[@"type"] ?: @(DEPatchTypeNormal))unsignedIntegerValue];

  DELayer *layerHierarchyRoot = [DELayer modelWithIdentifier:identifier sublayers:@[] maskedLayers:@[]];

  return [[self class] modelWithIdentifier:identifier
                                   builtin:0
                                 prototype:(NSString *_Nonnull)prototype
                        componentReference:[DComponentReference emptyButNotSureWhatThisShouldBe]
                                      type:type
                                      name:@""
                                    inputs:inputs.count ? [inputs copy] : @[]
                                   outputs:outputs.count ? [outputs copy] : @[]
                                patchGraph:[DEPatchGraph patchGraphWithPatches:patches connections:connections]
                            layerHierarchy:[DELayerHierarchy newWithRoot:layerHierarchyRoot]
                                editorData:patchConfig[@"editorData"]
                       replaceableBuiltins:nil
                          isPatchEphemeral:NO];
}

@end

NS_ASSUME_NONNULL_BEGIN

@implementation DEBuiltinInstance (TestUtils)
+ (instancetype)_fakeInstance:(DEIdentifier)identifier
                   withInputs:(NSArray<NSNumber *> *)inputs
                   andOutputs:(NSArray<NSNumber *> *)outputs
{
  NSArray<DEPortModel *> *inputPorts = [inputs mapObjects:^DEPortModel *(NSNumber *obj, NSUInteger idx, BOOL *stop) {
    return [[DEPortModel alloc] initWithName:@""
                                  identifier:[obj deIdentifierValue]
                                         tag:idx
                                    typeInfo:[DETypeInfo typeInfoWithType:DEValueType::FLOAT]
                                defaultValue:[DEValue valueWithFloat:0]
                                  editorData:[DEPortEditorData defaultEditorData]
                                loopBehavior:DEPortLoopBehavior::Default
                               virtualPortID:DEIdentifierInvalid];
  }];

  NSArray<DEPortModel *> *outputPorts = [outputs mapObjects:^DEPortModel *(NSNumber *obj, NSUInteger idx, BOOL *stop) {
    return [[DEPortModel alloc] initWithName:@""
                                  identifier:[obj deIdentifierValue]
                                         tag:100 + idx
                                    typeInfo:[DETypeInfo typeInfoWithType:DEValueType::FLOAT]
                                defaultValue:[DEValue valueWithFloat:0]
                                  editorData:[DEPortEditorData defaultEditorData]
                                loopBehavior:DEPortLoopBehavior::Default
                               virtualPortID:DEIdentifierInvalid];
  }];

  return [DEBuiltinInstance modelWithIdentifier:identifier
                                        builtin:0
                                      prototype:@""
                             componentReference:[DComponentReference emptyButNotSureWhatThisShouldBe]
                                           type:DEPatchTypeNormal
                                           name:@""
                                         inputs:[inputPorts copy]
                                        outputs:[outputPorts copy]
                                     patchGraph:nil
                                 layerHierarchy:nil
                                     editorData:[DEPatchEditorData emptyRootEditorData]
                            replaceableBuiltins:nil
                               isPatchEphemeral:NO];
}

@end

@implementation DEComponent (TestUtils)
+ (instancetype)_fakeComponent:(DEIdentifier)identifier
                    withInputs:(NSArray<NSNumber *> *)inputs
                    andOutputs:(NSArray<NSNumber *> *)outputs
{
  NSArray<DEPortModel *> *inputPorts = [inputs mapObjects:^DEPortModel *(NSNumber *obj, NSUInteger idx, BOOL *stop) {
    return [[DEPortModel alloc] initWithName:@""
                                  identifier:[obj deIdentifierValue]
                                         tag:idx
                                    typeInfo:[DETypeInfo typeInfoWithType:DEValueType::FLOAT]
                                defaultValue:[DEValue valueWithFloat:0]
                                  editorData:[DEPortEditorData defaultEditorData]
                                loopBehavior:DEPortLoopBehavior::Default
                               virtualPortID:DEIdentifierInvalid];
  }];

  NSArray<DEPortModel *> *outputPorts = [outputs mapObjects:^DEPortModel *(NSNumber *obj, NSUInteger idx, BOOL *stop) {
    return [[DEPortModel alloc] initWithName:@""
                                  identifier:[obj deIdentifierValue]
                                         tag:100 + idx
                                    typeInfo:[DETypeInfo typeInfoWithType:DEValueType::FLOAT]
                                defaultValue:[DEValue valueWithFloat:0]
                                  editorData:[DEPortEditorData defaultEditorData]
                                loopBehavior:DEPortLoopBehavior::Default
                               virtualPortID:DEIdentifierInvalid];
  }];

  return [DEComponent modelWithIdentifier:identifier
                                  builtin:0
                                prototype:@""
                       componentReference:[DComponentReference emptyButNotSureWhatThisShouldBe]
                                     type:DEPatchTypeNormal
                                     name:@""
                                   inputs:[inputPorts copy]
                                  outputs:[outputPorts copy]
                               patchGraph:nil
                           layerHierarchy:nil
                               editorData:[DEPatchEditorData emptyRootEditorData]
                      replaceableBuiltins:nil
                         isPatchEphemeral:NO];
}

@end
NS_ASSUME_NONNULL_END

@implementation DERoot (TestUtils)

+ (instancetype)_fakeRoot:(NSDictionary *)subpatchConfigs
{
  return [self _fakePatch:DEIdentifierInvalid patchConfig:@{} subpatchConfigs:subpatchConfigs portToPatchMap:nil];
}

@end
