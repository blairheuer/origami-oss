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

#import "DEInsertionModel+LayoutMutations.h"

#import <DEReportObjC/DEReportObjC.h>
#import <EditorLib/DECanvasLayerModel.h>
#import <EditorLib/DECanvasProperty.h>
#import <EditorLib/DELayer+VisualLayout.h>
#import <EditorLib/DELayout.h>
#import <EditorLib/DESmartGroupingWithLayout.h>
#import <EditorLib/DEVisualLayoutValuesToEngine.h>
#import <Model/DELayer+Mutations.h>
#import <Model/DELayerHierarchy.h>
#import <Model/DEPatchModel+Mutations.h>
#import <Model/DEPortBindingModel.h>
#import <Model/DEPortBindingsState.h>
#import <Model/DEPortModel.h>
#import <Model/DEValue.h>
#import <Model/NSNumber+DEIdentifier.h>
#import <Renderer/DREditingLayerInfo.h>
#import <Utils/NSArray+DAdditions.h>
#import <Utils/NSDictionary+DAdditions.h>

@implementation DEInsertionModel (LayoutMutations)

static NSDictionary<NSNumber *, DEValue *> *
_convertLayoutGroupToPortValues(DEVisualLayoutContainer *const smartGroup,
                                DEPatchInstance *const patch,
                                id<DECanvasPropertyValuesInterface> propertyValuesInterface)
{
  DECanvasLayerModel *group = [propertyValuesInterface canvasLayerModelForIdentifier:patch.identifier];

  NSDictionary<NSNumber *, DEValue *> *defaultGroupLayerPortValues = @{
    @(group.sizeProperty.layerPort.identifier) :
      [DEValue valueWithDimensionVec2:diamond::layout::convertContainerSizeToDimensionVec2(smartGroup.size)],
    @(group.layoutEnabledProperty.layerPort.identifier) : [DEValue valueWithBool:smartGroup.hasLayoutEnabled],
    @(group.layoutPaddingProperty.layerPort.identifier) :
      [DEValue valueWithFloatVec4:diamond::layout::convertContainerPaddingsToVec4(smartGroup.paddings)],
    @(group.layoutSpacingProperty.layerPort.identifier) :
      [DEValue valueWithSpacingVec2:diamond::layout::convertContainerSpacingToSpacingVec2(smartGroup.horizontalSpacing,
                                                                                          smartGroup.verticalSpacing)],
    @(group.layoutDirectionProperty.layerPort.identifier) :
      [DEValue valueWithInteger:static_cast<DEInteger>(
                                  diamond::layout::convertContainerDirectionToFlexDirection(smartGroup.direction))],
    @(group.layoutAlignmentProperty.layerPort.identifier) :
      [DEValue valueWithFloatVec2:diamond::layout::convertContainerAlignmentToVec2(smartGroup.alignment)],
  };

  return defaultGroupLayerPortValues;
}

static DELayer *_reorderLayerHierarchyWithVisualContainer(DEVisualLayoutContainer *const smartGroup,
                                                          DELayer *const groupLayerHierarchy)
{
  if (groupLayerHierarchy.sublayers.count != smartGroup.children.count) {
    DECReportMustFixIfTrue(YES, @"Sublayers on both hierarchies should have the same elements");
    return groupLayerHierarchy;
  }

  NSArray<DELayer *> *sortedSublayers = [groupLayerHierarchy.sublayers sortedArrayUsingComparator:^NSComparisonResult(
                                                                         DELayer *_Nonnull obj1,
                                                                         DELayer *_Nonnull obj2) {
    NSUInteger index1 = [smartGroup.children
      indexOfObjectPassingTest:^BOOL(__kindof DEVisualLayoutLayer *_Nonnull obj, NSUInteger idx, BOOL *_Nonnull stop) {
        return obj.identifier == obj1.identifier;
      }];
    DECReportMustFixIfTrue(NSNotFound == index1, @"Sublayers on both hierarchies should have the same elements");

    NSUInteger index2 = [smartGroup.children
      indexOfObjectPassingTest:^BOOL(__kindof DEVisualLayoutLayer *_Nonnull obj, NSUInteger idx, BOOL *_Nonnull stop) {
        return obj.identifier == obj2.identifier;
      }];
    DECReportMustFixIfTrue(NSNotFound == index2, @"Sublayers on both hierarchies should have the same elements");

    return [@(index1) compare:@(index2)];
  }];

  return [groupLayerHierarchy modelWithSublayers:[[sortedSublayers reverseObjectEnumerator] allObjects]];
}

- (DEInsertionModel *)_enableSmartLayoutOnGroup:(DEPatchInstance *const)groupLayer
                        propertyValuesInterface:(id<DECanvasPropertyValuesInterface>)propertyValuesInterface
                                  bindingsState:(DEPortBindingsState *const)bindingsState
                               allowSizeUpdates:(BOOL)allowSizeUpdates
{
  DELayer *groupLayerHierarchy = [self.patch.layerHierarchy find:groupLayer.identifier];

  NSSet<NSNumber *> *childrenSetIdentifiers = [groupLayerHierarchy.sublayers mapToSet:^id(DELayer *lh) {
    return @(lh.identifier);
  }];

  DEVisualLayoutLayer __kindof *layoutLayer = [groupLayerHierarchy
    convertHierarchyToVisualLayout:propertyValuesInterface
                 interestingLayers:std::nullopt
             convertToAbsoluteSize:^BOOL(DESize size, __kindof DEVisualLayoutLayer *_Nonnull l) {
               return ((size.width.type == DESizeDimensionTypeAuto || size.width.type == DESizeDimensionTypeAuto) &&
                       [childrenSetIdentifiers containsObject:@(l.identifier)]);
             }];

  DEVisualLayoutContainer *container = [layoutLayer asContainer];

  if (!container) {
    // If the layer is not a real container (ex Sublayer container) then we bail immediately and return an Insertion model with just the layoutEnabled value.
    DECanvasLayerModel *sublayerContainer =
      [propertyValuesInterface canvasLayerModelForIdentifier:groupLayer.identifier];
    return [self insertionModelWithValues:[self.values dictionaryByAddingDictionary:@{
                   @(sublayerContainer.layoutEnabledProperty.layerPort.identifier) : [DEValue valueWithBool:YES]
                 }]];
  }

  DEVisualLayoutContainer *smartGroup;

  if (!allowSizeUpdates) {
    smartGroup = [DESmartGroupingWithLayout smartLayoutOnGroup:container];
  } else {
    DELayer *parentHierarchy = [self.patch.layerHierarchy findParentOfLayerWithIdentifier:groupLayer.identifier];
    CGSize parentSize = propertyValuesInterface.deviceScreenSize;
    DREditingLayerInfo *parentInfo =
      [propertyValuesInterface layerInfoForEditingForLayerPatch:parentHierarchy.identifier loopIndex:0];
    if (parentInfo) {
      parentSize = parentInfo.boundingRectInRoot.size;
    }
    smartGroup = [DESmartGroupingWithLayout smartLayoutGroupingLayers:container.children parentSize:parentSize];
  }

  auto newValues = _convertLayoutGroupToPortValues(smartGroup, groupLayer, propertyValuesInterface);
  if (!allowSizeUpdates) {
    // Filter out the values for ports that are bound.
    newValues = [newValues mapObjects:^DEValue *(NSNumber *portID, DEValue *value, __unused BOOL *stop) {
      DEPortBindingModel *binding = [bindingsState bindingForLayerPort:portID.deIdentifierValue
                                                               onPatch:groupLayer.identifier];
      return binding == nil ? value : nil;
    }];
  }
  auto newLayerHierarchy = _reorderLayerHierarchyWithVisualContainer(smartGroup, groupLayerHierarchy);

  auto updatedRootLayerHierarchy =
    [self.patch.layerHierarchy layerHierarchyByReplacingLayerWithId:groupLayerHierarchy.identifier
                                                          withLayer:newLayerHierarchy];
  auto newRoot = [self.patch modelByUpdatingLayerHierarchy:updatedRootLayerHierarchy];

  DEInsertionModel *insertionModel = [self insertionModelWithPatch:newRoot];
  insertionModel =
    [insertionModel insertionModelWithValues:[insertionModel.values dictionaryByAddingDictionary:newValues]];
  return insertionModel;
}

static DEValue *_absoluteSizeValue(DECanvasLayerModel *const layer,
                                   id<DECanvasPropertyValuesInterface> propertyValuesInterface)
{
  DREditingLayerInfo *layerRenderInfo = [propertyValuesInterface layerInfoForEditingForLayerPatch:layer.identifier
                                                                                        loopIndex:0];
  DEValue *currentSizeValue = [propertyValuesInterface valueFromProperty:layer.sizeProperty];

  diamond::engine::DimensionVec2 currentDimensions = currentSizeValue.dimensionVec2Value;
  diamond::engine::Dimension width = currentDimensions.x;
  diamond::engine::Dimension height = currentDimensions.y;

  // Only adjust width and height back to fixed numbers if our size is set to AUTO or GROW
  if (width.type == diamond::engine::DimensionType::AUTO || width.type == diamond::engine::DimensionType::GROW) {
    width = diamond::engine::DimensionMake(layerRenderInfo.boundingRectInRoot.size.width);
  }

  if (height.type == diamond::engine::DimensionType::AUTO || height.type == diamond::engine::DimensionType::GROW) {
    height = diamond::engine::DimensionMake(layerRenderInfo.boundingRectInRoot.size.height);
  }

  return [DEValue valueWithDimensionVec2:diamond::engine::DimensionVec2(width, height)];
}

static NSDictionary<NSNumber *, DEValue *> *
_newDictionaryValuesFromLayer(DECanvasLayerModel *const layer,
                              id<DECanvasPropertyValuesInterface> propertyValuesInterface)
{
  DREditingLayerInfo *layerRenderInfo = [propertyValuesInterface layerInfoForEditingForLayerPatch:layer.identifier
                                                                                        loopIndex:0];
  DEValue *positionValue =
    [DEValue valueWithFloatVec2:DEFloatVec2 {layerRenderInfo.position.x, layerRenderInfo.position.y}];

  return @{
    @(layer.positionProperty.layerPort.identifier) : positionValue,
    @(layer.sizeProperty.layerPort.identifier) : _absoluteSizeValue(layer, propertyValuesInterface),
  };
}

/*
 * To visually preserve the position of the children after the layout constraints are disabled
 * This method queries the absolute current renderer values and set it into the group.
 */
- (DEInsertionModel *)_disableSmartLayoutOnGroup:(DEPatchInstance *const)groupLayer
                         propertyValuesInterface:(id<DECanvasPropertyValuesInterface>)propertyValuesInterface
{
  DELayer *groupLayerHierarchy = [self.patch.layerHierarchy find:groupLayer.identifier];

  DECanvasLayerModel *groupLayerModel = [propertyValuesInterface canvasLayerModelForIdentifier:groupLayer.identifier];

  // Check if parent group has layout enabled
  DELayer *parentLayer = [self.patch.layerHierarchy findParentOfLayerWithIdentifier:groupLayer.identifier];
  BOOL parentHasLayoutEnabled = NO;
  if (parentLayer && !parentLayer.isTopLevelHierarchy) {
    DEPatchInstance *parentPatch = [self.patch.patchGraph findPatchWithIdentifier:parentLayer.identifier];
    if (parentPatch) {
      DECanvasLayerModel *parentModel = [propertyValuesInterface canvasLayerModelForIdentifier:parentPatch.identifier];
      if (parentModel && parentModel.layoutEnabledProperty) {
        DEValue *parentLayoutValue = [propertyValuesInterface valueFromProperty:parentModel.layoutEnabledProperty];
        parentHasLayoutEnabled = parentLayoutValue.boolValue;
      }
    }
  }

  // Only convert the group's own size if parent doesn't have layout enabled
  // If parent has layout enabled, we don't want to apply a fixed size.
  DEValue *groupSizeValue = parentHasLayoutEnabled
    ? [propertyValuesInterface valueFromProperty:groupLayerModel.sizeProperty]
    : _absoluteSizeValue(groupLayerModel, propertyValuesInterface);

  DEInsertionModel *insertionModel =
    [self insertionModelWithValues:[self.values dictionaryByAddingDictionary:@{
            @(groupLayerModel.layoutEnabledProperty.layerPort.identifier) : [DEValue valueWithBool:NO],
            @(groupLayerModel.sizeProperty.layerPort.identifier) : groupSizeValue,
          }]];

  for (DELayer *l in groupLayerHierarchy.allLayers) {
    DECanvasLayerModel *layer = [propertyValuesInterface canvasLayerModelForIdentifier:l.identifier];
    NSDictionary<NSNumber *, DEValue *> *newDic = _newDictionaryValuesFromLayer(layer, propertyValuesInterface);

    insertionModel =
      [insertionModel insertionModelWithValues:[insertionModel.values dictionaryByAddingDictionary:newDic]];
  }

  return insertionModel;
}

- (DEInsertionModel *)smartLayout:(BOOL)enable
                          onGroup:(DEPatchInstance *const)groupLayer
          propertyValuesInterface:(id<DECanvasPropertyValuesInterface>)propertyValuesInterface
                    bindingsState:(DEPortBindingsState *const)bindingsState
                 allowSizeUpdates:(BOOL)allowSizeUpdates
{
  if (enable) {
    return [self _enableSmartLayoutOnGroup:groupLayer
                   propertyValuesInterface:propertyValuesInterface
                             bindingsState:bindingsState
                          allowSizeUpdates:allowSizeUpdates];
  } else {
    return [self _disableSmartLayoutOnGroup:groupLayer propertyValuesInterface:propertyValuesInterface];
  }
}

@end
