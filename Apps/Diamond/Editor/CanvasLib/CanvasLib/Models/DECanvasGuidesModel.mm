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

#import "DECanvasGuidesModel.h"

#import <EditorLib/DERendererInspector+Utils.h>
#import <Model/DELayer+Utils.h>
#import <Model/DELayerHierarchy.h>
#import <Model/DEPatchModel.h>
#import <Model/DEPatchModel+Search.h>
#import <Utils/NSArray+DAdditions.h>

#import "DECanvasLayerModel.h"
#import "DECanvasManipulationOperation.h"
#import "DESnappingGuide.h"

static const CGFloat rootTolerance = 4.0;
static const CGFloat normalTolerance = 2.0;

typedef NS_ENUM(NSUInteger, DECanvasGuidePosition) {
  DECanvasGuidePositionMin,
  DECanvasGuidePositionMid,
  DECanvasGuidePositionMax,
};

// Struct to help define what guides should be made for a layer
struct DECanvasGuideDefinition {
  DECanvasGuideAxis axis = DECanvasGuideAxisHorizontal;
  DECanvasGuidePosition position = DECanvasGuidePositionMin;
};

@implementation DECanvasGuidesModel

+ (NSArray<DESnappingGuide *> *)staticGuidesForCurrentContainer:(DEPatchContainer *)currentContainer
                                               selectedLayerIds:(NSSet<NSNumber *> *)selectedLayerIds
                                                      stateSize:(CGSize)stateSize
                                         focusedLayerIdentifier:(DEIdentifier)focusedLayerIdentifier
                                              rendererInspector:(DERendererInspector *)rendererInspector
                                                      loopIndex:(NSUInteger)loopIndex
                                              capHeightBaseline:(BOOL)capHeightBaseline
{
  NSArray<DESnappingGuide *> *result =
    [self parentStaticGuidesForCurrentContainer:currentContainer
                                      stateSize:stateSize
                         focusedLayerIdentifier:focusedLayerIdentifier
                              rendererInspector:(DERendererInspector *)rendererInspector
                                      loopIndex:loopIndex
                              capHeightBaseline:capHeightBaseline];
  result = [result arrayByAddingObjectsFromArray:[self siblingStaticGuidesForCurrentContainer:currentContainer
                                                                             selectedLayerIds:selectedLayerIds
                                                                       focusedLayerIdentifier:focusedLayerIdentifier
                                                                            rendererInspector:rendererInspector
                                                                                    loopIndex:loopIndex
                                                                            capHeightBaseline:capHeightBaseline]];
  return result;
}

+ (NSArray<DESnappingGuide *> *)parentStaticGuidesForCurrentContainer:(DEPatchContainer *)currentContainer
                                                            stateSize:(CGSize)stateSize
                                               focusedLayerIdentifier:(DEIdentifier)focusedLayerIdentifier
                                                    rendererInspector:(DERendererInspector *)rendererInspector
                                                            loopIndex:(NSUInteger)loopIndex
                                                    capHeightBaseline:(BOOL)capHeightBaseline
{
  NSMutableArray *staticGuides = [NSMutableArray array];

  // Find the parent hierarchy model to base the center/edge guides off of.
  // Fall back to the root if we don't have a valid focus parent
  DELayer *currentParent =
    [currentContainer.layerHierarchy find:focusedLayerIdentifier] ?: currentContainer.layerHierarchy.root;

  CGRect parentRect = (CGRect) {.size = stateSize};
  if (focusedLayerIdentifier != DEIdentifierInvalid) {
    parentRect = [rendererInspector boundingRectForLayerPatch:focusedLayerIdentifier loopIndex:loopIndex];
  }

  // Add guides for our parent/root layer
  [staticGuides addObjectsFromArray:[self guidesForLayer:currentParent
                                            boundingRect:parentRect
                                               tolerance:rootTolerance]];

  return staticGuides;
}

+ (NSArray<DESnappingGuide *> *)siblingStaticGuidesForCurrentContainer:(DEPatchContainer *)currentContainer
                                                      selectedLayerIds:(NSSet<NSNumber *> *)selectedLayerIds
                                                focusedLayerIdentifier:(DEIdentifier)focusedLayerIdentifier
                                                     rendererInspector:(DERendererInspector *)rendererInspector
                                                             loopIndex:(NSUInteger)loopIndex
                                                     capHeightBaseline:(BOOL)capHeightBaseline
{
  NSMutableArray *staticGuides = [NSMutableArray array];

  // Find the parent hierarchy model to base the center/edge guides off of.
  // Fall back to the root if we don't have a valid focus parent
  DELayer *currentParent =
    [currentContainer.layerHierarchy find:focusedLayerIdentifier] ?: currentContainer.layerHierarchy.root;

  // Enumerate all our child layers and make static guides unless they are selected
  for (DELayer *layerModel in currentParent.sublayers) {
    // Skip if this layer is selected otherwise we can snap to ourself/our old position
    if ([selectedLayerIds containsObject:@(layerModel.identifier)]) {
      continue;
    }

    CGRect boundingRect = [rendererInspector boundingRectForLayerPatch:layerModel.identifier loopIndex:loopIndex];

    // If bounding rect is insane, probably a color fill or something
    // TODO (t6704991): how do we want to define eligability?
    if (boundingRect.size.width > 10000 && boundingRect.size.height > 10000) {
      continue;
    }

    [staticGuides addObjectsFromArray:[self guidesForLayer:layerModel
                                              boundingRect:boundingRect
                                                 tolerance:normalTolerance]];
  }
  return staticGuides;
}

+ (CGFloat)coordinateForDefinition:(DECanvasGuideDefinition)def rect:(CGRect)boundingRect
{
  if (def.position == DECanvasGuidePositionMin) {
    if (def.axis == DECanvasGuideAxisHorizontal) {
      return CGRectGetMinX(boundingRect);
    } else {
      return CGRectGetMinY(boundingRect);
    }
  } else if (def.position == DECanvasGuidePositionMid) {
    if (def.axis == DECanvasGuideAxisHorizontal) {
      return CGRectGetMidX(boundingRect);
    } else {
      return CGRectGetMidY(boundingRect);
    }
  } else if (def.position == DECanvasGuidePositionMax) {
    if (def.axis == DECanvasGuideAxisHorizontal) {
      return CGRectGetMaxX(boundingRect);
    } else {
      return CGRectGetMaxY(boundingRect);
    }
  }
  return 0.0;
}

+ (NSArray<DESnappingGuide *> *)guidesForLayer:(DELayer *)model
                                  boundingRect:(CGRect)boundingRect
                                     tolerance:(CGFloat)tolerance
{
  static const std::vector<DECanvasGuideDefinition> definitions = {
    // Horizontal Axis
    {DECanvasGuideAxisHorizontal, DECanvasGuidePositionMin},
    {DECanvasGuideAxisHorizontal, DECanvasGuidePositionMid},
    {DECanvasGuideAxisHorizontal, DECanvasGuidePositionMax},

    // Vertical Axis
    {DECanvasGuideAxisVertical, DECanvasGuidePositionMin},
    {DECanvasGuideAxisVertical, DECanvasGuidePositionMid},
    {DECanvasGuideAxisVertical, DECanvasGuidePositionMax},
  };

  NSMutableArray *guides = [NSMutableArray array];
  for (const auto &def : definitions) {
    [guides addObject:[[DEEdgeSnappingGuide alloc] initWithLayer:model.identifier
                                                            axis:def.axis
                                                       tolerance:tolerance
                                              coordinateToSnapTo:[self coordinateForDefinition:def rect:boundingRect]]];
  }
  return guides;
}

#pragma mark - Snapping
+ (DECanvasSnapResult *)alignRectWithGuides:(const CGRect)rect
                                  zoomScale:(const CGFloat)zoomScale
                              rectTransform:(const DEGuideRectTransform)rectTransform
                              rectNormalize:(const DEGuideRectTransform)rectNormalize
                               guidesToSnap:(NSArray<DESnappingGuide *> *)allGuidesToConsider
                    manipulationConstraints:(const DEManipulationConstraints)manipulationConstraints
{
  NSMutableArray<DESnappingGuide *> *guidesThatSnapped = [NSMutableArray array];

  CGFloat (^clampTolerance)(CGFloat, CGFloat) = ^(CGFloat tolerance, CGFloat zoom) {
    // Clamp to never be larger than our tolerance or less than 1
    return MIN(tolerance, MAX(normalTolerance, (tolerance * (1.f / zoom))));
  };

  // Helper blocks
  BOOL (^shouldSnapToValueWithTolerance)(CGFloat, CGFloat, CGFloat, CGFloat) =
    ^(CGFloat p, CGFloat valueToSnapTo, CGFloat tolerance, CGFloat z) {
      return (BOOL)(fabs((valueToSnapTo * z) - p) <= clampTolerance(tolerance, z));
    };

  // Allows us to reuse the same code for horizontal and vertical snapping
  struct DESnappingByAxis {
    bool canSnapMinEdge = NO;
    bool canSnapMid = NO;
    bool canSnapMaxEdge = NO;
    bool canSnapLength = NO;
    CGFloat proposedMin = 0.0;
    CGFloat proposedMid = 0.0;
    CGFloat proposedMax = 0.0;
    CGFloat proposedLength = 0.0;
  };

  struct DEAlignResult {
    CGFloat alignedOrigin = 0.0;
    CGFloat alignedSize = 0.0;
    BOOL didAlignOrigin = NO;
    BOOL didAlignSize = NO;
    DESnappingGuide *snappedMinToGuide = nil;
    DESnappingGuide *snappedMidToGuide = nil;
    DESnappingGuide *snappedMaxToGuide = nil;
    DESnappingGuide *snappedLengthToGuide = nil;
  };

  // Main snapping function
  DEAlignResult (^snapAxis)(DECanvasGuideAxis, const DESnappingByAxis &) =
    ^(DECanvasGuideAxis axis, const DESnappingByAxis &snapping) {
      __block DEAlignResult result = {.alignedOrigin = snapping.proposedMin, .alignedSize = snapping.proposedLength};

      // Use `snapOrigin` when the value provided is based completely on guide coordinates,
      // so they do not need any rounding.
      void (^snapOrigin)(CGFloat) = ^(CGFloat origin) {
        result.alignedOrigin = origin;
        result.didAlignOrigin = YES;
      };

      // Use `snapOriginButStillRound` and `snapSizeButStillRound` when the value provided is
      // based at least in part on the proposed positions and thus still needs some rounding
      // to avoid non-integral values. Note that this will probably result in some wiggle, but
      // it is the best we can do at this point.
      void (^snapOriginButStillRound)(CGFloat) = ^(CGFloat origin) {
        result.alignedOrigin = origin;
        result.didAlignOrigin = NO;
      };
      void (^snapSizeButStillRound)(CGFloat) = ^(CGFloat size) {
        result.alignedSize = size;
        result.didAlignSize = NO;
      };

      for (__kindof DESnappingGuide *guide in allGuidesToConsider) {
        if (guide.axis != axis) {
          continue;
        }

        if ([guide isKindOfClass:[DEDimensionSnappingGuide class]]) {
          DEDimensionSnappingGuide *dimensionGuide = guide;
          if (snapping.canSnapLength &&
              shouldSnapToValueWithTolerance(
                snapping.proposedLength, dimensionGuide.dimensionToSnapTo, dimensionGuide.tolerance, zoomScale)) {
            if (snapping.canSnapMinEdge) {
              snapOrigin(snapping.proposedMax - (dimensionGuide.dimensionToSnapTo * zoomScale));
            } else {
              snapSizeButStillRound(dimensionGuide.dimensionToSnapTo);
            }
            result.snappedLengthToGuide = guide;
            [guidesThatSnapped addObject:guide];
            break;
          }
        }

        if ([guide isKindOfClass:[DEEdgeSnappingGuide class]]) {
          DEEdgeSnappingGuide *edgeGuide = guide;
          CGFloat snappedOrigin = edgeGuide.coordinateToSnapTo * zoomScale;

          // Snap top if needed
          if (snapping.canSnapMinEdge &&
              shouldSnapToValueWithTolerance(
                snapping.proposedMin, edgeGuide.coordinateToSnapTo, edgeGuide.tolerance, zoomScale)) {
            snapOrigin(snappedOrigin);
            result.snappedMinToGuide = guide;
            // If we are also changing the height during (e.g. resizing from the top) we want to snap as size
            if (snapping.canSnapLength) {
              snapSizeButStillRound(snapping.proposedLength + (snapping.proposedMin - snappedOrigin));
              result.snappedLengthToGuide = guide;
            }

            [guidesThatSnapped addObject:guide];
            break;
          }

          // Snap bottom
          if (snapping.canSnapMaxEdge &&
              shouldSnapToValueWithTolerance(
                snapping.proposedMax, edgeGuide.coordinateToSnapTo, edgeGuide.tolerance, zoomScale)) {
            // If we are not adjusting our top point then offset back so just our size snaps
            if (snapping.canSnapLength) {
              CGFloat length = snappedOrigin - snapping.proposedMin;
              snapOriginButStillRound(snappedOrigin - length);
              snapSizeButStillRound(length);
              result.snappedMaxToGuide = guide;
              result.snappedLengthToGuide = guide;
            } else {
              // Just moving
              snapOriginButStillRound(snappedOrigin - snapping.proposedLength);
              result.snappedMaxToGuide = guide;
            }

            [guidesThatSnapped addObject:guide];
            break;
          }

          // Snap midpoint
          if (snapping.canSnapMid &&
              shouldSnapToValueWithTolerance(
                snapping.proposedMid, edgeGuide.coordinateToSnapTo, edgeGuide.tolerance, zoomScale)) {
            if (snapping.canSnapLength) {
              CGFloat diff = (snapping.proposedMid - snappedOrigin) * 2;
              if (snapping.canSnapMinEdge) {
                // Resizing from min edge
                snapOriginButStillRound(snapping.proposedMin - diff);
                snapSizeButStillRound(snapping.proposedLength + diff);
                result.snappedMidToGuide = guide;
                result.snappedLengthToGuide = guide;
              } else {
                // Resizing from max edge
                snapSizeButStillRound(snapping.proposedLength - diff);
                result.snappedLengthToGuide = guide;
              }
            } else {
              // Just moving
              snapOriginButStillRound(snappedOrigin - (snapping.proposedLength / 2));
              result.snappedMidToGuide = guide;
            }

            [guidesThatSnapped addObject:guide];
            break;
          }
        }
      }

      return result;
    };

  // Transform our rect if needed
  CGRect transformedRect = rectTransform ? rectTransform(rect) : rect;

  CGRect (^scaleRect)(CGRect, CGFloat) = ^(CGRect r, CGFloat scale) {
    return CGRectMake(r.origin.x * scale, r.origin.y * scale, r.size.width * scale, r.size.height * scale);
  };

  // Scale rect by zoom scale
  CGRect scaledRect = scaleRect(transformedRect, zoomScale);

  // Snap vertically
  DESnappingByAxis vertical = {
    .canSnapMinEdge = manipulationConstraints.canModifyOriginY,
    .canSnapMid = manipulationConstraints.canModifyOriginY || manipulationConstraints.canModifyHeight,
    // We can only snap the max edge if we are moving or resizing from the max edge, but not both (i.e. resizing from the min edge)
    .canSnapMaxEdge = (bool)(manipulationConstraints.canModifyOriginY ^ manipulationConstraints.canModifyHeight),
    .canSnapLength = manipulationConstraints.canModifyHeight,
    .proposedMin = CGRectGetMinY(scaledRect),
    .proposedMid = CGRectGetMidY(scaledRect),
    .proposedMax = CGRectGetMaxY(scaledRect),
    .proposedLength = scaledRect.size.height,
  };

  // Snap horizontally
  DESnappingByAxis horizontal = {
    .canSnapMinEdge = manipulationConstraints.canModifyOriginX,
    .canSnapMid = manipulationConstraints.canModifyOriginX || manipulationConstraints.canModifyWidth,
    // We can only snap the max edge if we are moving or resizing from the max edge, but not both (i.e. resizing from the min edge)
    .canSnapMaxEdge = (bool)(manipulationConstraints.canModifyOriginX ^ manipulationConstraints.canModifyWidth),
    .canSnapLength = manipulationConstraints.canModifyWidth,
    .proposedMin = CGRectGetMinX(scaledRect),
    .proposedMid = CGRectGetMidX(scaledRect),
    .proposedMax = CGRectGetMaxX(scaledRect),
    .proposedLength = scaledRect.size.width,
  };

  DEAlignResult verticalSnap = snapAxis(DECanvasGuideAxisVertical, vertical);

  DEAlignResult horizontalSnap = snapAxis(DECanvasGuideAxisHorizontal, horizontal);

  // Update our rect
  scaledRect.origin = {horizontalSnap.alignedOrigin, verticalSnap.alignedOrigin};
  scaledRect.size = {horizontalSnap.alignedSize, verticalSnap.alignedSize};

  // Scale rect by zoom scale (we apply the inverse zoom to reverse the transform from earlier)
  CGRect unscaledRect = scaleRect(scaledRect, 1.f / zoomScale);

  // Normalize our rect if needed
  CGRect normalizedRect = rectNormalize ? rectNormalize(unscaledRect) : unscaledRect;

  // We out
  return [DECanvasSnapResult snapResultWithAlignedRect:normalizedRect
                               manipulationConstraints:manipulationConstraints
                                   allGuidesConsidered:allGuidesToConsider
                                     guidesThatSnapped:guidesThatSnapped
                                      snappedPositionX:horizontalSnap.didAlignOrigin
                                      snappedPositionY:verticalSnap.didAlignOrigin
                                      snappedSizeWidth:horizontalSnap.didAlignSize
                                     snappedSizeHeight:verticalSnap.didAlignSize
                                    snappedMinXToGuide:horizontalSnap.snappedMinToGuide
                                    snappedMinYToGuide:verticalSnap.snappedMinToGuide
                                    snappedMidXToGuide:horizontalSnap.snappedMidToGuide
                                    snappedMidYToGuide:verticalSnap.snappedMidToGuide
                                    snappedMaxXToGuide:horizontalSnap.snappedMaxToGuide
                                    snappedMaxYToGuide:verticalSnap.snappedMaxToGuide
                                   snappedWidthToGuide:horizontalSnap.snappedLengthToGuide
                                  snappedHeightToGuide:verticalSnap.snappedLengthToGuide];
}

@end

@implementation DECanvasSnapResult

+ (instancetype)snapResultWithAlignedRect:(CGRect)rect
                  manipulationConstraints:(DEManipulationConstraints)manipulationConstraints
                      allGuidesConsidered:(NSArray<DESnappingGuide *> *)allGuidesConsidered
                        guidesThatSnapped:(NSArray<DESnappingGuide *> *)guidesThatSnapped
                         snappedPositionX:(BOOL)snappedPositionX
                         snappedPositionY:(BOOL)snappedPositionY
                         snappedSizeWidth:(BOOL)snappedSizeWidth
                        snappedSizeHeight:(BOOL)snappedSizeHeight
                       snappedMinXToGuide:(nullable DESnappingGuide *)snappedMinXToGuide
                       snappedMinYToGuide:(nullable DESnappingGuide *)snappedMinYToGuide
                       snappedMidXToGuide:(nullable DESnappingGuide *)snappedMidXToGuide
                       snappedMidYToGuide:(nullable DESnappingGuide *)snappedMidYToGuide
                       snappedMaxXToGuide:(nullable DESnappingGuide *)snappedMaxXToGuide
                       snappedMaxYToGuide:(nullable DESnappingGuide *)snappedMaxYToGuide
                      snappedWidthToGuide:(nullable DESnappingGuide *)snappedWidthToGuide
                     snappedHeightToGuide:(nullable DESnappingGuide *)snappedHeightToGuide
{
  DECanvasSnapResult *snapResult = [[self alloc] init];
  if (!snapResult) {
    return nil;
  }

  snapResult->_alignedRect = rect;
  snapResult->_allGuidesConsidered = [allGuidesConsidered copy];
  snapResult->_guidesThatSnapped = [guidesThatSnapped copy];
  snapResult->_manipulationConstraints = manipulationConstraints;

  snapResult->_snappedPositionX = snappedPositionX;
  snapResult->_snappedPositionY = snappedPositionY;
  snapResult->_snappedSizeWidth = snappedSizeWidth;
  snapResult->_snappedSizeHeight = snappedSizeHeight;

  snapResult->_wasSnappingAttempted = YES;

  snapResult->_snappedMinXToGuide = snappedMinXToGuide;
  snapResult->_snappedMinYToGuide = snappedMinYToGuide;
  snapResult->_snappedMidXToGuide = snappedMidXToGuide;
  snapResult->_snappedMidYToGuide = snappedMidYToGuide;
  snapResult->_snappedMaxXToGuide = snappedMaxXToGuide;
  snapResult->_snappedMaxYToGuide = snappedMaxYToGuide;
  snapResult->_snappedWidthToGuide = snappedWidthToGuide;
  snapResult->_snappedHeightToGuide = snappedHeightToGuide;

  return snapResult;
}

+ (instancetype)nullSnapResultWithManipulationConstraints:(DEManipulationConstraints)manipulationConstraints
                                      allGuidesConsidered:(NSArray<DESnappingGuide *> *)allGuidesConsidered
{
  DECanvasSnapResult *snapResult = [self snapResultWithAlignedRect:CGRectZero
                                           manipulationConstraints:manipulationConstraints
                                               allGuidesConsidered:allGuidesConsidered
                                                 guidesThatSnapped:@[]
                                                  snappedPositionX:NO
                                                  snappedPositionY:NO
                                                  snappedSizeWidth:NO
                                                 snappedSizeHeight:NO
                                                snappedMinXToGuide:nil
                                                snappedMinYToGuide:nil
                                                snappedMidXToGuide:nil
                                                snappedMidYToGuide:nil
                                                snappedMaxXToGuide:nil
                                                snappedMaxYToGuide:nil
                                               snappedWidthToGuide:nil
                                              snappedHeightToGuide:nil];
  snapResult->_wasSnappingAttempted = NO;
  return snapResult;
}

@end
