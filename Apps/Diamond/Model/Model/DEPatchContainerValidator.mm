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

#import "DEPatchContainerValidator.h"

#import <DEReportObjC/DEReportObjC.h>
#import <Model/DECommonPatches.h>
#import <Model/DEComponentUpgradeResult.h>
#import <Model/DEConnectionModel.h>
#import <Model/DELayer+Utils.h>
#import <Model/DELayerHierarchy.h>
#import <Model/DEPatchEditorData+Mutations.h>
#import <Model/DEPatchModel+Mutations.h>
#import <Model/DEPatchModel+Search.h>
#import <Model/DEPatchModel+Utils.h>
#import <Model/DEPortModel.h>
#import <Model/DEValue.h>
#import <Utils/NSArray+DAdditions.h>

NS_ASSUME_NONNULL_BEGIN

static NSString *const kDEValidatorErrorDomain = @"PatchValidationErrorDomain";

@implementation DEPatchContainerValidator {
  NSMutableSet<NSNumber *> *_identifiers;
}

+ (nullable DEComponentUpgradeResult *)validateContainer:(DEPatchContainer *)container
                                            staticValues:(DIdentifierDictionary<DEValue *> *)staticValues
                                               outErrors:(NSArray<NSError *> *_Nullable *_Nullable)outErrors
{
  NSMutableArray<NSError *> *validationErrors = [NSMutableArray array];
  DEPatchContainerValidator *validator = [DEPatchContainerValidator new];
  return [validator validateContainer:container staticValues:staticValues errors:validationErrors];
  if (outErrors) {
    *outErrors = [validationErrors copy];
  }
}

- (instancetype)init
{
  self = [super init];
  if (!self) {
    return nil;
  }

  _identifiers = [NSMutableSet new];

  return self;
}

- (nullable DEComponentUpgradeResult *)validateContainer:(DEPatchContainer *)container
                                            staticValues:(DIdentifierDictionary<DEValue *> *)staticValues
                                                  errors:(NSMutableArray<NSError *> *)errors
{
  {
    NSError *uniqueError = nil;
    BOOL identifierIsUnique = [self useIdentifier:container.identifier error:&uniqueError];
    if (!identifierIsUnique) {
      if (uniqueError) {
        [errors addObject:uniqueError];
      }
      return nil;
    }
  }

  BOOL patchChanged = NO;

  DIdentifierMutableDictionary<DEValue *> *newValues = [DIdentifierMutableDictionary new];

  NSArray<DEPortModel *> *validatedInputPorts = [self validatedPorts:container.inputs
                                                          patchGraph:nil
                                                             isInput:YES
                                                              errors:errors];

  if (validatedInputPorts == nil) {
    return nil;
  } else if (validatedInputPorts != container.inputs) {
    patchChanged = YES;
  }

  NSArray<DEPortModel *> *validatedOutputsPorts = [self validatedPorts:container.outputs
                                                            patchGraph:nil
                                                               isInput:NO
                                                                errors:errors];

  if (validatedOutputsPorts == nil) {
    return nil;
  } else if (validatedOutputsPorts != container.outputs) {
    patchChanged = YES;
  }

  NSArray<DEPatchInstance *> *validatedSubpatches = [self validatedSubpatchesInPatchContainer:container
                                                                             baseStaticValues:staticValues
                                                                               valuesToChange:newValues
                                                                                       errors:errors];

  if (validatedSubpatches == nil) {
    return nil;
  } else if (validatedSubpatches != container.patchGraph.patches) {
    patchChanged = YES;
  }

  // Validate the layer hierarchy.
  DELayerHierarchy *validatedLayerHierarchy = [self validatedLayerHierarchyInPatchContainer:container errors:errors];
  if (container.layerHierarchy && validatedLayerHierarchy == nil) {
    return nil;
  } else if (validatedLayerHierarchy != container.layerHierarchy) {
    patchChanged = YES;
  }

  // Validate connections
  NSArray<DEConnectionModel *> *validatedConnections = [self validatedConnectionsInPatchContainer:container
                                                                                       subpatches:validatedSubpatches
                                                                                           errors:errors];
  if (validatedConnections == nil) {
    return nil;
  } else if (validatedConnections != container.patchGraph.connections) {
    patchChanged = YES;
  }

  DEPatchContainer *validatedContainer = container;
  if (patchChanged) {
    validatedContainer = [[container.class alloc]
       initWithIdentifier:container.identifier
                  builtin:container.builtin
                prototype:container.prototype
       componentReference:container.componentReference
                     type:container.type
                     name:container.name
                   inputs:validatedInputPorts
                  outputs:validatedOutputsPorts
               patchGraph:[DEPatchGraph patchGraphWithPatches:validatedSubpatches connections:validatedConnections]
           layerHierarchy:validatedLayerHierarchy
               editorData:container.editorData
      replaceableBuiltins:container.replaceableBuiltins
         isPatchEphemeral:NO];
  }

  return [[DEComponentUpgradeResult alloc] initWithUpgradedRootPatch:validatedContainer
                                                     portValuesToAdd:newValues.immutableCopy
                                                  portValuesToRemove:[NSSet set]];
}

- (nullable DELayerHierarchy *)validatedLayerHierarchyInPatchContainer:(DEPatchContainer *)patchContainer
                                                                errors:(NSMutableArray<NSError *> *)errors
{
  NSMutableSet<NSNumber *> *visitedIdents = [NSMutableSet set];
  DELayerHierarchy *layerHierarchy = patchContainer.layerHierarchy;
  if (layerHierarchy == nil) {
    return nil;
  }
  return [layerHierarchy layerHierarchyByRemovingLayersPassingTest:^BOOL(DELayer *model) {
    BOOL isRoot = (model == layerHierarchy.root);
    BOOL foundInPatches = [self->_identifiers containsObject:@(model.identifier)];
    BOOL visited = [visitedIdents containsObject:@(model.identifier)];
    if (isRoot) {
      // Never prune root
      return false;
    } else if (visited || !foundInPatches) {
      // Prune anything where we didn't find a patch with that identifier or we already saw it
      return true;
    } else {
      [visitedIdents addObject:@(model.identifier)];
      return false;
    }
  }];
}

- (DEPatchInstance *)validatedPatch:(DEPatchInstance *)patch
                     patchContainer:(DEPatchContainer *)patchContainer
                   baseStaticValues:(DIdentifierDictionary<DEValue *> *)staticValues
                     valuesToChange:(DIdentifierMutableDictionary<DEValue *> *)valuesToChange
                             errors:(NSMutableArray<NSError *> *)errors
{
  NSError *uniqueError = nil;
  BOOL identifierIsUnique = [self useIdentifier:patch.identifier error:&uniqueError];
  if (!identifierIsUnique) {
    if (uniqueError) {
      [errors addObject:uniqueError];
    }
    return nil;
  }

  BOOL patchChanged = NO;

  // Validate inputs
  NSArray<DEPortModel *> *validatedInputs = [self validatedPorts:patch.inputs
                                                      patchGraph:patchContainer.patchGraph
                                                         isInput:YES
                                                          errors:errors];

  if (validatedInputs == nil) {
    return nil;
  } else if (validatedInputs != patch.inputs) {
    patchChanged = YES;
  }

  // Validate outputs
  NSArray<DEPortModel *> *validatedOutputs = [self validatedPorts:patch.outputs
                                                       patchGraph:patchContainer.patchGraph
                                                          isInput:NO
                                                           errors:errors];
  if (validatedOutputs == nil) {
    return nil;
  } else if (validatedOutputs != patch.outputs) {
    patchChanged = YES;
  }

  // These don't need to mark this patch as changed as we compare value changes at the root later on
  [self validatedValues:staticValues forPatch:patch valuesToChange:valuesToChange];

  if (patchChanged) {
    return [DEPatchInstance modelWithIdentifier:patch.identifier
                                        builtin:patch.builtin
                                      prototype:patch.prototype
                             componentReference:patch.componentReference
                                           type:patch.type
                                           name:patch.name
                                         inputs:validatedInputs
                                        outputs:validatedOutputs
                                     patchGraph:nil
                                 layerHierarchy:nil
                                     editorData:patch.editorData
                            replaceableBuiltins:nil
                               isPatchEphemeral:patch.isPatchEphemeral];
  }

  return patch;
}

- (nullable NSArray<DEPatchInstance *> *)
  validatedSubpatchesInPatchContainer:(DEPatchContainer *)patchContainer
                     baseStaticValues:(DIdentifierDictionary<DEValue *> *)staticValues
                       valuesToChange:(DIdentifierMutableDictionary<DEValue *> *)valuesToChange
                               errors:(NSMutableArray<NSError *> *)errors
{
  __block BOOL subpatchesValid = YES;
  __block BOOL subpatchesChanged = NO;

  auto removedSubpatchIDs = [NSMutableSet<NSNumber *> new];

  const auto layerIdentifierSet = patchContainer.layerHierarchy.identifierSet;

  NSArray<DEPatchInstance *> *validatedSubpatches =
    [patchContainer.patchGraph.patches mapObjects:^id(DEPatchInstance *subpatch, NSUInteger idx, BOOL *stop) {
      // First, check if this is a layer patch that does not exist in the parent's layer hierarchy.
      // If so, we will just remove the subpatch, but will consider this valid.
      if (subpatch.type == DEPatchTypeLayer && ![layerIdentifierSet containsObject:@(subpatch.identifier)]) {
        // TODO: A lot of library patches hit this assertion because of historically being
        // incorrect. Not turning on until we have had a chance to update enough that this doesn't
        // fire on startup all the time.
        // DECReportMustFix(@"Removing layer subpatch %llu because layer does not exist in layer hierarchy.",
        // subpatch.identifier);
        [removedSubpatchIDs addObject:@(subpatch.identifier)];
        subpatchesChanged = YES;
        return nil;
      }

      // Second, validate the subpatch itself.
      DEPatchInstance *validatedSubpatch = [self validatedPatch:subpatch
                                                 patchContainer:patchContainer
                                               baseStaticValues:staticValues
                                                 valuesToChange:valuesToChange
                                                         errors:errors];
      if (validatedSubpatch == nil) {
        subpatchesValid = NO;
        *stop = YES;
        return nil;
      } else if (validatedSubpatch != subpatch) {
        subpatchesChanged = YES;
        return validatedSubpatch;
      } else {
        return subpatch;
      }
    }];

  // Remove any subpatches that should be deleted as a result of deleted subpatches.
  if (removedSubpatchIDs != nil && removedSubpatchIDs.count) {
    // NOTE: subpatchesChanged will be YES here, so we do not need to worry about setting it again.

    // Flag that determines if we should check again based on removing another subpatch. Start as
    // YES, so that we will go through at least one initial time.
    __block BOOL hasRemovedAdditionalSubpatches = YES;
    while (hasRemovedAdditionalSubpatches) {
      // Reset flag, so that we will not repeat unless we remove another patch.
      hasRemovedAdditionalSubpatches = NO;

      validatedSubpatches = [validatedSubpatches mapObjects:^id(DEPatchInstance *subpatch, NSUInteger idx, BOOL *stop) {
        // If this patch should be deleted with any patch we removed, update or remove it.
        if ([subpatch.editorData.deleteWith intersectsSet:removedSubpatchIDs]) {
          // Figure out if there are other patches that are still keeping this alive.
          NSMutableSet<NSNumber *> *newDeleteWith = [subpatch.editorData.deleteWith mutableCopy];
          [newDeleteWith minusSet:removedSubpatchIDs];

          // Nothing else keeping alive, so remove.
          if (newDeleteWith.count == 0) {
            // Add to set of removed patches and set flag, so we will always try again, in case another
            // subpatch is only around because of this one.
            [removedSubpatchIDs addObject:@(subpatch.identifier)];
            hasRemovedAdditionalSubpatches = YES;
            return nil;
          }

          // Still one more more deleteWith patches exist, so update editor data and return.
          DEPatchEditorData *newEditorData = [subpatch.editorData withDeleteWith:[newDeleteWith copy]];
          subpatch = [subpatch modelByApplyingEditorData:newEditorData];
        }

        return subpatch;
      }];
    }
  }

  return subpatchesValid ? (subpatchesChanged ? validatedSubpatches : patchContainer.patchGraph.patches) : nil;
}

- (void)validatedValues:(DIdentifierDictionary<DEValue *> *)values
               forPatch:(DEPatchInstance *)patch
         valuesToChange:(DIdentifierMutableDictionary<DEValue *> *)valuesToChange
{
  if ([patch.prototype isEqualToString:DEPatchPrototypeDataFile]) {
    // Data file patches used to store their inputs as unstructured(identifier)
    // but this was causing a bug because we re-map these during insertion/copy paste.
    // We re-map because this is how ports that accept a layer input reference the layer.
    // To fix this we added a new Datafile type that can be used, but we need to upgrade/validate our old types

    DEValue *valueForInput = values[patch.firstInputPortID];
    if (valueForInput && valueForInput.type != DEValueType::DATAFILE) {
      // Convert our type to a data file reference
      valuesToChange[patch.firstInputPortID] = [DEValue valueWithDataFileForOpaque:valueForInput.identifierLegacyValue];
    }
  }
}

- (NSArray<DEPortModel *> *)validatedPorts:(NSArray<DEPortModel *> *)ports
                                patchGraph:(nullable DEPatchGraph *)patchGraph
                                   isInput:(BOOL)isInput
                                    errors:(NSMutableArray<NSError *> *)errors
{
  __block BOOL portsValid = YES;
  __block BOOL portsChanged = NO;

  NSArray<DEPortModel *> *validatedPorts = [ports mapObjects:^id(DEPortModel *port, NSUInteger idx, BOOL *stop) {
    DEPortModel *validatedPort = [self validatedPort:port patchGraph:patchGraph isInput:isInput errors:errors];
    if (validatedPort == nil) {
      portsValid = NO;
      *stop = YES;
      return nil;
    } else if (validatedPort != port) {
      portsChanged = YES;
      return validatedPort;
    } else {
      return port;
    }
  }];

  return portsValid ? (portsChanged ? validatedPorts : ports) : nil;
}

- (nullable DEPortModel *)validatedPortWithUniqueIdentifier:(DEPortModel *)port
                                        canChangeIdentifier:(BOOL)canChangeIdentifier
                                                     errors:(NSMutableArray<NSError *> *)errors
{
  NSError *uniqueError = nil;
  BOOL identifierIsUnique = [self useIdentifier:port.identifier error:&uniqueError];
  if (!identifierIsUnique) {
    if (uniqueError) {
      [errors addObject:uniqueError];
    }

    if (canChangeIdentifier) {
      return [[DEPortModel alloc] initWithName:port.name
                                    identifier:DEIdentifierCreate()
                                           tag:port.tag
                                      typeInfo:port.typeInfo
                                  defaultValue:port.defaultValue
                                    editorData:port.editorData
                                  loopBehavior:port.loopBehavior
                                 virtualPortID:DEIdentifierInvalid];
    } else {
      return nil;
    }
  }

  return port;
}

- (DEPortModel *)validatedPort:(DEPortModel *)port
                    patchGraph:(nullable DEPatchGraph *)patchGraph
                       isInput:(BOOL)isInput
                        errors:(NSMutableArray<NSError *> *)errors
{
  BOOL canChangeIdentifier = NO;

  if (patchGraph == nil) {
    canChangeIdentifier = YES;
  } else if (isInput) {
    DEConnectionModel *incomingConnection = [patchGraph findConnectionToInputPort:port.identifier];
    canChangeIdentifier = incomingConnection == nil;
  } else { // output
    canChangeIdentifier = ![patchGraph hasConnectionFromOutputPort:port.identifier];
  }

  return [self validatedPortWithUniqueIdentifier:port canChangeIdentifier:canChangeIdentifier errors:errors];
}

- (NSArray<DEConnectionModel *> *)validatedConnectionsInPatchContainer:(DEPatchContainer *)patchContainer
                                                            subpatches:(NSArray<DEPatchInstance *> *)subpatches
                                                                errors:(NSMutableArray<NSError *> *)errors
{
  // Build sets of valid from and to port identifiers.
  std::set<std::tuple<DEIdentifier, DEIdentifier>> validSources;
  std::set<std::tuple<DEIdentifier, DEIdentifier>> validDestinations;

  void (^addPatchPortsToSet)(
    DEIdentifier, NSArray<DEPortModel *> *, std::set<std::tuple<DEIdentifier, DEIdentifier>> &) =
    ^(DEIdentifier patchID, NSArray<DEPortModel *> *ports, std::set<std::tuple<DEIdentifier, DEIdentifier>> &set) {
      for (DEPortModel *port in ports) {
        set.insert(std::make_tuple(patchID, port.identifier));
      }
    };

  // On the patch itself, we can come from inputs and to outputs.
  addPatchPortsToSet(patchContainer.identifier, patchContainer.inputs, validSources);
  addPatchPortsToSet(patchContainer.identifier, patchContainer.outputs, validDestinations);

  // On the subpatches, we can come from outputs and to inputs.
  for (DEPatchInstance *subpatch in subpatches) {
    addPatchPortsToSet(subpatch.identifier, subpatch.inputs, validDestinations);
    addPatchPortsToSet(subpatch.identifier, subpatch.outputs, validSources);
  }

  // Confirm that all connections have valid source and destinations, remove if not the case.
  __block BOOL connectionsChanged = NO;

  NSArray<DEConnectionModel *> *validatedConnections =
    [patchContainer.patchGraph.connections mapObjects:^id(DEConnectionModel *connection, NSUInteger idx, BOOL *stop) {
      if (validSources.count(std::make_tuple(connection.fromPatch, connection.fromPort)) == 0) {
        DECReportMustFix(@"Connection comes from port %llu on patch %llu that does not exist, removing connection.",
                         connection.fromPort,
                         connection.fromPatch);
        connectionsChanged = YES;
        return nil;
      } else if (validDestinations.count(std::make_tuple(connection.toPatch, connection.toPort)) == 0) {
        DECReportMustFix(@"Connection goes to port %llu on patch %llu that does not exist, removing connection.",
                         connection.toPort,
                         connection.toPatch);
        connectionsChanged = YES;
        return nil;
      } else {
        return connection;
      }
    }];

  return connectionsChanged ? validatedConnections : patchContainer.patchGraph.connections;
}

- (BOOL)useIdentifier:(DEIdentifier)identifier error:(NSError **)outError
{
  NSNumber *key = @(identifier);
  BOOL available = ![_identifiers containsObject:key];
  if (available) {
    [_identifiers addObject:key];
  } else if (outError) {
    NSString *message =
      [NSString stringWithFormat:@"Validation Error: identifier %llu was used more than once.", identifier];
    *outError = [NSError errorWithDomain:kDEValidatorErrorDomain
                                    code:0
                                userInfo:@{NSLocalizedDescriptionKey : message}];
  }
  return available;
}

@end

NS_ASSUME_NONNULL_END
