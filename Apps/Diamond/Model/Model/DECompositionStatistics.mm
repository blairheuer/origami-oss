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

#import "DECompositionStatistics.h"

#import <Model/DECommonPorts.h>
#import <Model/DEComposition.h>
#import <Model/DECompositionCounter.h>
#import <Model/DECompositionCountingOperation.h>
#import <Model/DEExternalComponentClassificator.h>
#import <Model/DELayer.h>
#import <Model/DELayerHierarchy.h>
#import <Model/DELayerLayoutContextUtils.h>
#import <Model/DEPatchEditorData.h>
#import <Model/DEPatchModel+Classifications.h>
#import <Model/DEPatchModel+Search.h>
#import <Model/DEPatchModel+Utils.h>
#import <Model/DEPortModel.h>
#import <Model/DEPortValueReader.h>
#import <Model/DETraverseContainerOptions.h>
#import <Model/DEValue.h>
#import <Utils/DESafeAccess.h>
#import <Utils/NSArray+DAdditions.h>
#import <diamond/foundation/builtins_generated.h>

NS_ASSUME_NONNULL_BEGIN

@implementation DECompositionStatistics {
  DEComposition *_composition;
  DECompositionCountingOperation *_layerPatchesOp;
  DECompositionCountingOperation *_logicPatchesOp;
  DECompositionCountingOperation *_layerComponentInstanceOp;
  DECompositionCountingOperation *_localComponentInstanceOp;
  DECompositionCountingOperation *_deviceAPIOp;
  DECompositionCountingOperation *_layoutEnabledGroupsOp;
  DECompositionCountingOperation *_dataPatchOutputConnectionOp;
  DECompositionCountingOperation *_layerInfoOnLayoutOp;
  DECompositionCountingOperation *_thirdPartyComponentInstancesOp;
  DECompositionCountingOperation *_coreSystemComponentInstancesOp;

  NSNumber *_masks;
}

static DEPatchInstance *_Nullable _associatedLayerForLayerInfoPatch(DEBuiltinInstance *const layerInfo,
                                                                    DEPatchContainer *const container,
                                                                    id<DEPortValueReader> portValueReader)
{
  DEPortModel *const port = [layerInfo findInputPortWithTag:DELayerPortTag::LayerID];
  if (!port) {
    return nil;
  }

  DEValue *const layerIdentifier = [portValueReader readValueForPort:port ofPatch:layerInfo];

  // Note: layerInfo can be inside a component, and the layer then can be a layer outside of the boundaries of the current container.
  // Hower we're not taking that case into account, since for that to happen, the layerID port needs to be connected, which then needs dynamic values
  // and this method can only look on static values.
  return [container.patchGraph findPatchWithIdentifier:layerIdentifier.identifierLegacyValue];
}

static NSInteger _masksOnComposition(DEComposition *composition, const DETraverseContainerOptions options)
{
  __block NSInteger masks = 0;

  void (^maskCount)(DELayer *_Nonnull, DELayer *_Nonnull, DELayer *_Nullable, NSUInteger, BOOL *_Nonnull) =
    ^void(DELayer *_Nonnull child,
          DELayer *_Nonnull parent,
          DELayer *_Nullable maskedBy,
          NSUInteger level,
          BOOL *_Nonnull stop) {
      masks += (maskedBy != nil) ? 1 : 0;
    };

  if (options & DETraverseContainerRoot) {
    [composition.root.layerHierarchy enumerateChildren:maskCount];
  }

  if (options & DETraverseContainerDocumentComponents) {
    for (DEPatchContainer *container in composition.documentComponents) {
      [container.layerHierarchy enumerateChildren:maskCount];
    }
  }

  if (options & DETraverseContainerExternalComponents) {
    for (DEExternalComponent *const externalComponentMain in composition.externalComponents) {
      [externalComponentMain.component.layerHierarchy enumerateChildren:maskCount];
    }
  }

  return masks;
}

- (instancetype)initWithComposition:(DEComposition *)composition
                    portValueReader:(id<DEPortValueReader>)portValueReader
     externalComponentClassificator:(nullable id<DEExternalComponentClassificator>)externalComponentClassificator
                         mainLookup:(nullable id<DEMainLookup>)mainLookup
{
  self = [super init];
  if (self) {
    _composition = [composition copy];

    DECompositionCounter *compCounter = [DECompositionCounter counterForComposition:_composition
                                                                     withPortValues:portValueReader];

    _layerPatchesOp = [DECompositionCountingOperation
      operationWithTraverseOptions:DETraverseContainerRoot | DETraverseContainerDocumentComponents
                     countingBlock:^NSUInteger(
                       DEPatchContainer *container, DEPatchInstance *instance, id<DEPortValueReader> reader) {
                       return !instance.isHidden && instance.isLayer;
                     }];
    [compCounter addOperation:_layerPatchesOp];

    _logicPatchesOp = [DECompositionCountingOperation
      operationWithTraverseOptions:DETraverseContainerRoot | DETraverseContainerDocumentComponents
                     countingBlock:^NSUInteger(
                       DEPatchContainer *container, DEPatchInstance *instance, id<DEPortValueReader> reader) {
                       return !instance.isHidden && !instance.isLayer && !instance.isBoringBuiltin;
                     }];
    [compCounter addOperation:_logicPatchesOp];

    _layerComponentInstanceOp = [DECompositionCountingOperation
      operationWithTraverseOptions:DETraverseContainerRoot | DETraverseContainerDocumentComponents
                     countingBlock:^NSUInteger(
                       DEPatchContainer *container, DEPatchInstance *instance, id<DEPortValueReader> reader) {
                       return instance.isLocalComponent && instance.isLayer;
                     }];
    [compCounter addOperation:_layerComponentInstanceOp];

    _localComponentInstanceOp = [DECompositionCountingOperation
      operationWithTraverseOptions:DETraverseContainerRoot | DETraverseContainerDocumentComponents
                     countingBlock:^NSUInteger(
                       DEPatchContainer *container, DEPatchInstance *instance, id<DEPortValueReader> reader) {
                       return instance.isLocalComponent && !instance.isLayer;
                     }];
    [compCounter addOperation:_localComponentInstanceOp];

    NSMutableSet<NSString *> *externalComponentsWithDeviceAPI = [NSMutableSet set];
    [_composition
      traverseAllInstances:DETraverseContainerExternalComponents
             traverseBlock:^(DEPatchContainer *container, DEPatchInstance *instance, DEContainerType containerType) {
               if (instance.isDeviceAPIBuiltin) {
                 [externalComponentsWithDeviceAPI addObject:container.prototype];
               }
             }];

    _deviceAPIOp = [DECompositionCountingOperation
      operationWithTraverseOptions:DETraverseContainerRoot | DETraverseContainerDocumentComponents
                     countingBlock:^NSUInteger(
                       DEPatchContainer *container, DEPatchInstance *instance, id<DEPortValueReader> reader) {
                       return instance.isDeviceAPIBuiltin ||
                         [externalComponentsWithDeviceAPI containsObject:instance.prototype];
                     }];
    [compCounter addOperation:_deviceAPIOp];

    if (mainLookup) {
      _layoutEnabledGroupsOp = [DECompositionCountingOperation
        operationWithTraverseOptions:DETraverseContainerRoot | DETraverseContainerDocumentComponents
                       countingBlock:^NSUInteger(
                         DEPatchContainer *container, DEPatchInstance *instance, id<DEPortValueReader> reader) {
                         if ((instance.isReusableComponentContainer || instance.isArtboard ||
                              (instance.isComponent && instance.isLayer)) &&
                             [instance layoutIsEnabledForContainerWithPortReader:reader mainLookup:mainLookup]) {
                           const auto groupLayer = [container.layerHierarchy find:instance.identifier];
                           return groupLayer.sublayers.count >= 1;
                         }
                         return 0;
                       }];
      [compCounter addOperation:_layoutEnabledGroupsOp];
    }

    _dataPatchOutputConnectionOp = [DECompositionCountingOperation
      operationWithTraverseOptions:DETraverseContainerRoot | DETraverseContainerDocumentComponents
                     countingBlock:^NSUInteger(
                       DEPatchContainer *container, DEPatchInstance *instance, id<DEPortValueReader> reader) {
                       // For all Data patches
                       if (instance.isDataKitOrGraphQL) {
                         return
                           [[instance.outputs reduce:^NSNumber *(NSNumber *count, DEPortModel *port, NSUInteger idx) {
                             // add the total number of outgoing connections
                             return @(count.unsignedIntegerValue +
                                      [container.patchGraph countConnectionsFromOutputPort:port.identifier]);
                           }] unsignedIntegerValue];
                       }
                       return 0;
                     }];
    [compCounter addOperation:_dataPatchOutputConnectionOp];

    // 1. Find all layerInfo patches.
    // 2. Get the associated layer from its layer port.
    // 3. Check if the layer is inside a layout system.
    // 4. Check if there's an output connection to position port.
    if (mainLookup) {
      _layerInfoOnLayoutOp = [DECompositionCountingOperation
        operationWithTraverseOptions:DETraverseContainerRoot | DETraverseContainerDocumentComponents
                       countingBlock:^NSUInteger(
                         DEPatchContainer *container, DEPatchInstance *instance, id<DEPortValueReader> reader) {
                         if (instance.isLayerInfo) {
                           DEPatchInstance *layer = _associatedLayerForLayerInfoPatch(
                             static_cast<DEBuiltinInstance *>(instance), container, reader);
                           if (layer) {
                             const auto layoutCtx = layoutInfoForLayer(layer, container, portValueReader, mainLookup);
                             // If layer is in a layout system
                             if (layoutCtx.layoutEnabledOnParent && !layoutCtx.isAbsolutelyPositionedInLayoutSystem) {
                               return [container.patchGraph
                                 hasConnectionFromOutputPort:
                                   [instance findOutputPortWithTag:diamond::engine::LayerPorts::
                                                                     LayerInfoOutputPortTags::LayerPosition]
                                     .identifier];
                             }
                           }
                         }
                         return NO;
                       }];
      [compCounter addOperation:_layerInfoOnLayoutOp];
    }

    _thirdPartyComponentInstancesOp = [DECompositionCountingOperation
      operationWithTraverseOptions:DETraverseContainerRoot | DETraverseContainerDocumentComponents
                     countingBlock:^NSUInteger(
                       DEPatchContainer *container, DEPatchInstance *instance, id<DEPortValueReader> reader) {
                       auto componentInstance = DESafeCastToClass(instance, DEComponentInstance);
                       return componentInstance && !componentInstance.isLocalComponent &&
                         !componentInstance.isVirtualLayer &&
                         ![externalComponentClassificator instanceIsFromCoreLibrary:componentInstance];
                     }];
    [compCounter addOperation:_thirdPartyComponentInstancesOp];

    _coreSystemComponentInstancesOp = [DECompositionCountingOperation
      operationWithTraverseOptions:DETraverseContainerRoot | DETraverseContainerDocumentComponents
                     countingBlock:^NSUInteger(
                       DEPatchContainer *container, DEPatchInstance *instance, id<DEPortValueReader> reader) {
                       auto componentInstance = DESafeCastToClass(instance, DEComponentInstance);
                       return componentInstance && !componentInstance.isLocalComponent &&
                         !componentInstance.isVirtualLayer &&
                         [externalComponentClassificator instanceIsFromCoreLibrary:componentInstance];
                     }];
    [compCounter addOperation:_coreSystemComponentInstancesOp];

    [compCounter collectResults];
  }
  return self;
}

+ (instancetype)statisticsForComposition:(DEComposition *)composition
                         withValueReader:(id<DEPortValueReader>)portValueReader
          externalComponentClassificator:(nullable id<DEExternalComponentClassificator>)externalComponentClassificator
                              mainLookup:(nullable id<DEMainLookup>)mainLookup
{
  return [[self alloc] initWithComposition:composition
                           portValueReader:portValueReader
            externalComponentClassificator:externalComponentClassificator
                                mainLookup:mainLookup];
}

#pragma mark - Getters

- (NSInteger)layerPatchesCount
{
  return _layerPatchesOp.result;
}

- (NSInteger)maskedLayersCount
{
  if (nil == _masks) {
    _masks = @(_masksOnComposition(_composition, DETraverseContainerRoot | DETraverseContainerDocumentComponents));
  }
  return _masks.integerValue;
}

- (NSInteger)logicPatchesCount
{
  return _logicPatchesOp.result;
}

- (NSInteger)localLayerComponentInstances
{
  return _layerComponentInstanceOp.result;
}

- (NSInteger)localPatchComponentInstances
{
  return _localComponentInstanceOp.result;
}

- (NSInteger)deviceAPIPatchesCount
{
  return _deviceAPIOp.result;
}

- (NSInteger)localMainLayerComponents
{
  NSInteger count = 0;
  for (DEComponent *component in _composition.documentComponents) {
    if (!component.isVirtualLayer && component.isLayer) {
      count += 1;
    }
  }
  return count;
}

- (NSInteger)localMainPatchComponents
{
  NSInteger count = 0;
  for (DEComponent *component in _composition.documentComponents) {
    if (!component.isVirtualLayer && !component.isLayer) {
      count += 1;
    }
  }
  return count;
}

- (NSInteger)layoutEnabledGroups
{
  return _layoutEnabledGroupsOp.result;
}

- (NSInteger)dataPatchOutputConnections
{
  return _dataPatchOutputConnectionOp.result;
}

- (NSInteger)layerInfoOnLayoutCount
{
  return _layerInfoOnLayoutOp.result;
}

- (NSInteger)externalComponentCount
{
  return _composition.externalComponents.count;
}

- (NSInteger)thirdPartyComponentInstances
{
  return _thirdPartyComponentInstancesOp.result;
}

- (NSInteger)coreSystemComponentInstances
{
  return _coreSystemComponentInstancesOp.result;
}

- (NSDictionary<NSString *, id> *)legacyAnalyticsDictionary
{
  NSDictionary<NSString *, id> *analyticsInfo = @{
    @"data_patch_output_connections_count" : @(self.dataPatchOutputConnections),
    @"system_components_instances" : @(self.thirdPartyComponentInstances),
    @"other_components_instances" : @(self.coreSystemComponentInstances),
    @"local_layer_component_instances" : @(self.localLayerComponentInstances),
    @"local_patch_component_instances" : @(self.localPatchComponentInstances),
    @"local_master_layer_components" : @(self.localMainLayerComponents),
    @"local_master_patch_components" : @(self.localMainPatchComponents),
    @"number_of_layers" : @(self.layerPatchesCount),
    @"number_of_logic_patches" : @(self.logicPatchesCount),
    @"number_of_device_api_patches" : @(self.deviceAPIPatchesCount)
  };
  return analyticsInfo;
}

@end

NS_ASSUME_NONNULL_END
