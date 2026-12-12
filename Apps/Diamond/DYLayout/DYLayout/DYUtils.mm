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

#import "DYUtils.h"

#import <DEReportObjC/DEReportObjC.h>
#import <Utils/DESafeAccess.h>
#import <diamond/utils/math.h>

#import "DYContainer.h"
#import "DYEdgeInsets.h"
#import "DYNode+Internal.h"
#import "DYPosition.h"
#import "DYSize.h"
#import "DYSpacing.h"
#import "DYTypes.h"

#pragma mark - Alignment & Direction Utils

NS_INLINE BOOL isAlignmentLeftLike(DYAlignment alignment)
{
  return (alignment == DYAlignmentTopLeft || alignment == DYAlignmentLeft || alignment == DYAlignmentBottomLeft);
}

NS_INLINE BOOL isAlignmentTopLike(DYAlignment alignment)
{
  return (alignment == DYAlignmentTopLeft || alignment == DYAlignmentTop || alignment == DYAlignmentTopRight);
}

NS_INLINE BOOL isAlignmentRightLike(DYAlignment alignment)
{
  return (alignment == DYAlignmentTopRight || alignment == DYAlignmentRight || alignment == DYAlignmentBottomRight);
}

NS_INLINE BOOL isAlignmentBottomLike(DYAlignment alignment)
{
  return (alignment == DYAlignmentBottomLeft || alignment == DYAlignmentBottom || alignment == DYAlignmentBottomRight);
}

NS_INLINE YGAlign YGVerticalAlignFromAlignment(DYAlignment alignment)
{
  if (isAlignmentLeftLike(alignment)) {
    return YGAlignFlexStart;
  } else if (isAlignmentRightLike(alignment)) {
    return YGAlignFlexEnd;
  } else {
    return YGAlignCenter;
  }
}

NS_INLINE YGAlign YGHorizontalAlignFromAlignment(DYAlignment alignment)
{
  if (isAlignmentTopLike(alignment)) {
    return YGAlignFlexStart;
  } else if (isAlignmentBottomLike(alignment)) {
    return YGAlignFlexEnd;
  } else {
    return YGAlignCenter;
  }
}

NS_INLINE YGJustify YGHorizontalJustifyFromSpacingAndAnchor(DYSpacing *s, DYAlignment alignment)
{
  if (s.isEvenly) {
    return YGJustifySpaceEvenly;
  } else if (s.isBetween) {
    return YGJustifySpaceBetween;
  } else {
    if (isAlignmentLeftLike(alignment)) {
      return YGJustifyFlexStart;
    } else if (isAlignmentRightLike(alignment)) {
      return YGJustifyFlexEnd;
    } else {
      return YGJustifyCenter;
    }
  }
};

NS_INLINE YGJustify YGVerticalJustifyFromSpacingAndAnchor(DYSpacing *s, DYAlignment alignment)
{
  if (s.isEvenly) {
    return YGJustifySpaceEvenly;
  } else if (s.isBetween) {
    return YGJustifySpaceBetween;
  } else {
    if (isAlignmentTopLike(alignment)) {
      return YGJustifyFlexStart;
    } else if (isAlignmentBottomLike(alignment)) {
      return YGJustifyFlexEnd;
    } else {
      return YGJustifyCenter;
    }
  }
};

NS_INLINE YGFlexDirection YGFlexDirectionFromLayoutDirection(DYContainerDirection direction)
{
  switch (direction) {
    case DYContainerDirectionVertical:
      return YGFlexDirectionColumn;
    case DYContainerDirectionHorizontal:
    case DYContainerDirectionGrid:
    default:
      return YGFlexDirectionRow;
  }
};

#pragma mark - Public Utils
YGNode *
convertDYNodeToYoga(__kindof DYNode *layer, DYContainer *_Nullable parent, const BOOL isLastChild, YGConfigRef config)
{
  // TODO: This function is the same logic as RenderLayerConfigurator::finalizeLayoutConfiguration. We could probably turn
  // them both into a static function which takes a couple structs of values (for size, alignment, etc) and then share the code.
  BOOL isRoot = parent == nil;
  DYContainer *asContainer = DESafeCastToClass(layer, DYContainer);

  YGNode *yogaNode = YGNodeNewWithConfig(config);
  YGNodeSetContext(yogaNode, (__bridge void *)layer);

  if (layer.supportsAutoSizing) {
    YGNodeSetMeasureFunc(
      yogaNode,
      [](YGNodeConstRef node, DYFloat width, YGMeasureMode widthMode, DYFloat height, YGMeasureMode heightMode)
        -> YGSize {
        DYNode *originalLayer = (__bridge DYNode *)YGNodeGetContext(node);
        if (originalLayer) {
          CGSize availableSize = {width, height};
          // Make sure to use CGFLOAT_MAX if the width or height should be auto.
          if (widthMode == YGMeasureModeUndefined) {
            availableSize.width = CGFLOAT_MAX;
          }
          if (heightMode == YGMeasureModeUndefined) {
            availableSize.height = CGFLOAT_MAX;
          }
          // Compute the size.
          CGSize computedSize = [originalLayer autoSize:availableSize];
          // Make sure to adjust back the computed size to the fixed size if exact measurements.
          if (widthMode == YGMeasureModeExactly) {
            computedSize.width = width;
          }
          if (heightMode == YGMeasureModeExactly) {
            computedSize.height = height;
          }
          return {static_cast<DYFloat>(computedSize.width), static_cast<DYFloat>(computedSize.height)};
        } else {
          return {0., 0.};
        }
      });
    YGNodeMarkDirty(yogaNode);
  }

  YGNodeStyleSetMinWidth(yogaNode, layer.size.width.minValue ? layer.size.width.minValue.floatValue : YGUndefined);
  YGNodeStyleSetMaxWidth(yogaNode, layer.size.width.maxValue ? layer.size.width.maxValue.floatValue : YGUndefined);
  YGNodeStyleSetMinHeight(yogaNode, layer.size.height.minValue ? layer.size.height.minValue.floatValue : YGUndefined);
  YGNodeStyleSetMaxHeight(yogaNode, layer.size.height.maxValue ? layer.size.height.maxValue.floatValue : YGUndefined);

  // Set Width/Height to 'auto' by default
  YGNodeStyleSetWidth(yogaNode, YGUndefined);
  YGNodeStyleSetHeight(yogaNode, YGUndefined);

  YGAlign alignSelf = YGAlignAuto;
  DYFloat grow = 0.f;
  const bool nonRetinaDisplay = DYFloatEquals(1., YGConfigGetPointScaleFactor(config));
  if (layer.hasFixedSize) {
    YGNodeStyleSetWidth(yogaNode, YGUndefined);
  } else if (NSNumber *percentage = layer.size.width.percentage; percentage != nil) {
    if (isRoot) {
      DECReportMustFix(@"Cannot set the root of the hierarchy to a Percentage");
    } else {
      YGNodeStyleSetWidthPercent(yogaNode, percentage.floatValue);
    }
  } else if (NSNumber *value = layer.size.width.value; value != nil) {
    auto fltValue = value.floatValue;
    if (nonRetinaDisplay && DYFloatEquals(0.5, fltValue)) {
      // For non retina displays. Yoga sets the values of 0.5 as 0 but we need them to be considered at least 1pt (1px) for this case.
      // We only apply it on Fixed values, computed values should be rounded by what Yoga Engine deems appropriate.
      fltValue = 1.0;
    }
    YGNodeStyleSetWidth(yogaNode, fltValue);
  } else if (layer.size.width.isGrow) {
    if (isRoot) {
      DECReportMustFix(@"Cannot set the root of the hierarchy to Grow");
    } else if (parent.direction == DYContainerDirectionVertical) {
      alignSelf = YGAlignStretch;
    } else {
      grow = 1.f;
      YGNodeStyleSetWidth(yogaNode, 0.);
    }
  }

  if (layer.hasFixedSize) {
    YGNodeStyleSetHeight(yogaNode, YGUndefined);
  } else if (NSNumber *percentage = layer.size.height.percentage; percentage != nil) {
    if (isRoot) {
      DECReportMustFix(@"Cannot set the root of the hierarchy to a Percentage");
    } else {
      YGNodeStyleSetHeightPercent(yogaNode, percentage.floatValue);
    }
  } else if (NSNumber *value = layer.size.height.value; value != nil) {
    auto fltValue = value.floatValue;
    if (nonRetinaDisplay && DYFloatEquals(0.5, fltValue)) {
      // For non retina displays. Yoga sets the values of 0.5 as 0 but we need them to be considered at least 1pt (1px) for this case.
      // We only apply it on Fixed values, computed values should be rounded by what Yoga Engine deems appropriate.
      fltValue = 1.0;
    }
    YGNodeStyleSetHeight(yogaNode, fltValue);
  } else if (layer.size.height.isGrow) {
    if (isRoot) {
      DECReportMustFix(@"Cannot set the root of the hierarchy to Grow");
    } else if (parent.direction == DYContainerDirectionHorizontal) {
      alignSelf = YGAlignStretch;
    } else {
      grow = 1.f;
      YGNodeStyleSetHeight(yogaNode, 0.);
    }
  }

  // Apply our alignment and grow
  YGNodeStyleSetFlexGrow(yogaNode, grow);
  YGNodeStyleSetFlexShrink(yogaNode, grow);
  YGNodeStyleSetAlignSelf(yogaNode, alignSelf);

  if (layer.origin.isRelative) {
    YGNodeStyleSetPositionType(yogaNode, YGPositionTypeRelative);

    // Note that Yoga only supports positive gap values, so we apply negative spacing here
    // to the margins of the child nodes, except on the last one as that will be the right-most/
    // bottom-most one. (Note that we process nodes in the reverse order of the engine, so we
    // want the last one, not the first, which end up being the same.)
    // Also, only apply this the layout direction is not in the other direction (same and
    // DYContainerDirectionGrid should be allowed).
    const DYFloat dx = isLastChild || parent.direction == DYContainerDirectionVertical
      ? 0.
      : std::fmin(parent.horizontalSpacing.value.floatValue, 0.);
    const DYFloat dy = isLastChild || parent.direction == DYContainerDirectionHorizontal
      ? 0.
      : std::fmin(parent.verticalSpacing.value.floatValue, 0.);

    YGNodeStyleSetMargin(yogaNode, YGEdgeTop, layer.margins.top);
    YGNodeStyleSetMargin(yogaNode, YGEdgeRight, layer.margins.right + dx);
    YGNodeStyleSetMargin(yogaNode, YGEdgeBottom, layer.margins.bottom + dy);
    YGNodeStyleSetMargin(yogaNode, YGEdgeLeft, layer.margins.left);
  } else {
    YGNodeStyleSetPositionType(yogaNode, YGPositionTypeAbsolute);
    YGNodeStyleSetPosition(yogaNode, YGEdgeLeft, layer.origin.x);
    YGNodeStyleSetPosition(yogaNode, YGEdgeTop, layer.origin.y);
    if (layer.size.width.isGrow) {
      YGNodeStyleSetWidthPercent(yogaNode, 100);
    }

    if (layer.size.height.isGrow) {
      YGNodeStyleSetHeightPercent(yogaNode, 100);
    }

    // Margin should not apply when absolutely positioned.
    YGNodeStyleSetMargin(yogaNode, YGEdgeTop, YGUndefined);
    YGNodeStyleSetMargin(yogaNode, YGEdgeRight, YGUndefined);
    YGNodeStyleSetMargin(yogaNode, YGEdgeBottom, YGUndefined);
    YGNodeStyleSetMargin(yogaNode, YGEdgeLeft, YGUndefined);
  }

  if (asContainer) {
    const DYContainerDirection ownDirection = asContainer.direction;
    const DYAlignment ownAlignment = asContainer.alignment;

    // Apply direction
    YGNodeStyleSetFlexDirection(yogaNode, YGFlexDirectionFromLayoutDirection(ownDirection));
    YGNodeStyleSetFlexWrap(yogaNode, ownDirection == DYContainerDirectionGrid ? YGWrapWrap : YGWrapNoWrap);

    // Apply aligment
    YGAlign align;
    YGJustify justify;
    if (ownDirection == DYContainerDirectionVertical) {
      align = YGVerticalAlignFromAlignment(ownAlignment);
      justify = YGVerticalJustifyFromSpacingAndAnchor(asContainer.verticalSpacing, ownAlignment);
    } else {
      align = YGHorizontalAlignFromAlignment(ownAlignment);
      justify = YGHorizontalJustifyFromSpacingAndAnchor(asContainer.horizontalSpacing, ownAlignment);
    }

    YGNodeStyleSetAlignItems(yogaNode, align);
    YGNodeStyleSetAlignContent(yogaNode, align);
    YGNodeStyleSetJustifyContent(yogaNode, justify);

    YGNodeStyleSetPadding(yogaNode, YGEdgeTop, asContainer.paddings.top);
    YGNodeStyleSetPadding(yogaNode, YGEdgeRight, asContainer.paddings.right);
    YGNodeStyleSetPadding(yogaNode, YGEdgeBottom, asContainer.paddings.bottom);
    YGNodeStyleSetPadding(yogaNode, YGEdgeLeft, asContainer.paddings.left);

    // Note that Yoga only supports positive gap values, so we apply positive spacing here, but
    // apply negative spacing to the child nodes.
    YGNodeStyleSetGap(yogaNode, YGGutterColumn, std::fmax([asContainer.horizontalSpacing.value floatValue], 0.));
    YGNodeStyleSetGap(yogaNode, YGGutterRow, std::fmax([asContainer.verticalSpacing.value floatValue], 0.));

    if (layer.isScrollableContainer) {
      // Yoga will only allow the main axis to grow beyond the parent scroll container and
      // thus be scrollable, but the cross axis will be limited and not be scrollable, so
      // the direction of your container and the scroll container must be the same. If you
      // hit this warning, do one of the following:
      //
      // 1) If your container needs to layout in a different direction than you want it to
      // scroll, then you must add an intermediate auto-sized container between it
      // and the scroll container that has the same direction as your scroll container.
      //
      // 2) If your container can layout in the same direction as you want to scroll, then
      // you probably just need to set DYScrollContainer.direction to be the same as
      // your container so that it knows what way you are scrolling.
      DECReportMustFixIf(parent.direction != asContainer.direction,
                         @"The direction of a scollable DYContainer must match the direction of its parent.");
      YGNodeStyleSetOverflow(yogaNode, YGOverflowScroll);
    } else {
      YGNodeStyleSetOverflow(yogaNode, YGOverflowVisible);
    }

    // Recurse
    // We have to know which child is the last one to be able to potentially turn off
    // additional margin added when the container has negative spacing applied. So we
    // have to first find the first enabled child from the end as that will be our last.
    NSInteger lastChildIdx = NSNotFound;
    const NSInteger childCount = asContainer.children.count;
    for (NSInteger childIdx = childCount - 1; childIdx >= 0; --childIdx) {
      if (asContainer.children[childIdx].enable) {
        lastChildIdx = childIdx;
        break;
      }
    }
    for (NSInteger childIdx = 0; childIdx < childCount; ++childIdx) {
      auto *const child = asContainer.children[childIdx];
      if (child.enable) {
        YGNode *const yogaChild = convertDYNodeToYoga(child, asContainer, childIdx == lastChildIdx, config);
        YGNodeInsertChild(yogaNode, yogaChild, YGNodeGetChildCount(yogaNode));
        YGNodeSetContext(yogaChild, (__bridge void *)child);
      }
    }
  }

  return yogaNode;
}

void updateViewFramesFromYoga(YGNode *yogaNode, CGSize parentSize)
{
  DYNode *originalLayer = (__bridge DYNode *)YGNodeGetContext(yogaNode);
  DYContainer *asContainer = DESafeCastToClass(originalLayer, DYContainer);

  const DYFloat nodeWidth = YGNodeLayoutGetWidth(yogaNode);
  const DYFloat nodeHeight = YGNodeLayoutGetHeight(yogaNode);

  if (asContainer) {
    for (NSUInteger i = 0; i < YGNodeGetChildCount(yogaNode); ++i) {
      YGNode *yogaChild = YGNodeGetChild(yogaNode, i);
      updateViewFramesFromYoga(yogaChild, {nodeWidth, nodeHeight});
    }
  }

  const auto computeAnchor =
    [](DYFloat position, DYFloat anchor, DYFloat dimension, DYFloat parentDimension) -> DYFloat {
    return position + (anchor * (parentDimension - dimension));
  };

  const DYFloat x = YGNodeLayoutGetLeft(yogaNode);
  const DYFloat y = YGNodeLayoutGetTop(yogaNode);
  // Anchor will always be 0,0 for a relative position so it won't interfere with the yoga computed origin.
  const CGPoint anchor = originalLayer.origin.anchor;
  [originalLayer setViewFrame:CGRectMake(computeAnchor(x, anchor.x, nodeWidth, parentSize.width),
                                         computeAnchor(y, anchor.y, nodeHeight, parentSize.height),
                                         nodeWidth,
                                         nodeHeight)];
}

void updateViewHiddenFromDYNodes(__kindof DYNode *layer)
{
  [layer syncNodeEnableToViewHidden];

  // If not enabled, then everything below is hidden already and we can avoid recursion.
  if (layer.enable) {
    if (DYContainer *asContainer = DESafeCastToClass(layer, DYContainer)) {
      for (__kindof DYNode *childLayer in asContainer.children) {
        updateViewHiddenFromDYNodes(childLayer);
      }
    }
  }
}

#pragma mark - Anchor Utils

CGPoint anchorPointFromAlignment(DYAlignment alignment)
{
  switch (alignment) {
    case DYAlignmentTopLeft:
      return {0., 0.};
    case DYAlignmentTop:
      return {.5, 0.};
    case DYAlignmentTopRight:
      return {1., 0.};
    case DYAlignmentRight:
      return {1., .5};
    case DYAlignmentBottomRight:
      return {1., 1.};
    case DYAlignmentBottom:
      return {.5, 1.};
    case DYAlignmentBottomLeft:
      return {0., 1.};
    case DYAlignmentLeft:
      return {0., .5};
    case DYAlignmentCenter:
    default:
      return {.5, .5};
  }
}

#pragma mark - Type Utils

BOOL DYFloatEquals(const DYFloat a, const DYFloat b)
{
  return diamond::math::FloatsEqual(a, b);
}
