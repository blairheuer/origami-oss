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

#import "DECompositionDiff+Validation.h"

#import <DEReportObjC/DEReportObjC.h>
#import <EditorModel/DEInsertionModelChangeProcessor.h>
#import <EditorModel/DEInsertionModelChangeProcessors.h>
#import <Log/DLog.h>
#import <Model/DComponentReference+Utils.h>
#import <Model/DComponentReferenceMigrator.h>
#import <Model/DEComposition.h>
#import <Model/DEContainerDiff.h>
#import <Model/DELayer.h>
#import <Model/DELayerHierarchy.h>
#import <Model/DELayerHierarchyEdit.h>
#import <Model/DEPatchGraph.h>
#import <Model/DEPatchGraphDiff.h>
#import <Model/DEPatchModel.h>
#import <Model/DEPatchModel+Classifications.h>
#import <Model/DEPatchModel+Search.h>
#import <Model/NSNumber+DEIdentifier.h>
#import <DiamondPreferences/DEPreferences.h>
#import <Utils/DESafeAccess.h>
#import <Utils/NSArray+DAdditions.h>
#import <Utils/NSError+DEAdditions.h>
#import <Utils/NSSet+DAdditions.h>

NSString *const DECompositionValidationErrorDomain = @"DECompositionValidationErrorDomain";
static NSError *makeError(NSString *const localizedDescription)
{
  return [NSError errorWithDomain:DECompositionValidationErrorDomain code:0 description:localizedDescription];
}

/// Used to check if any instances of a component have sublayers so we can prevent
/// removing the virtual sublayer from a component that has sublayers somewhere.
static BOOL _anyInstancesOfComponentHasSublayers(NSString *const componentPrototype, DEComposition *const composition)
{
  BOOL (^_checkContainer)(DEPatchContainer *const) = ^(DEPatchContainer *const container) {
    for (DEPatchInstance *const patch in container.patchGraph.patches) {
      if ([patch.prototype isEqualToString:componentPrototype]) {
        DELayer *const layer = [container.layerHierarchy find:patch.identifier];
        if (layer.sublayers.count) {
          return YES;
        }
      }
    }
    return NO;
  };

  // Check root
  if (_checkContainer(composition.root)) {
    return YES;
  }

  // Check document components
  for (DEComponent *const component in composition.documentComponents) {
    if (_checkContainer(component)) {
      return YES;
    }
  }
  return NO;
}

/// Used to make sure the virtual sublayer is in a valid state.
static BOOL _validateVirtualSublayer(DEContainerDiff *const changedContainer,
                                     DECompositionDiff *const compositionDiff,
                                     NSError **error)
{
  DEPatchGraphDiff *diff = changedContainer.patchGraphDiff;

  if (diff.oldPatch.type != DEPatchTypeLayer && diff.updatedPatch.type != DEPatchTypeLayer &&
      diff.oldPatch.layerHierarchy == nil && diff.updatedPatch.layerHierarchy == nil) {
    // This is not a layer container, so there is nothing to check
    return YES;
  }

  DEPatchInstance *const oldSublayerContainer = [diff.oldPatch findSublayerContainer];
  DEPatchInstance *const sublayerContainer = [diff.updatedPatch findSublayerContainer];
  if (sublayerContainer == nil) {
    if (oldSublayerContainer) {
      // Sublayer container was removed, so we need to make sure that no instances
      // of this component have sublayers or else they would be orphaned.
      if (_anyInstancesOfComponentHasSublayers(diff.updatedPatch.prototype, compositionDiff.updatedComposition)) {
        return NO;
      }
    }
    // There's nothing else to check if this doesn't have a sublayer container.
    return YES;
  }

  if (auto sublayerContainerInstance = [diff.oldPatch findSublayerContainer]) {
    NSSet<DEPatchInstance *> *insertingMoreSublayerContainers =
      [diff.insertedPatchInstances objectsPassingTest:^BOOL(DEPatchInstance *_Nonnull object, BOOL *_Nonnull stop) {
        return (object.isSublayerContainer);
      }];
    if (insertingMoreSublayerContainers.count > 1) {
      if (error) {
        *error = makeError(NSLocalizedString(@"Unable to insert multiple Sublayer Containers in components.", nil));
      }
      return NO;
    } else if (insertingMoreSublayerContainers.count == 1) {
      if (![insertingMoreSublayerContainers.anyObject.prototype isEqualToString:sublayerContainerInstance.prototype]) {
        return NO;
      }
    }
  }

  const BOOL isVirtualSublayerDeleted = [diff.deletedPatchInstances any:^BOOL(DEPatchInstance *object) {
    return object.isVirtualLayer;
  }];

  if (isVirtualSublayerDeleted && ![diff.updatedPatch findVirtualSublayer]) {
    DCLogError(@"User Error: Sublayer container missing its virtual sublayer");
    return NO;
  }

  __block BOOL isValid = YES;
  for (DELayerHierarchyEdit *edit in changedContainer.layerHierarchyEditScript) {
    [edit
      matchInsert:^(DELayer *_Nonnull node, DEIdentifier intoParent, NSUInteger atIndex, BOOL intoMaskedLayers) {
        if (intoParent == sublayerContainer.identifier) {
          isValid = [diff.insertedPatchInstances any:^BOOL(DEPatchInstance *object) {
            return (object.isVirtualLayer && object.identifier == node.identifier);
          }];
          if (!isValid) {
            DCLogError(
              @"User Error: Attempted to insert a layer that is not a virtual sublayer inside a sublayer container. That is invalid");
          }
        }
      }
      update:^(DEIdentifier node, DEIdentifier inParent, NSUInteger atIndex, BOOL inMaskedLayers) {
      }
      delete:^(DEIdentifier node, DEIdentifier fromParent, NSUInteger fromIndex, BOOL fromMaskedLayers) {
        if (fromParent == sublayerContainer.identifier) {
          isValid = [diff.deletedPatchInstances any:^BOOL(DEPatchInstance *object) {
            return (!object.isVirtualLayer && object.identifier == node);
          }];
          if (!isValid) {
            DCLogError(
              @"User Error: Attempted to delete the virtual sublayer from a sublayer container. That is invalid");
          } else {
            DCLogWarn(
              @"Warning: The User removed a non virtual sublayer out of the sublayer container. We allow this operation, but this indicate a previous bad state to begin with.");
          }
        }
      }
      move:^(DEIdentifier node,
             DEIdentifier fromParent,
             NSUInteger fromIndex,
             BOOL fromMaskedLayers,
             DEIdentifier toParent,
             NSUInteger toIndex,
             BOOL toMaskedLayers) {
        if (fromParent == sublayerContainer.identifier) {
          isValid = [diff.updatedPatch.patchGraph.patches any:^BOOL(DEPatchInstance *object) {
            return (!object.isVirtualLayer && object.identifier == node);
          }];
          if (!isValid) {
            DCLogError(
              @"User Error: Attempted to move the virtual sublayer out of its sublayer container. That is invalid");
          } else {
            DCLogWarn(
              @"Warning: The User moved a non virtual sublayer out of the sublayer container. We allow this operation, but this indicate a previous bad state to begin with.");
          }
        }

        if (toParent == sublayerContainer.identifier) {
          // This is invalid in all cases even when the layer is a virtual sublayer, because this means its not its original one.
          DCLogError(@"User Error: Attempted to move a layer inside a sublayer container. That is invalid");
        }
      }];

    if (!isValid) {
      return NO;
    }
  }

  return YES;
}

/*
 Returns nil if the diff isn't valid (such as a duplicate port being added). If the diff is valid
 this will return the port IDs which were removed (or an empty array, if there are none).
 */
static NSArray<NSNumber *> *_Nullable _validateAndReturnPorts(DEPatchGraphDiff *const diff,
                                                              DEInsertionModelChangeProcessors *const changeProcessors)
{
  // These should only be root or document components which are containers.
  DEPatchContainer *const updatedContainer = DESafeCastToClass(diff.updatedPatch, DEPatchContainer);
  if (!updatedContainer) {
    return nil;
  }

  DEInsertionModelChangeProcessor *const changeProcessor =
    [changeProcessors changeProcessorForPatchContainer:updatedContainer];
  if (![changeProcessor processNextRootPatch:updatedContainer diff:diff]) {
    // Patch is invalid, so we will return nil since we don't want any insertion model to be added.
    // NOTE: changeProcessor will have asserted/logged specific reasons for being invalid.
    return nil;
  }

  // NOTE: You must call -[changeProcessor processNextRootPatch:] with the updated patch model
  // before checking for removed port ids so that it will be updated to have the changes from this
  // insertion.
  return changeProcessor.removedPortIDs ?: @[];
}

@implementation DECompositionDiff (Validation)

- (BOOL)validateWithChangeProcessors:(DEInsertionModelChangeProcessors *)changeProcessors error:(NSError **)error
{
  for (NSNumber *const changedContainerID in self.changedContainers) {
    if (DEContainerDiff *const changedContainer = [self diffForChangedContainer:changedContainerID.deIdentifierValue]) {
      NSArray<NSNumber *> *const validatedPortsToRemove =
        _validateAndReturnPorts(changedContainer.patchGraphDiff, changeProcessors);
      if (validatedPortsToRemove == nil) {
        return NO;
      }

      if (!_validateVirtualSublayer(changedContainer, self, error)) {
        return NO;
      }
    }
  }
  return YES;
}

- (BOOL)validateComponentReferencesWithError:(NSError **)outError
{
  __block NSError *error = nil;

  // Use the validator to validate that the updated composition is all correct.
  if (![DComponentReferenceValidator validateComposition:self.updatedComposition withError:&error]) {
    DESetErrorPointer(outError, error);
    return NO;
  }

  // Double check that the updated composition still has a componentSourceUUID
  if (self.updatedComposition.componentSourceUUID.UUID.length == 0) {
    DESetErrorPointer(
      outError, makeError(@"Composition was updated and lost componentSourceUUID somehow. This needs to be fixed."));
    return NO;
  }

  // Double check that we have set a mainUUID and versionUUID in the ComponentReference of all inserted document components.
  [self.insertedComponents enumerateKeysAndObjectsUsingBlock:^(NSString *_Nonnull insertedComponentPrototype,
                                                               DEComponent *_Nonnull insertedComponent,
                                                               BOOL *_Nonnull stop) {
    auto *const componentReference = insertedComponent.componentReference;
    if ([componentReference.mainUUID isEqual:[DComponentReferenceMainUUID empty]]) {
      error = makeError(@"Component inserted, but no mainUUID generated. This needs to be fixed.");
      *stop = YES;
    } else if ([componentReference.versionUUID isEqual:[DComponentReferenceVersionUUID empty]]) {
      error = makeError(@"Component inserted, but no versionUUID generated. This needs to be fixed.");
      *stop = YES;
    }
  }];
  if (error) {
    DESetErrorPointer(outError, error);
    return NO;
  }

  // Double check that we have changed the versionUUID in the ComponentReference of all updated document components.
  [self.updatedComponents enumerateKeysAndObjectsUsingBlock:^(NSString *_Nonnull updatedComponentPrototype,
                                                              DEComponent *_Nonnull updatedComponent,
                                                              BOOL *_Nonnull stop) {
    if (auto *const componentDiff = [self diffForChangedContainer:updatedComponent.identifier]) {
      auto *const updatedVersionUUID = componentDiff.updatedContainer.componentReference.versionUUID;
      // Confirm that the versionUUID is updated if the component is updated.
      const BOOL versionUUIDChanged =
        ![componentDiff.oldContainer.componentReference.versionUUID isEqual:updatedVersionUUID];
      if (componentDiff.didAnythingChange && !versionUUIDChanged) {
        // If this fires, then figure out what is changing the component without ultimately changing the versionUUID.
        error = makeError(@"Component changed, but versionUUID did not change. This needs to be fixed.");
        *stop = YES;
      } else if (!componentDiff.didAnythingChange && versionUUIDChanged) {
        // If this fires, it is probably just some no-op happened, but take a look to make sure nothing obviously wrong.
        DECReportWarning(@"Component did not change, but versionUUID did change. May be okay do to no-op mutations.");
      } else if (![[self.updatedComposition documentComponentWithPrototype:updatedComponentPrototype]
                     .componentReference.versionUUID isEqualTo:updatedVersionUUID]) {
        // Confirm that the versionUUID in the component in the composition matches the one from the diff.
        error = makeError(
          @"Updated DEComponent in updated DEComposition does not have the same versionUUID as the updated DEComponent in DEComponentDiff.");
        *stop = YES;
      }
    } else {
      DECReportMustFix(@"Unable to find ComponentDiff for updated component: %@.", updatedComponentPrototype);
    }
  }];
  if (error) {
    DESetErrorPointer(outError, error);
    return NO;
  }

  // Check inserted external components
  [self.insertedExternalComponents enumerateKeysAndObjectsUsingBlock:^(NSString *_Nonnull key,
                                                                       DEExternalComponent *_Nonnull externalComponent,
                                                                       BOOL *_Nonnull stop) {
    if (!externalComponent.component.componentReference.isExternalComponent) {
      error = makeError(@"Inserted external component does not have a valid component reference.");
      *stop = YES;
    }
  }];
  if (error) {
    DESetErrorPointer(outError, error);
    return NO;
  }

  // Check updated external components
  [self.updatedExternalComponents enumerateKeysAndObjectsUsingBlock:^(NSString *_Nonnull key,
                                                                      DEExternalComponent *_Nonnull externalComponent,
                                                                      BOOL *_Nonnull stop) {
    if (!externalComponent.component.componentReference.isExternalComponent) {
      error = makeError(@"Updated external component does not have a valid component reference.");
      *stop = YES;
    }
  }];
  if (error) {
    DESetErrorPointer(outError, error);
    return NO;
  }

  // If we got here, then we are valid.
  return YES;
}

@end
