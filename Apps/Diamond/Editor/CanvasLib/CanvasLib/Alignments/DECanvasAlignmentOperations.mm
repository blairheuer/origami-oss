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

#import "DECanvasAlignmentOperations.h"

#import <iostream>
#import <numeric>

#import <EditorLib/DERendererInspector+Utils.h>
#import <Model/DELayer.h>
#import <Model/DELayerHierarchy.h>
#import <Utils/CGGeometry+DAdditions.h>
#import <Utils/NSArray+DAdditions.h>
#import <ViewUtils/DEGraphicsUtils.h>

#import "DECanvasEditingLayerInfo.h"

/**
 Abstract function to perform an alignment on an array of rectangles in a specified parents bounds

 @param toAlign The vector of rects to align
 @param parentBounds The bounds of the parent to align to
 @return An array of aligned rects that can be re-applied to layers
 */
typedef std::vector<DECanvasAlignmentRectInfo> (^DECanvasAlignmentFunction)(
  std::vector<DECanvasAlignmentRectInfo> toAlign, const CGRect &parentBounds);

#pragma mark - Helper methods

// Wrap unpacking and repacking the rect so that there's less overhead when writing new alignment operations
NS_INLINE void align(std::vector<DECanvasAlignmentRectInfo> &rects, std::function<void(CGRect &)> alignmentFn)
{
  std::transform(rects.begin(), rects.end(), rects.begin(), [&](DECanvasAlignmentRectInfo &info) {
    alignmentFn(info.alignedRect);
    return info;
  });
}

DEFloatVec3 DECanvasAlignmentRectInfo::alignedPosition() const
{
  CGPoint offset = alignedRect.origin - originalRect.origin;
  offset = roundPointToPixelGrid(offset, deviceScale_);
  return (DEFloatVec3) {originalPosition.x + offset.x, originalPosition.y + offset.y, originalPosition.z};
}

#pragma mark - Alignment Operations

static DECanvasAlignmentFunction _DECanvasAlignmentFunctionForOperation(DECanvasAlignmentOperation operation)
{
  switch (operation) {
    // Align to the left of the parent
    case DECanvasAlignmentOperationLeft:
      return ^(std::vector<DECanvasAlignmentRectInfo> rects, const CGRect &parentBounds) {
        align(rects, [&](CGRect &r) { r.origin.x = parentBounds.origin.x; });
        return rects;
      };

    // Align to the center, taking into account the width of each select layer
    case DECanvasAlignmentOperationCenter:
      return ^(std::vector<DECanvasAlignmentRectInfo> rects, const CGRect &parentBounds) {
        align(rects, [&](CGRect &r) { r.origin.x = CGRectGetMidX(parentBounds) - (CGRectGetWidth(r) / 2); });
        return rects;
      };

    // Align to the right, taking into account the width of each select layer
    case DECanvasAlignmentOperationRight:
      return ^(std::vector<DECanvasAlignmentRectInfo> rects, const CGRect &parentBounds) {
        align(rects, [&](CGRect &r) { r.origin.x = CGRectGetMaxX(parentBounds) - CGRectGetWidth(r); });
        return rects;
      };

    // Align to the top of the parent
    case DECanvasAlignmentOperationTop:
      return ^(std::vector<DECanvasAlignmentRectInfo> rects, const CGRect &parentBounds) {
        align(rects, [&](CGRect &r) { r.origin.y = parentBounds.origin.y; });
        return rects;
      };

    // Align to the middle, taking into account the width of each select layer
    case DECanvasAlignmentOperationMiddle:
      return ^(std::vector<DECanvasAlignmentRectInfo> rects, const CGRect &parentBounds) {
        align(rects, [&](CGRect &r) { r.origin.y = CGRectGetMidY(parentBounds) - (CGRectGetHeight(r) / 2); });
        return rects;
      };

    // Align to the bottom, taking into account the width of each select layer
    case DECanvasAlignmentOperationBottom:
      return ^(std::vector<DECanvasAlignmentRectInfo> rects, const CGRect &parentBounds) {
        align(rects, [&](CGRect &r) { r.origin.y = CGRectGetMaxY(parentBounds) - CGRectGetHeight(r); });
        return rects;
      };

    case DECanvasAlignmentOperationDistributeHorizontally:
      return ^(std::vector<DECanvasAlignmentRectInfo> rects, const CGRect &parentBounds) {
        // This operation is only valid with at least 3 layers selected
        if (rects.size() < 3) {
          return rects;
        }

        // Sort the layers so we distribute them from smallest to largest X to prevent re-ordering
        std::sort(
          rects.begin(), rects.end(), [](const DECanvasAlignmentRectInfo &a, const DECanvasAlignmentRectInfo &b) {
            return a.alignedRect.origin.x < b.alignedRect.origin.x;
          });

        // Work out total width of the content which will give us the spacing between items
        const auto width = std::accumulate(
          rects.begin(), rects.end(), 0.0, [&](CGFloat before, const DECanvasAlignmentRectInfo &nextInfo) {
            return before + CGRectGetWidth(nextInfo.alignedRect);
          });
        const auto spacing = (parentBounds.size.width - width) / (rects.size() - 1);

        // Distribute our rectangles
        CGFloat origin = CGRectGetMinX(parentBounds);
        align(rects, [&](CGRect &r) {
          r.origin.x = origin;
          origin += CGRectGetWidth(r) + spacing;
        });
        return rects;
      };

    case DECanvasAlignmentOperationDistributeVertically:
      return ^(std::vector<DECanvasAlignmentRectInfo> rects, const CGRect &parentBounds) {
        // This operation is only valid with at least 3 layers selected
        if (rects.size() < 3) {
          return rects;
        }

        // Sort the layers so we distribute them from smallest to largest Y to prevent re-ordering
        std::sort(
          rects.begin(), rects.end(), [](const DECanvasAlignmentRectInfo &a, const DECanvasAlignmentRectInfo &b) {
            return a.alignedRect.origin.y < b.alignedRect.origin.y;
          });

        // Work out total height of the content which will give us the spacing between items
        const auto height = std::accumulate(
          rects.begin(), rects.end(), 0.0, [&](CGFloat before, const DECanvasAlignmentRectInfo &nextInfo) {
            return before + CGRectGetHeight(nextInfo.alignedRect);
          });
        const auto spacing = (parentBounds.size.height - height) / (rects.size() - 1);

        // Distribute our rectangles
        CGFloat origin = CGRectGetMinY(parentBounds);
        align(rects, [&](CGRect &r) {
          r.origin.y = origin;
          origin += CGRectGetHeight(r) + spacing;
        });
        return rects;
      };

    default:
      NSCAssert(false, @"Alignment function has not been implemented");
      break;
  }

  return nullptr;
}

std::vector<DECanvasAlignmentRectInfo> DECanvasAlignLayers(NSArray<DECanvasLayerModel *> *layers,
                                                           DERendererInspector *rendererInspector,
                                                           DEPatchContainer *currentContainer,
                                                           DECanvasAlignmentOperation operation,
                                                           CGFloat deviceScale,
                                                           CGAffineTransform transformFromContent)
{
  if (layers.count < 1) {
    return {};
  }

  NSArray<NSNumber *> *selectedLayerIdsWithPositionProperty = [layers map:^id(DECanvasLayerModel *m) {
    // Check if we have a position property
    return m.positionProperty ? @(m.identifier) : nil;
  }];

  DECanvasLayerModel *layerModel = layers.firstObject;

  CGRect parentBounds = CGRectNull;
  if (layers.count > 1) {
    parentBounds = [rendererInspector boundingRectForLayerPatches:selectedLayerIdsWithPositionProperty];
  } else {
    DELayer *parent = [currentContainer.layerHierarchy findParentOfLayerWithIdentifier:layerModel.identifier];
    parentBounds = [rendererInspector boundingRectForLayerPatch:parent.identifier loopIndex:0];
  }

  // Build up our vector of rects to align, this tuple contains the model, the original rect and an aligned rect
  // We map this as a tuple of layer models to rect so that we can sort the layers for distribution operations if needed
  std::vector<DECanvasAlignmentRectInfo> rectsToAlign;

  // Map all our selected layer models into a struct for aligning
  for (DECanvasLayerModel *model in layers) {
    DREditingLayerInfo *info = [rendererInspector layerInfoForEditingForLayerPatch:model.identifier loopIndex:0];

    DECanvasEditingLayerInfo *infoForModel =
      [DECanvasEditingLayerInfo infoWithRendererBoundingRectInfo:info transformFromContent:transformFromContent];

    rectsToAlign.emplace_back(model, infoForModel.boundingRect, infoForModel.position, deviceScale);
  }

  auto alignFn = _DECanvasAlignmentFunctionForOperation(operation);

  // Apply the alignment function
  return alignFn(rectsToAlign, parentBounds);
}
