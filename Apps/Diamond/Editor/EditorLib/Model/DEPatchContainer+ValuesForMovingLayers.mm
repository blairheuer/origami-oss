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

#import "DEPatchContainer+ValuesForMovingLayers.h"

#import <DEReportObjC/DEReportObjC.h>
#import <EditorLib/DECanvasLayerModel.h>
#import <EditorLib/DECanvasProperty.h>
#import <EditorLib/DEModelController.h>
#import <EditorLib/DERendererInspector+Utils.h>
#import <Log/DLog.h>
#import <Model/DECommonPatches.h>
#import <Model/DECommonPorts.h>
#import <Model/DEComponentUpgradeResult.h>
#import <Model/DEConnectionModel+Utils.h>
#import <Model/DELayer+Mutations.h>
#import <Model/DELayerHierarchy.h>
#import <Model/DEPatchAndValuesModel.h>
#import <Model/DEPatchEditorData.h>
#import <Model/DEPatchGraph.h>
#import <Model/DEPatchInstance+TypeVariance.h>
#import <Model/DEPatchModel+Classifications.h>
#import <Model/DEPatchModel+Search.h>
#import <Model/DEPatchModel+Utils.h>
#import <Model/DEPortBindingModel.h>
#import <Model/DEPortEditorData.h>
#import <Model/DEPortModel+Mutations.h>
#import <Model/DETypeInfo+Factories.h>
#import <Model/DEValue+DefaultValue.h>
#import <Model/DEValue+WireDefs.h>
#import <Model/NSNumber+DEIdentifier.h>
#import <Utils/DPair.h>
#import <Utils/NSArray+DAdditions.h>
#import <folly/MapUtil.h>
#import <folly/container/F14Map.h>

@implementation DEPatchContainer (ValuesForMovingLayers)

static DPair<DEValue *, DEPortModel *> *
_updatedPositionOnNewParentRect(DEPatchInstance *const patch,
                                const CGRect &proposedParentRect,
                                DERendererInspector *rendererInspector,
                                id<DEModelControllerBindingDataSource> const bindingDataSource)
{
  DECanvasLayerModel *layerModel = [DECanvasLayerModel modelWithLayerPatch:patch bindingsState:nil];
  // If the layer/component doesn't expose the position, don't attempt to update it.
  if (layerModel.positionProperty && rendererInspector) {
    DEFloatVec3 transformedPoint = diamond::engine::FloatVec3Zero;
    auto renderLayer = [rendererInspector findRenderLayerMustCheckIfValid:layerModel.identifier loopIndex:0];
    if (renderLayer.isValid()) {
      transformedPoint = [rendererInspector convertLayerPathPosition:renderLayer.layerPath
                                                      fromParentRect:proposedParentRect];
    }

    auto binding =
      [bindingDataSource portValuesManagerBindingModelForPort:layerModel.positionProperty.layerPort.identifier
                                                        patch:layerModel.identifier];
    // If there's a binding on x or y components of position, don't attempt to update it.
    if (!binding || (![binding componentBound:0] && ![binding componentBound:1])) {
      DEValue *positionValue = [DEValue valueWithFloatVec3:transformedPoint];
      positionValue = [layerModel.positionProperty convertValue:positionValue
                                                         toType:[DETypeInfo typeInfoWithType:positionValue.type]];
      return [DPair newWithFirst:positionValue second:layerModel.positionProperty.layerPort];
    }
  }
  return nil;
}
- (NSDictionary<NSNumber *, DEValue *> *)updatedValuesForMoving:(NSArray<NSNumber *> *const)layersToMove
                                                       toParent:(DEIdentifier)newParentId
                                              rendererInspector:(DERendererInspector *)rendererInspector
                                              bindingDataSource:
                                                (id<DEModelControllerBindingDataSource> const)bindingDataSource
                                              portValuesManager:(DEPortValuesManager *)portValuesManager
                                                     mainLookup:(id<DEMainLookup>)mainLookup
{
  NSMutableDictionary<NSNumber *, DEValue *> *updatedValues = [NSMutableDictionary dictionary];
  DELayerHierarchy *layerHierarchy = self.layerHierarchy;
  __block folly::F14FastMap<DEIdentifier, DEIdentifier> parentsById;
  [layerHierarchy enumerateChildren:^(DELayer *_Nonnull child,
                                      DELayer *_Nonnull parent,
                                      DELayer *_Nullable maskedBy,
                                      NSUInteger level,
                                      BOOL *_Nonnull stop) {
    parentsById[child.identifier] = parent.identifier;
  }];
  DEPatchInstance *newParentPatch = [self.patchGraph findPatchWithIdentifier:newParentId];
  BOOL newParentHasLayoutEnabled = newParentPatch &&
    [newParentPatch layoutIsEnabledForContainerWithPortReader:portValuesManager mainLookup:mainLookup];
  for (NSNumber *child in layersToMove) {
    DEIdentifier childId = child.deIdentifierValue;
    DEPatchInstance *childPatch = [self.patchGraph findPatchWithIdentifier:childId];
    if (!childPatch) {
      DEReportMustFix(@"Patch with id:%llu not found", childId);
      continue;
    }
    DEIdentifier oldParentId = folly::get_default(parentsById, childId);
    DEPatchInstance *oldParentPatch = [self.patchGraph findPatchWithIdentifier:oldParentId];
    BOOL oldParentHasLayoutEnabled = oldParentPatch &&
      [oldParentPatch layoutIsEnabledForContainerWithPortReader:portValuesManager mainLookup:mainLookup];
    BOOL shouldUpdateSize = oldParentHasLayoutEnabled && !newParentHasLayoutEnabled;
    BOOL shouldUpdateChild = !childPatch.isArtboard;
    if (shouldUpdateChild) {
      CGRect newParentRect = [rendererInspector boundingRectForLayerPatch:newParentId loopIndex:0];
      DPair<DEValue *, DEPortModel *> *positionValueAndPort =
        _updatedPositionOnNewParentRect(childPatch, newParentRect, rendererInspector, bindingDataSource);
      if (positionValueAndPort) {
        [updatedValues setObject:positionValueAndPort.first forKey:@(positionValueAndPort.second.identifier)];
      }
      if (shouldUpdateSize) {
        CGRect childRect = [rendererInspector boundingRectForLayerPatch:childId loopIndex:0];
        // Check the size port and ensure neither axis is set to grow. If the type is a single axis we default to the width, but this may be wrong
        DEPortModel *sizePort = [childPatch findInputPortWithTag:DELayerPortTag::Size];
        if (!sizePort) {
          continue;
        }
        // Read current value and continue if none has been set (default values are fine here)
        DEValue *sizeValue = [portValuesManager readValueForPort:sizePort ofPatch:childPatch];
        if (!sizeValue) {
          continue;
        }
        BOOL valueChanged = NO;
        // Wrap in a scope so we can just use the namespace inside for simplicity
        {
          using namespace diamond::engine;
          // Work out what to do based on the type
          if (sizePort.typeInfo.type == DEValueType::DIMENSION_VEC2) {
            // Expected type
            DimensionVec2 vec2 = sizeValue.dimensionVec2Value;
            if (vec2.x.type == DimensionType::GROW) {
              vec2.x = DimensionMake(childRect.size.width);
              valueChanged = YES;
            }
            if (vec2.y.type == DimensionType::GROW) {
              vec2.y = DimensionMake(childRect.size.height);
              valueChanged = YES;
            }
            // Update our value!
            if (valueChanged) {
              sizeValue = [DEValue valueWithDimensionVec2:vec2];
            }
          } else if (sizePort.typeInfo.type == DEValueType::DIMENSION) {
            // Single axis - we don't really know what to apply here so default to width
            Dimension dimension = sizeValue.dimensionValue;
            if (dimension.type == DimensionType::GROW) {
              valueChanged = YES;
              sizeValue = [DEValue valueWithDimension:DimensionMake(childRect.size.width)];
            }
          }
        }
        if (valueChanged) {
          updatedValues[@(sizePort.identifier)] = sizeValue;
        }
      }
    }
  }
  return updatedValues;
}

@end
