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

#import "DEModelUpgradeUtils.h"

#import <Model/DEConnectionModel.h>
#import <Model/DEPatchEditorData.h>
#import <Model/DEPatchEditorDataLibraryInfo.h>
#import <Model/DEPatchGraph.h>
#import <Model/DEPatchModel+Enumerate.h>
#import <Model/DEPatchModel+Search.h>
#import <Model/DEPortModel.h>
#import <Model/DEPortModel+Classifications.h>
#import <Model/DETypeInfo.h>
#import <Model/DEValue+Classifications.h>
#import <Model/DEValue+ResourceUtils.h>

NS_ASSUME_NONNULL_BEGIN

static inline DEIdentifier
layerIDForPortValue(DEValue *value, const DEIdentifier portID, DEPatchGraph *const patchGraph)
{
  // This will coerce other Unstructured values into an identifier, so we use it to filter out things
  // that are definitely not layer identifiers, but then need to validate further by checking the port.
  if (const DEIdentifier layerID = value.identifierLegacyValue) {
    // We have what seems to be a layerID, but find the port to confirm the type matches.
    __block BOOL isLayerValuePort = NO;
    [patchGraph findPortWithIdentifier:portID
                        withFoundBlock:^(DEPortModel *port, DEPatchInstance *owner, BOOL isInput, NSUInteger idx) {
                          isLayerValuePort = port.typeInfo.type == DEValueType::UNSTRUCTURED &&
                            port.typeInfo.subtype.unstructuredSubtype == DEValueSubtypeUnstructured::LayerID;
                        }];
    if (isLayerValuePort) {
      // Looks like a duck and quacks like a duck, so probably a duck!
      return layerID;
    }
  }
  return DEIdentifierInvalid;
}

DIdentifierDictionary<DEValue *> *remapPortValuesWithPreviousPatchGraph(DIdentifierDictionary<DEValue *> *portValues,
                                                                        DEPatchGraph *patchGraph,
                                                                        DEIdentifierMap identifierMap,
                                                                        DEIdentifier oldLayerIDToForceRemap,
                                                                        DEIdentifier newLayerIDToForceRemap,
                                                                        BOOL remapLayersBySearchingRecursivelyMatches,
                                                                        DEPatchGraph *otherPatchGraph)
{
  DIdentifierMutableDictionary<DEValue *> *remappedValues = [DIdentifierMutableDictionary new];

  [portValues enumerateObjects:^(DEIdentifier originalID, DEValue *_Nonnull value, BOOL *_Nonnull stop) {
    if (const DEIdentifier layerID = layerIDForPortValue(value, originalID, patchGraph)) {
      if (oldLayerIDToForceRemap != DEIdentifierInvalid && newLayerIDToForceRemap != DEIdentifierInvalid &&
          layerID == oldLayerIDToForceRemap) {
        // If we have a set of layer identifiers that we want to remap and this is the old one,
        // then just map it directly to the new one. This is used to fix instance identifiers
        // when upgrading and update main identifiers when unlinking.
        value = [DEValue valueWithUnstructured:@(newLayerIDToForceRemap)];
      } else if (remapLayersBySearchingRecursivelyMatches) {
        // This seems to be a layer ID, so see if we can find the layer in the source container. If
        // we can, then we should remap this for the destination.
        if ([patchGraph findPatchRecursivelyWithIdentifier_DO_NOT_USE:layerID] != nil) {
          // If the referenced layer IS in the patchGraph, then keep, but remap.
          value = [DEValue valueWithUnstructured:@(identifierMap(layerID))];
        } else if ([otherPatchGraph findPatchWithIdentifier:layerID] != nil) {
          // Leave the value unchanged, it refers to a layer that is remaining unchanged.
        } else {
          // If the referenced layer is NOT the patchGraph, then leave the value unchanged so we keep it as an invalid layer. So it keeps the same expectation.
        }
      }
    } // else, don't do anything to the value

    // Store the value with the new identifier
    [remappedValues setObject:value forIdentifier:identifierMap(originalID)];
  }];

  return remappedValues.immutableCopy;
}

DIdentifierDictionary<DEValue *> *validatePortValueWithPatchGraph(DIdentifierDictionary<DEValue *> *portValues,
                                                                  DEPatchGraph *patchGraph)
{
  // Reuse the remap function with an identity map so it will not remap, just validate layer values.
  return remapPortValuesWithPreviousPatchGraph(
    portValues,
    patchGraph,
    ^(DEIdentifier identifier) {
      return identifier;
    }, // Keep identifiers the same.
    DEIdentifierInvalid,
    DEIdentifierInvalid);
}

DIdentifierDictionary<DEValue *> *
findAllStaticValues_DO_NOT_USE(DEPatchModel *mainComponent,
                               NSDictionary<NSNumber *, DEValue *> *changedPortValues,
                               NSSet<NSNumber *> *_Nullable portValuesToRemove,
                               DIdentifierDictionary<DEValue *> *basePortValuesBeforeChanges,
                               NSMutableSet<NSNumber *> *_Nullable outFilteredValuesToRemove,
                               NSSet<NSNumber *> **_Nullable outStaticPortsWithResources)
{
  DIdentifierMutableDictionary<DEValue *> *outFilteredValues = [DIdentifierMutableDictionary new];

  const BOOL shouldCollectResources = outStaticPortsWithResources != nil;
  DIdentifierMutableDictionary<NSSet<NSNumber *> *> *portsWithStaticResourceValues = [DIdentifierMutableDictionary new];
  NSMutableSet<NSNumber *> *outStaticResources = [NSMutableSet set];

  for (DEPatchModel *subpatch in mainComponent.recursivePatchEnumerator_DO_NOT_USE) {
    if (subpatch == mainComponent) {
      // We don't include the input ports of the main component itself, because these are the inputs of the
      // instance which can be independently changed. We only want the values in the input ports of the subpatches.
      continue;
    }
    for (DEPortModel *port in subpatch.inputs) {
      NSNumber *portID = @(port.identifier);
      if ([portValuesToRemove containsObject:portID]) {
        [outFilteredValuesToRemove addObject:portID];
        continue;
      }
      DEValue *value = changedPortValues[portID];
      value = value ?: [basePortValuesBeforeChanges objectForIdentifier:port.identifier];
      if (value) {
        outFilteredValues[port.identifier] = value;
        if (shouldCollectResources && port.isAbleToReferenceResources) {
          portsWithStaticResourceValues[port.identifier] = value.possibleResourceIDs;
        }
      } else {
        [outFilteredValuesToRemove addObject:portID];
      }
      if (shouldCollectResources && port.defaultValue.isAbleToReferenceResources) {
        [outStaticResources addObjectsFromArray:port.defaultValue.possibleResourceIDs.allObjects];
      }
    }

    if (shouldCollectResources) {
      for (NSString *device in subpatch.editorData.libraryInfo.exampleImages) {
        NSArray<NSNumber *> *deviceExamples = subpatch.editorData.libraryInfo.exampleImages[device];
        for (NSNumber *identifier in deviceExamples) {
          [outStaticResources addObject:identifier];
        }
      }
    }

    // Remove any values which have a connection. Those are not static, so they aren't translated
    for (DEConnectionModel *connection in subpatch.patchGraph.connections) {
      outFilteredValues[connection.toPort] = nil;
      if (shouldCollectResources) {
        portsWithStaticResourceValues[connection.toPort] = nil;
      }
    }
  }

  for (DEConnectionModel *connection in mainComponent.patchGraph.connections) {
    outFilteredValues[connection.toPort] = nil;
    if (shouldCollectResources) {
      portsWithStaticResourceValues[connection.toPort] = nil;
    }
  }

  if (shouldCollectResources) {
    for (DEPortModel *input in mainComponent.inputs) {
      if (input.isAbleToReferenceResources) {
        [outStaticResources addObjectsFromArray:input.defaultValue.possibleResourceIDs.allObjects];
      }
    }

    for (NSString *device in mainComponent.editorData.libraryInfo.exampleImages) {
      NSArray<NSNumber *> *deviceExamples = mainComponent.editorData.libraryInfo.exampleImages[device];
      for (NSNumber *identifier in deviceExamples) {
        [outStaticResources addObject:identifier];
      }
    }

    [portsWithStaticResourceValues
      enumerateObjects:^(DEIdentifier identifier, NSSet<NSNumber *> *_Nonnull portResourceIDs, BOOL *_Nonnull stop) {
        [outStaticResources addObjectsFromArray:portResourceIDs.allObjects];
      }];

    if (outStaticPortsWithResources) {
      *outStaticPortsWithResources = [outStaticResources copy];
    }
  }

  return outFilteredValues.immutableCopy;
}

DIdentifierDictionary<DEValue *> *findAllStaticValues(DEComponent *mainComponent,
                                                      NSDictionary<NSNumber *, DEValue *> *changedPortValues,
                                                      NSSet<NSNumber *> *_Nullable portValuesToRemove,
                                                      DIdentifierDictionary<DEValue *> *basePortValuesBeforeChanges,
                                                      NSMutableSet<NSNumber *> *_Nullable outFilteredValuesToRemove,
                                                      NSSet<NSNumber *> **_Nullable outStaticPortsWithResources)
{
  DIdentifierMutableDictionary<DEValue *> *outFilteredValues = [DIdentifierMutableDictionary new];

  const BOOL shouldCollectResources = outStaticPortsWithResources != nil;
  DIdentifierMutableDictionary<NSSet<NSNumber *> *> *portsWithStaticResourceValues = [DIdentifierMutableDictionary new];
  NSMutableSet<NSNumber *> *outStaticResources = [NSMutableSet set];

  for (DEPatchModel *subpatch in mainComponent.recursivePatchEnumerator) {
    if (subpatch == mainComponent) {
      // We don't include the input ports of the main component itself, because these are the inputs of the
      // instance which can be independently changed. We only want the values in the input ports of the subpatches.
      continue;
    }
    for (DEPortModel *port in subpatch.inputs) {
      NSNumber *portID = @(port.identifier);
      if ([portValuesToRemove containsObject:portID]) {
        [outFilteredValuesToRemove addObject:portID];
        continue;
      }
      DEValue *value = changedPortValues[portID];
      value = value ?: [basePortValuesBeforeChanges objectForIdentifier:port.identifier];
      if (value) {
        outFilteredValues[port.identifier] = value;
        if (shouldCollectResources && port.isAbleToReferenceResources) {
          portsWithStaticResourceValues[port.identifier] = value.possibleResourceIDs;
        }
      } else {
        [outFilteredValuesToRemove addObject:portID];
      }
      if (shouldCollectResources && port.defaultValue.isAbleToReferenceResources) {
        [outStaticResources addObjectsFromArray:port.defaultValue.possibleResourceIDs.allObjects];
      }
    }

    if (shouldCollectResources) {
      for (NSString *device in subpatch.editorData.libraryInfo.exampleImages) {
        NSArray<NSNumber *> *deviceExamples = subpatch.editorData.libraryInfo.exampleImages[device];
        for (NSNumber *identifier in deviceExamples) {
          [outStaticResources addObject:identifier];
        }
      }
    }

    // Remove any values which have a connection. Those are not static, so they aren't translated
    for (DEConnectionModel *connection in subpatch.patchGraph.connections) {
      outFilteredValues[connection.toPort] = nil;
      if (shouldCollectResources) {
        portsWithStaticResourceValues[connection.toPort] = nil;
      }
    }
  }

  for (DEConnectionModel *connection in mainComponent.patchGraph.connections) {
    outFilteredValues[connection.toPort] = nil;
    if (shouldCollectResources) {
      portsWithStaticResourceValues[connection.toPort] = nil;
    }
  }

  if (shouldCollectResources) {
    for (DEPortModel *input in mainComponent.inputs) {
      if (input.isAbleToReferenceResources) {
        [outStaticResources addObjectsFromArray:input.defaultValue.possibleResourceIDs.allObjects];
      }
    }

    for (NSString *device in mainComponent.editorData.libraryInfo.exampleImages) {
      NSArray<NSNumber *> *deviceExamples = mainComponent.editorData.libraryInfo.exampleImages[device];
      for (NSNumber *identifier in deviceExamples) {
        [outStaticResources addObject:identifier];
      }
    }

    [portsWithStaticResourceValues
      enumerateObjects:^(DEIdentifier identifier, NSSet<NSNumber *> *_Nonnull portResourceIDs, BOOL *_Nonnull stop) {
        [outStaticResources addObjectsFromArray:portResourceIDs.allObjects];
      }];

    if (outStaticPortsWithResources) {
      *outStaticPortsWithResources = [outStaticResources copy];
    }
  }

  return outFilteredValues.immutableCopy;
}

NS_ASSUME_NONNULL_END
