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

#import "DEVariableFontComponentBuilder.h"

#import <EditorLib/DEPatchLibrary.h>
#import <EditorLib/DEPatchLibraryMain.h>
#import <Model/DComponentReference+Utils.h>
#import <Model/DECommonPatches.h>
#import <Model/DECommonPorts.h>
#import <Model/DEComponentAndValues+Utils.h>
#import <Model/DEConnectionModel+Utils.h>
#import <Model/DELibraryInstance.h>
#import <Model/DEPatchEditorData+Mutations.h>
#import <Model/DEPatchEditorData+Utils.h>
#import <Model/DEPatchEditorDataLibraryInfo.h>
#import <Model/DEPatchEditorDataLibraryInfoBuilder.h>
#import <Model/DEPatchGraph.h>
#import <Model/DEPatchModel.h>
#import <Model/DEPatchModel+Search.h>
#import <Model/DEPortEditorData.h>
#import <Model/DEPortModel.h>
#import <Model/DETypeInfo.h>
#import <Model/DETypeInfo+Factories.h>
#import <Model/DEValue.h>
#import <Model/DEValueType.h>
#import <diamond/foundation/builtins.h>

#import "DEVariableFontAxis.h"

NS_ASSUME_NONNULL_BEGIN

// Engine port tags for builtin.structure.setObjectForKey. See SetObjectForKeyPatch
// in xplat/diamond/Engine/Engine/builtins/structure_patches.h.
static const DEIdentifier kSetObjectForKeyObjectTag = 1;
static const DEIdentifier kSetObjectForKeyKeyTag = 2;
static const DEIdentifier kSetObjectForKeyValueTag = 3;
static const DEIdentifier kSetObjectForKeyResultTag = 100;

@implementation DEVariableFontComponentBuilder

+ (nullable DEComponentAndValues *)componentAndValuesForFontDisplayName:(NSString *)displayName
                                                         postScriptName:(NSString *)postScriptName
                                                                   axes:(NSArray<DEVariableFontAxis *> *)axes
                                                           patchLibrary:(DEPatchLibrary *)patchLibrary
{
  if (postScriptName.length == 0) {
    return nil;
  }

  const DEValueSubtype fontSubtype = {.unstructuredSubtype = DEValueSubtypeUnstructured::Font};
  DETypeInfo *const fontTypeInfo = [DETypeInfo typeInfoWithType:DEValueType::UNSTRUCTURED subtype:fontSubtype];

  const DEIdentifier mainIdentifier = DEIdentifierCreate();

  NSMutableArray<DEPortModel *> *const inputPorts = [NSMutableArray array];
  NSMutableArray<DEPatchInstance *> *const patches = [NSMutableArray array];
  NSMutableArray<DEConnectionModel *> *const connections = [NSMutableArray array];
  // Static values for the internal Key ports, keyed by port identifier.
  NSMutableDictionary<NSNumber *, DEValue *> *const changedValues = [NSMutableDictionary dictionary];

  // Hidden Font input port carrying the PostScript name (read by the embedded-font scanner).
  const DEIdentifier fontPortID = DEIdentifierCreate();
  DEPortModel *const fontInputPort = [[DEPortModel alloc] initWithName:displayName
                                                            identifier:fontPortID
                                                                   tag:0
                                                              typeInfo:fontTypeInfo
                                                          defaultValue:[DEValue valueWithUnstructured:postScriptName]
                                                            editorData:[DEPortEditorData hidePort]
                                                          loopBehavior:DEPortLoopBehavior::Default
                                                         virtualPortID:DEIdentifierInvalid];
  [inputPorts addObject:fontInputPort];

  // First node: set key "name" to the Font input. Its Object-in is left
  // unconnected so it uses its empty-Map default.
  DEPatchInstance *const nameNode = [self _appendSetObjectForKeyNodeToPatches:patches
                                                                  connections:connections
                                                                changedValues:changedValues
                                                                    valueType:DEValueType::UNSTRUCTURED
                                                                 valueSubtype:fontSubtype
                                                                    keyString:@"name"
                                                            objectInputSource:nil
                                                                 patchLibrary:patchLibrary];
  if (nameNode == nil) {
    return nil;
  }
  if (![self _appendInputSplitterFromExposedPortID:fontPortID
                                    mainIdentifier:mainIdentifier
                                          typeInfo:fontTypeInfo
                                     targetPatchID:nameNode.identifier
                                      targetPortID:[nameNode inputPortIDForTag:kSetObjectForKeyValueTag]
                                           patches:patches
                                       connections:connections
                                      patchLibrary:patchLibrary]) {
    return nil;
  }

  DEPatchInstance *previousNode = nameNode;
  for (DEVariableFontAxis *const axis in axes) {
    const DEValueSubtype floatSubtype = {.floatSubtype = DEValueSubtypeFloat::Generic};
    DETypeInfo *const axisTypeInfo = [DETypeInfo typeInfoWithType:DEValueType::FLOAT
                                                          subtype:floatSubtype
                                                     minimumValue:[DEValue valueWithFloat:axis.minimumValue]
                                                     maximumValue:[DEValue valueWithFloat:axis.maximumValue]];
    const DEIdentifier axisPortID = DEIdentifierCreate();
    DEPortModel *const axisPort = [[DEPortModel alloc] initWithName:axis.displayName
                                                         identifier:axisPortID
                                                                tag:0
                                                           typeInfo:axisTypeInfo
                                                       defaultValue:[DEValue valueWithFloat:axis.defaultValue]
                                                         editorData:[DEPortEditorData defaultEditorData]
                                                       loopBehavior:DEPortLoopBehavior::Default
                                                      virtualPortID:DEIdentifierInvalid];
    [inputPorts addObject:axisPort];

    DEPatchInstance *const axisNode = [self _appendSetObjectForKeyNodeToPatches:patches
                                                                    connections:connections
                                                                  changedValues:changedValues
                                                                      valueType:DEValueType::FLOAT
                                                                   valueSubtype:floatSubtype
                                                                      keyString:axis.tag
                                                              objectInputSource:previousNode
                                                                   patchLibrary:patchLibrary];
    if (axisNode == nil) {
      return nil;
    }
    if (![self _appendInputSplitterFromExposedPortID:axisPortID
                                      mainIdentifier:mainIdentifier
                                            typeInfo:axisTypeInfo
                                       targetPatchID:axisNode.identifier
                                        targetPortID:[axisNode inputPortIDForTag:kSetObjectForKeyValueTag]
                                             patches:patches
                                         connections:connections
                                        patchLibrary:patchLibrary]) {
      return nil;
    }
    previousNode = axisNode;
  }

  // Exposed output port = the final Map, produced through a group-output splitter.
  const DEIdentifier outputPortID = DEIdentifierCreate();
  DEPortModel *const outputPort = [[DEPortModel alloc] initWithName:@"Font"
                                                         identifier:outputPortID
                                                                tag:0
                                                           typeInfo:fontTypeInfo
                                                       defaultValue:[DEValue valueWithUnstructured:postScriptName]
                                                         editorData:[DEPortEditorData defaultEditorData]
                                                       loopBehavior:DEPortLoopBehavior::Default
                                                      virtualPortID:DEIdentifierInvalid];

  DELibraryInstance outputSplitter = [[patchLibrary variantPatchForPrototype:DEPatchPrototypeGroupOutput
                                                                withPortType:fontTypeInfo.type
                                                           preferPortSubtype:fontTypeInfo.subtype] newUniqueInstance];
  if (outputSplitter.instance == nil) {
    return nil;
  }
  [patches addObject:outputSplitter.instance];
  [connections
    addObject:[DEConnectionModel
                modelWithFromPortIdentifier:[previousNode outputPortIDForTag:kSetObjectForKeyResultTag]
                          ofPatchIdentifier:previousNode.identifier
                           toPortIdentifier:[outputSplitter.instance inputPortIDForTag:DESplitterPortTagInput]
                          ofPatchIdentifier:outputSplitter.instance.identifier]];
  [connections addObject:[DEConnectionModel modelWithFromPortIdentifier:[outputSplitter.instance
                                                                          outputPortIDForTag:DESplitterPortTagResult]
                                                      ofPatchIdentifier:outputSplitter.instance.identifier
                                                       toPortIdentifier:outputPortID
                                                      ofPatchIdentifier:mainIdentifier]];

  // Assemble the hidden local component.
  NSString *const prototype = [DEComponent generateComponentPrototypeWithIdentifier:DEIdentifierCreate()];
  DEPatchEditorDataLibraryInfo *const libraryInfo =
    [[[DEPatchEditorDataLibraryInfoBuilder patchEditorDataLibraryInfo] withTags:@[ @"hidden" ]] build];
  DEPatchEditorData *const editorData =
    [[DEPatchEditorData editorDataWithPosition:CGPointZero] modelWithLibraryInfo:libraryInfo];

  DEComponent *const component =
    [DEComponent modelWithIdentifier:mainIdentifier
                             builtin:static_cast<DEIdentifier>(diamond::engine::Builtin::DO_NOTHING)
                           prototype:prototype
                  componentReference:[DComponentReference componentReferenceForNewDocumentComponentMain]
                                type:DEPatchTypeNormal
                                name:displayName
                              inputs:inputPorts
                             outputs:@[ outputPort ]
                          patchGraph:[DEPatchGraph patchGraphWithPatches:patches connections:connections]
                      layerHierarchy:nil
                          editorData:editorData
                 replaceableBuiltins:nil
                    isPatchEphemeral:NO];

  return [DEComponentAndValues mainComponentModelWithFilteredStaticValuesFromPatch:component
                                                                 changedPortValues:changedValues
                                                              baseStaticPortValues:nil
                                                            generateNewIdentifiers:NO];
}

#pragma mark - Helpers

/// Creates a `setObjectForKey` patch variant for the given value type, appends it
/// to `patches`, records its Key static value, and (when `objectInputSource` is
/// non-nil) chains that source's Result into this node's Object input. Returns the
/// created instance, or nil if the variant could not be created.
+ (nullable DEPatchInstance *)_appendSetObjectForKeyNodeToPatches:(NSMutableArray<DEPatchInstance *> *)patches
                                                      connections:(NSMutableArray<DEConnectionModel *> *)connections
                                                    changedValues:
                                                      (NSMutableDictionary<NSNumber *, DEValue *> *)changedValues
                                                        valueType:(DEValueType)valueType
                                                     valueSubtype:(DEValueSubtype)valueSubtype
                                                        keyString:(NSString *)keyString
                                                objectInputSource:(nullable DEPatchInstance *)objectInputSource
                                                     patchLibrary:(DEPatchLibrary *)patchLibrary
{
  DELibraryInstance node = [[patchLibrary variantPatchForPrototype:DEPatchPrototypeSetValueForKey
                                                      withPortType:valueType
                                                 preferPortSubtype:valueSubtype] newUniqueInstance];
  if (node.instance == nil) {
    return nil;
  }
  [patches addObject:node.instance];

  changedValues[@([node.instance inputPortIDForTag:kSetObjectForKeyKeyTag])] = [DEValue valueWithString:keyString];

  if (objectInputSource != nil) {
    [connections
      addObject:[DEConnectionModel
                  modelWithFromPortIdentifier:[objectInputSource outputPortIDForTag:kSetObjectForKeyResultTag]
                            ofPatchIdentifier:objectInputSource.identifier
                             toPortIdentifier:[node.instance inputPortIDForTag:kSetObjectForKeyObjectTag]
                            ofPatchIdentifier:node.instance.identifier]];
  }

  return node.instance;
}

/// Wires an exposed input port (on the component main) to an internal target port
/// through a group-input splitter. Returns NO if the splitter could not be created.
+ (BOOL)_appendInputSplitterFromExposedPortID:(DEIdentifier)exposedPortID
                               mainIdentifier:(DEIdentifier)mainIdentifier
                                     typeInfo:(DETypeInfo *)typeInfo
                                targetPatchID:(DEIdentifier)targetPatchID
                                 targetPortID:(DEIdentifier)targetPortID
                                      patches:(NSMutableArray<DEPatchInstance *> *)patches
                                  connections:(NSMutableArray<DEConnectionModel *> *)connections
                                 patchLibrary:(DEPatchLibrary *)patchLibrary
{
  DELibraryInstance splitter = [[patchLibrary variantPatchForPrototype:DEPatchPrototypeGroupInput
                                                          withPortType:typeInfo.type
                                                     preferPortSubtype:typeInfo.subtype] newUniqueInstance];
  if (splitter.instance == nil) {
    return NO;
  }
  [patches addObject:splitter.instance];

  [connections addObject:[DEConnectionModel
                           modelWithFromPortIdentifier:exposedPortID
                                     ofPatchIdentifier:mainIdentifier
                                      toPortIdentifier:[splitter.instance inputPortIDForTag:DESplitterPortTagInput]
                                     ofPatchIdentifier:splitter.instance.identifier]];
  [connections addObject:[DEConnectionModel
                           modelWithFromPortIdentifier:[splitter.instance outputPortIDForTag:DESplitterPortTagResult]
                                     ofPatchIdentifier:splitter.instance.identifier
                                      toPortIdentifier:targetPortID
                                     ofPatchIdentifier:targetPatchID]];
  return YES;
}

@end

NS_ASSUME_NONNULL_END
