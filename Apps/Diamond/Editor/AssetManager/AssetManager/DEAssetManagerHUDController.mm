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

#import "DEAssetManagerHUDController.h"

#import <DEReportObjC/DEReportObjC.h>
#import <DEView/DEView.h>
#import <EditorAnalytics/DEAnalytics.h>
#import <EditorAnalytics/DEFalcoAnalytics.h>
#import <EditorLib/DEDocument.h>
#import <EditorLib/DEModelController.h>
#import <EditorLib/DEResourceManager.h>
#import <EditorUtils/DEEditorDefines.h>
#import <EditorUtils/DEUndoManager.h>
#import <Model/DEComposition.h>
#import <Model/DEPatchEditorData.h>
#import <Model/DEPatchEditorDataLibraryInfo.h>
#import <Model/DEPatchModel+Classifications.h>
#import <Model/DEPatchModel+Mutations.h>
#import <Model/DEPortModel.h>
#import <Model/DEResourceInfo.h>
#import <Model/DEValue+ResourceUtils.h>
#import <Model/NSNumber+DEIdentifier.h>
#import <OrigamiStyles/NSColor+DEColors.h>
#import <Utils/DRunLoopObserver.h>
#import <Utils/NSArray+DAdditions.h>

#import "DEAssetManagerConstants.h"
#import "DEAssetManagerViewController.h"
#import "DEResourceUsage+Mutations.h"

@interface DEAssetManagerHUDController () <DEModelObserver, DEUndoManagerObserver, DEAssetManagerViewControllerDelegate>
@end

@implementation DEAssetManagerHUDController {
  __weak id<DEAssetManagerControllerDelegate> _delegate;
  __weak DEModelController *_modelController;
  __weak DEUndoManager *_undoManager;

  DEAssetManagerViewController *_assetManagerViewController;
  DIdentifierMutableDictionary<DEResourceUsage *> *_resourceUsageMap;
  BOOL _scheduledAssetUpdate;
}

@synthesize assetsTotalSize = _assetsTotalSize;

- (instancetype)initWithModelController:(DEModelController *)modelController
                               document:(DEDocument *)document
                            andDelegate:(id<DEAssetManagerControllerDelegate>)delegate
{
  self = [super initWithNibName:nil bundle:nil];
  if (!self) {
    return nil;
  }

  _modelController = modelController;
  _undoManager = modelController.undoManager;
  _delegate = delegate;
  _assetsTotalSize = kDEAssetsTotalSizeUnknown;
  _assetManagerViewController = [[DEAssetManagerViewController alloc] initWithDelegate:self];

  [self updateDocumentInfo:document];
  [_modelController addModelObserver:self];
  [_undoManager addObserver:self];

  return self;
}

- (void)loadView
{
  self.view = _assetManagerViewController.view;
}

- (void)dealloc
{
  [_modelController removeModelObserver:self];
  [_undoManager removeObserver:self];
}

- (void)updateAssetsUsing:(DEResourceManager *)resourceManager
{
  NSArray<DEResourceInfo *> *assets = resourceManager.resourcesBySize;
  [self traverseCompositionToUpdateInfoWithAssets:assets];
  assets = [self filterAssetsToBePurged:assets];
  [self updateAssetsSize:assets];

  // The assets array contains all assets, both from root, local components and external components,
  // Now, we get the list of document components by looking at _placesUsedByAsset, if the asset has
  // no associated container, it means it belongs to a external component.
  NSMutableArray<DEResourceInfo *> *localAssets = [NSMutableArray array];
  NSMutableArray<DEResourceInfo *> *otherAssets = [NSMutableArray array];
  for (DEResourceInfo *asset in assets) {
    if ([_resourceUsageMap objectForIdentifier:asset.opaque].type == DEUsageTypeDocumentPortValue) {
      [localAssets addObject:asset];
    } else {
      [otherAssets addObject:asset];
    }
  }

  [_assetManagerViewController reloadDataWithLocalAssets:localAssets otherAssets:otherAssets];
  [_assetManagerViewController setTotalDocumentSize:self.assetsTotalSize];
  [_assetManagerViewController setTotalNumberOfAssets:assets.count];
}

- (void)traverseCompositionToUpdateInfoWithAssets:(NSArray<DEResourceInfo *> *)assets
{
  // Reset and build the _placesUsedByAsset and _portsByAsset maps with opaques as keys and empty arrays
  // and a set of images and videos values that will be use for comparison.

  // Build some helper structures.
  std::unordered_set<DEIdentifier> assetsIDs;
  for (const DEResourceInfo *asset in assets) {
    const DEIdentifier assetID = asset.opaque;
    assetsIDs.insert(assetID);
  }

  // Find all the ports that have the opaques as values.
  _resourceUsageMap = [DIdentifierMutableDictionary new];
  DIdentifierMutableDictionary<DEValue *> *portsAndValues = [DIdentifierMutableDictionary new];
  [_modelController.portValuesManager.staticPortValues
    enumerateObjects:^(DEIdentifier identifier, DEValue *_Nonnull portValue, BOOL *_Nonnull stop) {
      const auto resourceIDs = portValue.possibleResourceIDs;
      for (NSNumber *const resourceID in resourceIDs.allObjects) {
        const DEIdentifier opaque = resourceID.deIdentifierValue;
        if (assetsIDs.find(opaque) != assetsIDs.end()) {
          [portsAndValues setObject:portValue forIdentifier:identifier];
          DEResourceUsage *resourceUsage = [_resourceUsageMap objectForIdentifier:opaque];

          // Add port to ports usage.
          NSMutableArray *assetPorts;
          if (NSArray *existingPorts = resourceUsage.ports) {
            assetPorts = [NSMutableArray arrayWithArray:existingPorts];
            [assetPorts addObject:@(identifier)];
          } else {
            assetPorts = [NSMutableArray arrayWithObject:@(identifier)];
          }

          if (!resourceUsage) {
            resourceUsage = [[DEResourceUsage alloc] initWithOpaque:opaque
                                                               type:DEUsageTypeDocumentPortValue
                                                              ports:assetPorts
                                                         containers:@[]
                                                         components:@[]];
          } else {
            resourceUsage = [resourceUsage resourceUsageWithPorts:assetPorts];
          }
          [_resourceUsageMap setObject:resourceUsage forIdentifier:opaque];
        }
      }
    }];

  // Look for assets used in component mains.
  auto checkPortsForAssetDefaultValue = ^void(NSArray<DEPortModel *> *ports, DEComponent *_Nonnull component) {
    for (DEPortModel *port in ports) {
      const auto resourceIDs = port.defaultValue.possibleResourceIDs;
      for (NSNumber *const resourceID in resourceIDs.allObjects) {
        const DEIdentifier opaque = resourceID.deIdentifierValue;
        // Check if the port is a default value for a port container and save it.
        if (assetsIDs.find(opaque) != assetsIDs.end()) {
          [self _processResourceUsageforOpaque:opaque
                                     component:component
                             resourceUsageType:DEUsageTypePortDefaultValue
                                       portIds:@[ @(port.identifier) ]];
        }
      }
    }
  };
  for (DEComponent *const component in _modelController.composition.documentComponents) {
    // Look for assets used as default port values.
    checkPortsForAssetDefaultValue(component.inputs, component);
    checkPortsForAssetDefaultValue(component.outputs, component);

    // Look for assets used for component documentation.
    [component.editorData.libraryInfo.exampleImages
      enumerateKeysAndObjectsUsingBlock:^(
        NSString *_Nonnull key, NSArray<NSNumber *> *_Nonnull assetIds, BOOL *_Nonnull stop2) {
        for (NSNumber *assetId in assetIds) {
          if (assetsIDs.find(assetId.deIdentifierValue) != assetsIDs.end()) {
            [self _processResourceUsageforOpaque:assetId.deIdentifierValue
                                       component:component
                               resourceUsageType:DEUsageTypeComponentPreview
                                         portIds:@[]];
          }
        }
      }];
  }

  // Then, traverse the composition to look for port values.
  [_modelController.composition
    traverseAllInstances:DETraverseContainerAll
           traverseBlock:^(
             DEPatchContainer *_Nonnull container, DEPatchInstance *_Nonnull instance, DEContainerType containerType) {
             // Iterate thru the instance inputs.
             for (const DEPortModel *input in instance.inputs) {
               // Check if there's a known resource value on this port and process the instance.
               if (DEValue *const portValue = [portsAndValues objectForIdentifier:input.identifier]) {
                 const auto resourceIDs = portValue.possibleResourceIDs;
                 for (NSNumber *const resourceID in resourceIDs.allObjects) {
                   [self _processResourceUsageforOpaque:resourceID.deIdentifierValue
                                               instance:instance
                                              container:container
                                      resourceUsageType:[self _usageTypeFromContainerType:containerType]];
                 }
               }
             }
           }];
}

- (NSArray<DEResourceInfo *> *)filterAssetsToBePurged:(NSArray<DEResourceInfo *> *)assets
{
  // Go through the provided assets array and removed those not being used by any patch.
  // This can happen when an asset is removed or replaced but it has not being purged yet,
  // which usually happens on document save.
  NSMutableIndexSet *indexesToRemove = [NSMutableIndexSet new];
  for (NSUInteger index = 0; index < assets.count; index++) {
    DEIdentifier opaque = assets[index].opaque;
    DEResourceUsage *resourceUsage = [_resourceUsageMap objectForIdentifier:opaque];
    BOOL shouldRemove = NO;
    if (resourceUsage) {
      switch (resourceUsage.type) {
        case DEUsageTypeDocumentPortValue:
        case DEUsageTypeExternalPortValue:
          shouldRemove = resourceUsage.containers.count == 0;
          break;
        case DEUsageTypePortDefaultValue:
        case DEUsageTypeComponentPreview:
          shouldRemove = resourceUsage.components.count == 0;
          break;
        case DEUsageTypeRasterizedLayer:
        case DEUsageTypeUnknown:
        default:
          break;
      }
    } else {
      shouldRemove = YES;
    }
    if (shouldRemove) {
      [indexesToRemove addIndex:index];
    }
  }
  if (indexesToRemove.count > 0) {
    NSMutableArray *filteredAssets = [NSMutableArray arrayWithArray:assets];
    [filteredAssets removeObjectsAtIndexes:indexesToRemove];
    assets = filteredAssets.copy;
  }

  return assets.copy;
}

- (DEResourceUsageType)_usageTypeFromContainerType:(DEContainerType)containerType
{
  switch (containerType) {
    case DEContainerTypeExternalComponent:
      return DEUsageTypeExternalPortValue;
    case DEContainerTypeRoot:
    case DEContainerTypeDocumentComponent:
      return DEUsageTypeDocumentPortValue;
    default:
      return DEUsageTypeUnknown;
  }
}

- (void)updateAssetsSize:(NSArray<DEResourceInfo *> *)assets
{
  NSUInteger assetsTotalSize = 0;
  for (DEResourceInfo *const asset in assets) {
    assetsTotalSize += [asset.fileSize unsignedIntegerValue];
  }
  if (assetsTotalSize != _assetsTotalSize) {
    _assetsTotalSize = assetsTotalSize;

    // We post a notification because the toolbar needs to update when this changes and it
    // is really hard to funnel this information back to that in any cleaner way.
    [[NSNotificationCenter defaultCenter] postNotificationName:DEAssetManagerDocumentSizeChangedNotification
                                                        object:nil
                                                      userInfo:nil];
  }
}

- (void)updateDocumentInfo:(DEDocument *)document
{
  NSString *documentName = document.fileURL.lastPathComponent ?: @"Untitled";
  [_assetManagerViewController setDocumentName:documentName];
  [_assetManagerViewController setGraphFileSize:document.graphFileSize];
}

#pragma mark - Helper methods

- (void)_processResourceUsageforOpaque:(DEIdentifier)opaque
                              instance:(nonnull DEPatchInstance *)instance
                             container:(nonnull DEPatchContainer *)container
                     resourceUsageType:(DEResourceUsageType)usageType
{
  DEResourceUsage *resourceUsage = [_resourceUsageMap objectForIdentifier:opaque];
  if (!resourceUsage) {
    resourceUsage = [[DEResourceUsage alloc] initWithOpaque:opaque
                                                       type:usageType
                                                      ports:@[]
                                                 containers:@[]
                                                 components:@[]];
  } else {
    if (resourceUsage.type != usageType) {
      resourceUsage = [resourceUsage resourceUsageWithType:usageType];
    }
  }
  NSMutableArray<DEPatchContainer *> *containers = [NSMutableArray arrayWithArray:resourceUsage.containers];
  DEPatchContainer *c = nil;
  int foundIndex = -1;

  // Check if the container was already added to the resource usage array.
  for (int i = 0; i < containers.count; i++) {
    DEPatchContainer *const aContainer = containers[i];
    if (aContainer.identifier == container.identifier) {
      c = aContainer.copy;
      foundIndex = i;
      break;
    }
  }
  const BOOL createNewContainer = (c == nil);
  if (createNewContainer) {
    // If container has not being added yet, copy one but with empty subpatches.
    c = [container modelWithSubpatches:[NSArray new]];
  }
  // Add the instance to the container subpatches and update the map with this container.
  NSArray<DEPatchInstance *> *subpatches = [c.patchGraph.patches arrayByAddingObject:instance];
  c = [c modelWithSubpatches:subpatches];
  if (createNewContainer) {
    [containers addObject:c];
  } else {
    containers[foundIndex] = c;
  }

  [_resourceUsageMap setObject:[resourceUsage resourceUsageWithContainers:containers.copy] forIdentifier:opaque];
}

- (void)_processResourceUsageforOpaque:(DEIdentifier)opaque
                             component:(nonnull DEComponent *)component
                     resourceUsageType:(DEResourceUsageType)usageType
                               portIds:(nonnull NSArray<NSNumber *> *)portIds
{
  DEResourceUsage *resourceUsage = [_resourceUsageMap objectForIdentifier:opaque];
  if (!resourceUsage) {
    resourceUsage = [[DEResourceUsage alloc] initWithOpaque:opaque
                                                       type:usageType
                                                      ports:portIds
                                                 containers:@[]
                                                 components:@[]];
  } else {
    if (resourceUsage.type != usageType) {
      resourceUsage = [resourceUsage resourceUsageWithType:usageType];
    }
    resourceUsage = [resourceUsage resourceUsageWithPorts:portIds];
  }

  // Add the component to the list if needed for assets used in component mains.
  if (usageType == DEUsageTypePortDefaultValue || usageType == DEUsageTypeComponentPreview) {
    BOOL found = [resourceUsage.components any:^BOOL(DEComponent *aComponent) {
      return aComponent.identifier == component.identifier;
    }];
    if (!found) {
      NSArray<DEComponent *> *components =
        [[NSArray arrayWithArray:resourceUsage.components] arrayByAddingObject:component];
      resourceUsage = [resourceUsage resourceUsageWithComponents:components];
    }
  }

  [_resourceUsageMap setObject:resourceUsage forIdentifier:opaque];
}

- (std::unordered_set<DEIdentifier>)_patchesNeedingNameUpdateForOpaque:(DEIdentifier)opaque
{
  __block std::unordered_set<DEIdentifier> identifiers;
  [[_resourceUsageMap objectForIdentifier:opaque].containers
    enumerateObjectsUsingBlock:^(DEPatchContainer *_Nonnull container, NSUInteger idx, BOOL *_Nonnull stop) {
      for (DEPatchInstance *instance in container.patchGraph.patches) {
        if (instance.isMediaPatch) {
          identifiers.insert(instance.identifier);
        }
      }
    }];

  return identifiers;
}

#pragma mark - DEBottomHUDSurface

- (NSString *)title
{
  return @"Assets";
}

- (NSImage *)tabIcon
{
  return [NSImage imageWithSystemSymbolName:@"photo.on.rectangle"
                   accessibilityDescription:@"Tab icon of asset manager in Bottom HUD"]
    ?: [NSImage new];
}

- (NSUInteger)assetsTotalSize
{
  if (_assetsTotalSize == kDEAssetsTotalSizeUnknown) {
    [self updateAssetsUsing:_modelController.resourceManager];
  }
  return _assetsTotalSize;
}

- (void)setHUDAPI:(id<DEBottomHUDSurfaceAPI>)HUDAPI
{
}

#pragma mark - Updates

- (void)setNeedsAssetUpdate
{
  DEReportMustFixIfNotMainThread();

  // If already scheduled, then nothing to do.
  if (_scheduledAssetUpdate) {
    return;
  }

  // Schedule and note that we scheduled and schedule an update on next tick of run loop.
  _scheduledAssetUpdate = YES;
  auto __weak weakSelf = self;
  [DRunLoopObserver performOnNextRunloop:^{
    if (auto strongSelf = weakSelf) {
      strongSelf->_scheduledAssetUpdate = NO;
      [strongSelf updateAssetsUsing:strongSelf->_modelController.resourceManager];
    }
  }];
}

- (void)keyDown:(NSEvent *)event
{
  [_assetManagerViewController keyDown:event];
}

#pragma mark - DEModelObserver

- (void)modelController:(DEModelController *)modelController didUpdateResources:(DEResourceManager *)resourceManager
{
  [self setNeedsAssetUpdate];
}

- (void)modelController:(DEModelController *)modelController
   didUpdateComposition:(DEComposition *)updatedComposition
               withDiff:(DECompositionDiff *)diff
{
}

- (void)modelControllerDidUpdateExecutionContext:(DEModelController *)modelController
{
}

- (void)modelController:(DEModelController *)modelController
      didLoadSystemInfo:(DEComponentPublishingSystemInfoModel *)systemInfoModel
{
}

- (void)modelController:(DEModelController *)modelController
    didUpdateSystemInfo:(DEComponentPublishingSystemInfoModel *)systemInfoModel
{
}

- (void)modelController:(DEModelController *)modelController
  didUpdatePatchLoopCounts:(DIdentifierDictionary<NSNumber *> *)patchLoopCounts
{
}

- (void)modelController:(DEModelController *)modelController
  didUpdateLayerLoopCounts:(DIdentifierDictionary<NSNumber *> *)layerLoopCounts
{
}

- (void)modelController:(DEModelController *)modelController didUpdateLoopedPorts:(NSSet<NSNumber *> *)loopedPorts
{
}

- (void)modelController:(DEModelController *)modelController
  didUpdateBackwardsEdges:(NSArray<DEConnectionModel *> *)backwardsEdges
{
}

- (void)modelController:(DEModelController *)modelController didUpdateErrorPatches:(NSArray<NSNumber *> *)errorPatches
{
}

- (void)modelController:(DEModelController *)modelController
  didCommitValueForPortId:(DEIdentifier)portID
              commitValue:(nullable DEValue *)value
                 oldValue:(nullable DEValue *)oldValue
{
  const auto possibleResourceIDs = value.possibleResourceIDs;
  if ((oldValue == nil && possibleResourceIDs.count) ||
      (oldValue != nil && oldValue.possibleResourceIDs != nil &&
       ![possibleResourceIDs isEqualToSet:oldValue.possibleResourceIDs])) {
    [self setNeedsAssetUpdate];
  }
}

- (void)modelControllerDidAttemptToEditExternalComponent:(DEModelController *)modelController
{
}

- (void)modelController:(DEModelController *)modelController
      didAddConnections:(NSArray<DEConnectionModel *> *)connections
{
}

- (void)modelController:(DEModelController *)modelController
   didRemoveConnections:(NSArray<DEConnectionModel *> *)connections
{
}

#pragma mark - DEUndoManagerObserver

- (void)undoManagerDidUndo:(DEUndoManager *)undoManager
{
  [self setNeedsAssetUpdate];
}

- (void)undoManagerDidRedo:(DEUndoManager *)undoManager
{
  [self setNeedsAssetUpdate];
}

- (void)undoManagerWillUndo:(nonnull DEUndoManager *)undoManager
{
}

- (void)undoManagerWillRedo:(nonnull DEUndoManager *)undoManager
{
}

- (void)undoManager:(nonnull DEUndoManager *)undoManager
  didBeginCoalescingChanges:(nonnull DECoalescedUndoInfo *)undoInfo
{
}

- (void)undoManager:(nonnull DEUndoManager *)undoManager didBeginUndoGroupWithIdentifier:(nonnull NSString *)identifier
{
}

- (void)undoManager:(nonnull DEUndoManager *)undoManager didEndUndoGroupWithIdentifier:(nonnull NSString *)identifier
{
}

- (void)undoManager:(nonnull DEUndoManager *)undoManager
  willRegisterCoalescedChangesWhenSomethingNewChanges:(nonnull DECoalescedUndoInfo *)undoInfo
{
}

- (void)undoManagerWillRegisterUndo:(nonnull DEUndoManager *)undoManager
                    undoDescription:(nonnull NSString *)undoDescription
{
}

#pragma mark - DEAssetManagerViewControllerDelegate

- (void)replaceAsset:(DEResourceInfo *)resource
{
  auto __weak weakSelf = self;
  NSWindow *const window = self.view.window;
  if (!window) {
    DEReportMustFix(@"Window found as nil when replacing an asset");
    return;
  }
  [_delegate
    pickAssetOfType:resource.type
         fromWindow:window
         completion:^(NSURL *_Nullable pickedURL) {
           if (!pickedURL) {
             return; // User cancelled.
           }
           if (auto strongSelf = weakSelf) {
             const DEIdentifier opaque = resource.opaque;
             NSArray<NSNumber *> *ports = [strongSelf->_resourceUsageMap objectForIdentifier:opaque].ports;
             NSString *errorMessage = NSLocalizedString(@"There was an unexpected problem replacing this asset.",
                                                        @"Replace asset error message");
             if (!ports) {
               [strongSelf->_assetManagerViewController presentToastWithMessage:errorMessage
                                                                           type:DEAssetManagerToastTypeError];
               return;
             }
             [strongSelf->_modelController
               replaceResourceWithId:opaque
                 withResourceFromURL:pickedURL
                            forPorts:ports
                     patchesToRename:[strongSelf _patchesNeedingNameUpdateForOpaque:opaque]
                          completion:^(BOOL success, DEIdentifier updatedResourceId) {
                            if (auto strongSelf2 = weakSelf) {
                              if (success) {
                                [strongSelf2->_assetManagerViewController
                                  presentToastWithMessage:NSLocalizedString(
                                                            @"Assets and instances successfully replaced.",
                                                            @"Replace asset success message")
                                                     type:DEAssetManagerToastTypeSuccess];

                                DEResourceInfo *newResource = [strongSelf2->_modelController.resourceManager
                                  resourceInfoForOpaque:updatedResourceId];
                                NSNumber *replaceAssetType = [NSNumber numberWithInt:resource.type];
                                NSNumber *replaceAssetSizeDifference = [NSNumber
                                  numberWithInt:([resource.fileSize intValue] - [newResource.fileSize intValue])];
                                [[DEAnalytics sharedAnalytics]
                                  trackEventWithName:DEAnalyticsEvent.ReplaceAsset
                                            userInfo:@{
                                              @"extra_data_fields" : @ {
                                                @"replace_asset_type" : replaceAssetType,
                                                @"replace_asset_new_size" : newResource.fileSize,
                                                @"replaced_item" : @ {
                                                  @"replace_asset_size_difference" : replaceAssetSizeDifference,
                                                  @"replace_asset_initial_size" : resource.fileSize
                                                }
                                              }
                                            }];

                                [[DEFalcoAnalytics sharedAnalytics] logReplaceAsset:replaceAssetType
                                                                replaceAssetNewSize:newResource.fileSize
                                                         replaceAssetSizeDifference:replaceAssetSizeDifference
                                                            replaceAssetInitialSize:resource.fileSize];
                              } else {
                                [strongSelf2->_assetManagerViewController
                                  presentToastWithMessage:errorMessage
                                                     type:DEAssetManagerToastTypeError];
                              }
                            }
                          }];
           }
         }];
}

- (nullable DEResourceUsage *)resourceUsageForOpaque:(DEIdentifier)opaque
{
  return [_resourceUsageMap objectForIdentifier:opaque];
}

@end
