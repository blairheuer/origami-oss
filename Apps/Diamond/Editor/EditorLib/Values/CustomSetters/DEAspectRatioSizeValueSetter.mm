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

#import "DEAspectRatioSizeValueSetter.h"

#import <EditorModel/DEInsertionModel.h>
#import <EditorRemodel/DEEditorFocus.h>
#import <Log/DLog.h>
#import <Model/DECommonPorts.h>
#import <Model/DEConnectionModel.h>
#import <Model/DEPatchModel+Classifications.h>
#import <Model/DEPatchModel+Mutations.h>
#import <Model/DEPatchModel+Search.h>
#import <Model/DEPortBindingModel.h>
#import <Model/DEPortBindingsState.h>
#import <Model/DEPortEditorData.h>
#import <Model/DEPortModel.h>
#import <Model/DEPortModel+Mutations.h>

#import "DELayerResizing.h"
#import "DEPortValuesManager.h"

@implementation DEAspectRatioSizeValueSetter

+ (instancetype)setterWithOldSize:(DEValue *)oldSize
                    sizeDimension:(DEValue *)sizeDimension
                portValuesManager:(DEPortValuesManager *)manager
                       layerModel:(DEPatchInstance *)layerModel
                         sizePort:(DEPortModel *)sizePort
   currentContainerInsertionModel:(DEInsertionModel *)currentContainerInsertionModel
                        component:(NSUInteger)component
{
  if (oldSize.type != DEValueType::DIMENSION_VEC2) {
    return nil;
  }

  DEAspectRatioSizeValueSetter *setter = [[self alloc] init];
  if (!setter) {
    return nil;
  }

  // Only use the aspect ratio logic if aspect ratio is enabled on the port and
  // the values are all fixed.
  diamond::engine::DimensionVec2 oldSizeVec2 = oldSize.dimensionVec2Value;
  diamond::engine::Dimension newSizeDimension = sizeDimension.dimensionValue;
  if (sizePort.editorData.isAspectRatioConstrained && oldSizeVec2.x.type == diamond::engine::DimensionType::FIXED &&
      oldSizeVec2.y.type == diamond::engine::DimensionType::FIXED &&
      newSizeDimension.type == diamond::engine::DimensionType::FIXED) {
    DEPortModel *positionPort = [layerModel findInputPortWithTag:DELayerPortTag::Position];
    DEValue *oldPosition = [manager readValueForPort:positionPort ofPatch:layerModel] ?: positionPort.defaultValue;
    DEPortModel *rotationPort = [layerModel findInputPortWithTag:DELayerPortTag::Rotation];
    DEValue *oldRotation = [manager readValueForPort:rotationPort ofPatch:layerModel] ?: rotationPort.defaultValue;
    DEPortModel *pivotPort = [layerModel findInputPortWithTag:DELayerPortTag::Pivot];
    DEValue *oldPivotPoint = [manager readValueForPort:pivotPort ofPatch:layerModel] ?: pivotPort.defaultValue;

    CGRect oldBoundingRect = {
      .origin = {.x = oldPosition.dimensionVec2Value.x.value, .y = oldPosition.dimensionVec2Value.y.value},
      .size = {.width = oldSize.dimensionVec2Value.x.value, .height = oldSize.dimensionVec2Value.y.value}};
    DEFloatVec3 rotation = oldRotation.floatVec3Value;
    CGFloat newSizeValue = newSizeDimension.value;
    DELayerHandle handle;
    CGPoint to = CGPointZero;
    if (component == 0) {
      to.x = newSizeValue - oldBoundingRect.size.width;
      handle = DELayerHandleMidRight;
    } else {
      to.y = oldBoundingRect.size.height - newSizeValue;
      handle = DELayerHandleBottomCenter;
    }

    CGPoint pivot = {oldPivotPoint.floatVec2Value.x, oldPivotPoint.floatVec2Value.y};
    CGVector scale = {1., 1.};

    CGRect finalRect;
    std::tie(finalRect, std::ignore) = [DELayerResizing rectForResizingBoundingRect:oldBoundingRect
                                                                     draggingHandle:handle
                                                                                 to:to
                                                                     maintainAspect:YES
                                                                       mirrorResize:NO
                                                                           rotation:rotation
                                                                              pivot:pivot
                                                                              scale:scale
                                                                          zoomScale:1.0];

    DEValue *finalValue = [DEValue valueWithDimensionVec2:diamond::engine::DimensionVec2Make(
                                                            {.x = finalRect.size.width, .y = finalRect.size.height})];
    setter->_sizeValue = finalValue;
    setter->_componentToSet = NSNotFound;
  } else {
    setter->_componentToSet = component;
    setter->_sizeValue = sizeDimension;

    if (newSizeDimension.type != diamond::engine::DimensionType::FIXED) {
      DEInsertionModel *insertion = currentContainerInsertionModel;
      DEPatchContainer *currentContainer = insertion.patch;
      sizePort = [sizePort modelByApplyingEditorData:[sizePort.editorData withAspectRatioConstrained:NO]];
      currentContainer = [currentContainer modelByReplacingPatch:layerModel
                                                       withPatch:[layerModel modelByUpdatingPort:sizePort]];
      setter->_mutateAspectRatioConstraintInsertionModel = [insertion insertionModelWithPatch:currentContainer];
    }
  }

  return setter;
}

@end
