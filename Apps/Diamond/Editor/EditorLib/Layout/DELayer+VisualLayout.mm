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

#import "DELayer+VisualLayout.h"

#import <DEReportObjC/DEReportObjC.h>
#import <Model/DECommonPatches.h>
#import <Model/DECommonPorts.h>
#import <Model/DEPatchGraph.h>
#import <Model/DEPatchModel+Classifications.h>
#import <Model/DEPatchModel+Search.h>
#import <Model/DEPortModel.h>
#import <Model/DEValue.h>
#import <Renderer/DREditingLayerInfo.h>
#import <Utils/NSArray+DAdditions.h>
#import <diamond/foundation/render_layer.h>

#import "DECanvasLayerModel.h"
#import "DECanvasProperty.h"
#import "DEVisualLayout.h"

@implementation DELayer (VisualLayout)

static DESizeDimension _deSizeDimensionFromEngineDimension(diamond::engine::Dimension dimension)
{
  switch (dimension.type) {
    case diamond::engine::DimensionType::AUTO:
      return {.type = DESizeDimensionTypeAuto};
    case diamond::engine::DimensionType::GROW:
      return {.type = DESizeDimensionTypeGrow};
    case diamond::engine::DimensionType::FIXED:
      return {.type = DESizeDimensionTypeFixed, .value = dimension.value};
    case diamond::engine::DimensionType::PERCENTAGE:
      return {.type = DESizeDimensionTypePercentage, .value = dimension.value};
    default:
      DE_SWITCH_UNEXPECTED_VALUE_REPORT_AND_ABORT(diamond::engine::DimensionType, dimension.type);
  }
}

static DESpacing _deSpacingFromEngineSpacing(diamond::engine::Spacing spacing)
{
  switch (spacing.type) {
    case diamond::engine::SpacingType::FIXED:
      return DESpacingMake(spacing.value);
    case diamond::engine::SpacingType::AROUND:
      return DESpacingAround;
    case diamond::engine::SpacingType::BETWEEN:
      return DESpacingBetween;
    default:
      DE_SWITCH_UNEXPECTED_VALUE_REPORT_AND_ABORT(diamond::engine::SpacingType, spacing.type);
  }
}

- (nullable DEVisualLayoutLayer __kindof *)
  convertHierarchyToVisualLayout:(id<DECanvasPropertyValuesInterface>)layoutInterface
               interestingLayers:(const std::optional<std::unordered_set<DEIdentifier>> &)interestingLayers
           convertToAbsoluteSize:(BOOL (^_Nullable)(DESize, DEVisualLayoutLayer __kindof *))convertToAbsoluteSizeBlock
{
  BOOL (^shouldConvertToAbsoluteSizeBlock)(DESize, DEVisualLayoutLayer __kindof *) =
    (convertToAbsoluteSizeBlock) ? convertToAbsoluteSizeBlock : ^BOOL(DESize, DEVisualLayoutLayer __kindof *) {
      return NO;
    };

  DEVisualLayoutLayer __kindof *converted =
    [self _helperConvertHierarchyToVisualLayout:layoutInterface
                         parentHasLayoutEnabled:NO
           parentHasCapheightAndBaselineEnabled:NO
                              interestingLayers:interestingLayers
                          convertToAbsoluteSize:shouldConvertToAbsoluteSizeBlock];
  return converted;
}

- (nullable DEVisualLayoutLayer __kindof *)
  _helperConvertHierarchyToVisualLayout:(id<DECanvasPropertyValuesInterface>)layoutInterface
                 parentHasLayoutEnabled:(BOOL)parentHasLayoutEnabled
   parentHasCapheightAndBaselineEnabled:(BOOL)parentHasCapheightAndBaselineEnabled
                      interestingLayers:(const std::optional<std::unordered_set<DEIdentifier>> &)interestingLayers
                  convertToAbsoluteSize:
                    (BOOL (^_Nonnull)(DESize, DEVisualLayoutLayer __kindof *))convertToAbsoluteSizeBlock
{
  DEPatchContainer *currentContainer = layoutInterface.currentContainer;
  DEPatchInstance *patchInstance = [currentContainer.patchGraph findPatchWithIdentifier:self.identifier];
  if (!patchInstance) {
    DEReportMustFix(@"Patch with id:%llu not found", self.identifier);
    return nil;
  }
  DECanvasLayerModel *layerModel = [layoutInterface canvasLayerModelForIdentifier:self.identifier];

  DEPosition origin = DEPositionRelative;
  if (layerModel.positionProperty) { // Components may not expose position, we assume relative :(
    DEValue *originValue = [layoutInterface valueFromProperty:layerModel.positionProperty];
    DEValue *positionType = [layoutInterface valueFromProperty:layerModel.positionTypeProperty];
    if (!parentHasLayoutEnabled ||
        static_cast<diamond::engine::PositionType>(positionType.integerValue) ==
          diamond::engine::PositionType::ABSOLUTE) {
      origin = DEPositionMake(originValue.floatVec2Value.x, originValue.floatVec2Value.y);
    }
  }

  CGPoint anchor = CGPointZero; // Assume Top Left by default
  if (layerModel.anchorProperty) {
    DEValue *anchorValue = [layoutInterface valueFromProperty:layerModel.anchorProperty];
    anchor = {anchorValue.floatVec2Value.x, anchorValue.floatVec2Value.y};
  }

  __block DREditingLayerInfo *_lazyRenderInfo = nil; // This is expensive to get, so we compute it lazily
  const auto getLazyRenderInfo = ^DREditingLayerInfo *() {
    if (_lazyRenderInfo) {
      return _lazyRenderInfo;
    } else {
      _lazyRenderInfo = [layoutInterface layerInfoForEditingForLayerPatch:patchInstance.identifier loopIndex:0];
    }
    return _lazyRenderInfo;
  };

  DEValue *sizeValue;
  if (layerModel.sizeProperty) { // Components may not expose their size :(
    sizeValue = [layoutInterface valueFromProperty:layerModel.sizeProperty];
  } else {
    const auto renderInfo = getLazyRenderInfo();
    sizeValue = [DEValue
      valueWithDimensionVec2:diamond::engine::DimensionVec2Make({.x = renderInfo.boundingRectInRoot.size.width,
                                                                 .y = renderInfo.boundingRectInRoot.size.height})];
  }
  DESize size = {.width = _deSizeDimensionFromEngineDimension(sizeValue.dimensionVec2Value.x),
                 .height = _deSizeDimensionFromEngineDimension(sizeValue.dimensionVec2Value.y)};
  BOOL isAbsoluteSize = size.width.type == DESizeDimensionTypeFixed && size.height.type == DESizeDimensionTypeFixed;
  BOOL skipChildren =
    interestingLayers.has_value() && (interestingLayers->find(self.identifier) == interestingLayers->end());

  if (!isAbsoluteSize) {
    // See if we should convert it to absolute size by querying the renderer for the size it currently is
    if (skipChildren || convertToAbsoluteSizeBlock(size, (DEVisualLayoutLayer __kindof *)self)) {
      const auto renderInfo = getLazyRenderInfo();
      sizeValue = [DEValue
        valueWithDimensionVec2:diamond::engine::DimensionVec2Make({.x = renderInfo.boundingRectInRoot.size.width,
                                                                   .y = renderInfo.boundingRectInRoot.size.height})];
      size = {.width = _deSizeDimensionFromEngineDimension(sizeValue.dimensionVec2Value.x),
              .height = _deSizeDimensionFromEngineDimension(sizeValue.dimensionVec2Value.y)};
    }
  }

  DEValue *naturalSizeValue;
  DEPortModel *naturalSizePort = [patchInstance findOutputPortWithTag:diamond::engine::LayerPorts::NaturalSize];
  if (naturalSizePort) {
    naturalSizeValue = [layoutInterface valueForPort:naturalSizePort ofPatch:patchInstance];
  }

  std::optional<DESize> naturalSize = std::nullopt;
  if (naturalSizeValue) {
    CGFloat naturalWidthInPoints =
      ((naturalSizeValue.dimensionVec2Value.x.value) / [layoutInterface deviceScreenScale]);
    CGFloat naturalHeightInPoints =
      ((naturalSizeValue.dimensionVec2Value.y.value) / [layoutInterface deviceScreenScale]);
    DESize deNaturalSize = (DESize) {.width = DESizeDimensionMake(naturalWidthInPoints),
                                     .height = DESizeDimensionMake(naturalHeightInPoints)};
    naturalSize = deNaturalSize;
  }

  if (patchInstance.isText || [patchInstance.prototype isEqualToString:DEPatchPrototypeShapeLayer]) {
    if (size.width.type == DESizeDimensionTypeAuto) {
      size.width.type = DESizeDimensionTypeFixed;
      const auto renderInfo = getLazyRenderInfo();
      if (parentHasCapheightAndBaselineEnabled && patchInstance.isText) {
        size.width.value = renderInfo.textBoundingRectInRoot.size.width;
      } else {
        size.width.value = renderInfo.boundingRectInRoot.size.width;
      }
    }
    if (size.height.type == DESizeDimensionTypeAuto) {
      size.height.type = DESizeDimensionTypeFixed;
      const auto renderInfo = getLazyRenderInfo();
      if (parentHasCapheightAndBaselineEnabled && patchInstance.isText) {
        size.height.value = renderInfo.textBoundingRectInRoot.size.height;
      } else {
        size.height.value = renderInfo.boundingRectInRoot.size.height;
      }
    }
  }

  DEMargins margins = DEMarginsZero; // Components may not expose their margins :(
  if (layerModel.layoutMarginProperty) {
    DEFloatVec4 marginsValue = [layoutInterface valueFromProperty:layerModel.layoutMarginProperty].floatVec4Value;
    margins = DEMarginsMake(marginsValue.x, marginsValue.y, marginsValue.z, marginsValue.w);
  }

  if ([patchInstance canContainChildLayers:layoutInterface.mainLookup]) {
    BOOL layoutEnabled = NO;
    if (layerModel.layoutEnabledProperty) {
      layoutEnabled = [layoutInterface valueFromProperty:layerModel.layoutEnabledProperty].boolValue;
    }
    BOOL hasCapheightAndBaselineEnabled = NO;
    if (layerModel.layoutWithCapHeightBaselineProperty) {
      hasCapheightAndBaselineEnabled =
        [layoutInterface valueFromProperty:layerModel.layoutWithCapHeightBaselineProperty].boolValue;
    }

    DEFloatVec4 paddingsValue = [layoutInterface valueFromProperty:layerModel.layoutPaddingProperty].floatVec4Value;
    DEPaddings paddings = DEPaddingsMake(paddingsValue.x, paddingsValue.y, paddingsValue.z, paddingsValue.w);

    diamond::engine::FlexDirection directionValue = static_cast<diamond::engine::FlexDirection>(
      [layoutInterface valueFromProperty:layerModel.layoutDirectionProperty].integerValue);
    DEContainerDirection direction;
    switch (directionValue) {
      case diamond::engine::FlexDirection::COLUMN:
        direction = DEContainerDirectionVertical;
        break;
      case diamond::engine::FlexDirection::ROW:
        direction = DEContainerDirectionHorizontal;
        break;
      case diamond::engine::FlexDirection::GRID:
        direction = DEContainerDirectionGrid;
        break;
      default:
        DE_SWITCH_UNEXPECTED_VALUE_REPORT(diamond::engine::FlexDirection, directionValue);
        break;
    }

    DEFloatVec2 aligmentValue = [layoutInterface valueFromProperty:layerModel.layoutAlignmentProperty].floatVec2Value;
    DEContainerAlignment alignment;
    if (aligmentValue.x < 1.0 / 3) {
      if (aligmentValue.y < 1.0 / 3) {
        alignment = DEContainerAlignmentTopLeft;
      } else if (aligmentValue.y > 2.0 / 3) {
        alignment = DEContainerAlignmentBottomLeft;
      } else {
        alignment = DEContainerAlignmentLeft;
      }
    } else if (aligmentValue.x > 2.0 / 3) {
      if (aligmentValue.y < 1.0 / 3) {
        alignment = DEContainerAlignmentTopRight;
      } else if (aligmentValue.y > 2.0 / 3) {
        alignment = DEContainerAlignmentBottomRight;
      } else {
        alignment = DEContainerAlignmentRight;
      }
    } else {
      if (aligmentValue.y < 1.0 / 3) {
        alignment = DEContainerAlignmentTop;
      } else if (aligmentValue.y > 2.0 / 3) {
        alignment = DEContainerAlignmentBottom;
      } else {
        alignment = DEContainerAlignmentCenter;
      }
    }

    diamond::engine::SpacingVec2 spacingValue =
      [layoutInterface valueFromProperty:layerModel.layoutSpacingProperty].spacingVec2Value;
    DESpacing horizontalSpacing = _deSpacingFromEngineSpacing(spacingValue.x);
    DESpacing verticalSpacing = _deSpacingFromEngineSpacing(spacingValue.y);
    NSMutableArray<DEVisualLayoutLayer __kindof *> *children = [NSMutableArray arrayWithCapacity:self.sublayers.count];
    if (!skipChildren) {
      for (DELayer *sublayer in self.sublayers.reverseObjectEnumerator) {
        const auto converted = [sublayer _helperConvertHierarchyToVisualLayout:layoutInterface
                                                        parentHasLayoutEnabled:layoutEnabled
                                          parentHasCapheightAndBaselineEnabled:hasCapheightAndBaselineEnabled
                                                             interestingLayers:interestingLayers
                                                         convertToAbsoluteSize:convertToAbsoluteSizeBlock];
        if (converted) {
          [children addObject:converted];
        }
      }
    }
    // We don't iterate over submasks because they layers inside a mask (being a masked) are not affected by layout

    return [[DEVisualLayoutContainer alloc] initWithIdentifier:self.identifier
                                                        origin:origin
                                                        anchor:anchor
                                                          size:size
                                                       margins:margins
                                                 layoutEnabled:layoutEnabled
                                                      paddings:paddings
                                                     direction:direction
                                                     alignment:alignment
                                             horizontalSpacing:horizontalSpacing
                                               verticalSpacing:verticalSpacing
                                                      children:children];
  } else {
    return [[DEVisualLayoutLayer alloc] initWithIdentifier:self.identifier
                                                    origin:origin
                                                    anchor:anchor
                                                      size:size
                                               naturalSize:naturalSize
                                                   margins:margins];
  }
}

@end
