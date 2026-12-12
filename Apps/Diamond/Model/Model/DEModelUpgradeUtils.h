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

#import <Model/DEIdentifierMap.h>
#import <Model/DIdentifierMutableDictionary.h>
#import <Utils/DDefines.h>

@class DEComponent;
@class DEPatchGraph;
@class DEPatchModel;
@class DEValue;

NS_ASSUME_NONNULL_BEGIN

/**
 Remaps the keys in a portValues map using the identifierMap. It also performs some validation:

 - If a DEValue references a layerID, we make sure to remap that layerID if it is in the patchGraph and remove it if it is not.

 @param portValues The values to be remapped.
 @param patchGraph The graph that would have the layers that could be referenced in values before the mapping.
 @param identifierMap This will be applied on all keys, and if applicable, on the DEValue as well.
 @param oldLayerIDToForceRemap An optional argument that will look for layer identifiers with this identifier and remap them manually to newLayerIDToForceRemap. This is used to fix instance identifiers to mains when migrating and to change main identifiers when unlinking.
 @param newLayerIDToForceRemap An optional argument used with oldLayerIDToForceRemap to manually map layer identifiers.
 @param remapLayersBySearchingRecursivelyMatches An optional argument that is set YES to default, whether we want to remap layers using a recursive function or not.
 @param otherPatchGraph An optional secondary patch graph that might have the layers that are not being remapped that could be referenced in values. Example use case is when the patch graph is what is being copy-pasted, but those patches might refer to non-copied layers in the container.
 */
D_EXTERN DIdentifierDictionary<DEValue *> *
remapPortValuesWithPreviousPatchGraph(DIdentifierDictionary<DEValue *> *portValues,
                                      DEPatchGraph *patchGraph,
                                      DEIdentifierMap identifierMap,
                                      DEIdentifier oldLayerIDToForceRemap,
                                      DEIdentifier newLayerIDToForceRemap,
                                      BOOL remapLayersBySearchingRecursivelyMatches = YES,
                                      DEPatchGraph *otherPatchGraph = nil);

/**
 Validates the portValues using the DEPatchGraph.

 - If a DEValue references a layerID, we make sure to remove that layerID if it is not in the patchGraph.

 @param portValues The values to be validated.
 @param patchGraph The graph that would have the layers that could be referenced in values before the mapping.
 */
D_EXTERN DIdentifierDictionary<DEValue *> *validatePortValueWithPatchGraph(DIdentifierDictionary<DEValue *> *portValues,
                                                                           DEPatchGraph *patchGraph);

/**
 This collects all "static values" relevant to a component. A value is static if it is set on an input port which
 doesn't otherwise have a connection.

 For efficiency, this method allows you to pass in the changed values and then the base values as separate arguments.
 This allows you to pass in only what is changed, and then it looks up all other values in the unchanged base dictionary.
 Without this, you'd have to make a copy of all values and make changes which is quite expensive.

 @param mainComponent The component we will find all static values for. The static values are "inside" the component,
 not on the inputs of the component itself.
 @param changedPortValues The values which have been changed. This is read first before reading basePortValuesBeforeChanges.
 @param portValuesToRemove The port IDs of values which have been removed. Anything in this set will not end up in the
 filtered static values because they'll be considered removed.
 @param basePortValuesBeforeChanges This is the big set of all port values which haven't changed recently. This is often
 all values in PortValuesManager. Lowest priority.
 @param outFilteredValuesToRemove An optional set of which values from portValuesToRemove would have been considered
 static values.
 @param outStaticResourceIds Outputs a set of potential resource ids
 */
D_EXTERN DIdentifierDictionary<DEValue *> *
findAllStaticValues_DO_NOT_USE(DEPatchModel *mainComponent,
                               NSDictionary<NSNumber *, DEValue *> *changedPortValues,
                               NSSet<NSNumber *> *_Nullable portValuesToRemove,
                               DIdentifierDictionary<DEValue *> *basePortValuesBeforeChanges,
                               NSMutableSet<NSNumber *> *_Nullable outFilteredValuesToRemove,
                               NSSet<NSNumber *> **_Nullable outStaticPortsWithResources);

D_EXTERN DIdentifierDictionary<DEValue *> *
findAllStaticValues(DEComponent *mainComponent,
                    NSDictionary<NSNumber *, DEValue *> *changedPortValues,
                    NSSet<NSNumber *> *_Nullable portValuesToRemove,
                    DIdentifierDictionary<DEValue *> *basePortValuesBeforeChanges,
                    NSMutableSet<NSNumber *> *_Nullable outFilteredValuesToRemove,
                    NSSet<NSNumber *> **_Nullable outStaticPortsWithResources);

NS_ASSUME_NONNULL_END
