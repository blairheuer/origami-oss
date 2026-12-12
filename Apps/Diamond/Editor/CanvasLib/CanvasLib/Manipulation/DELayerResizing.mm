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

#import "DELayerResizing.h"

#import <vector>

#import <EditorLib/DELayout.h>
#import <Model/DEValueType.h>
#import <Utils/CGGeometry+DAdditions.h>

#import "DELayerHandle.h"

struct DERotatedRectInfo {
  CGPoint p1 = CGPointZero;
  CGPoint p2 = CGPointZero;
  CGPoint p3 = CGPointZero;
  CGPoint p4 = CGPointZero;

  CGPoint referencePoint = CGPointZero;
};

typedef NS_ENUM(NSUInteger, DEAspectAxis) {
  DEAspectAxisHorizontal,
  DEAspectAxisVertical,
};

@implementation DELayerResizing

+ (CGRectAndDELayerHandleTuple)rectForResizingBoundingRect:(CGRect)initialBoundingRect
                                            draggingHandle:(DELayerHandle)handle
                                                        to:(CGPoint)translation
                                            maintainAspect:(BOOL)maintainAspect
                                              mirrorResize:(BOOL)mirrorResize
                                                  rotation:(DEFloatVec3)rotation
                                                     pivot:(CGPoint)pivot
                                                     scale:(CGVector)scale
                                                 zoomScale:(CGFloat)zoomScale
{
  // Basic algorithm
  // - Rotate the bounding rect to be in the correct coordinate space
  // - Find an anchor point on that rect (opposite point from drag gesture)
  // - Perform the drag, causing the bounding box to be adjusted
  // - Rerotate and find the adjusted reference point
  // - Offset all rotated points by the diff between our reference points (so the reference point never moves)
  // - Unrotate and calculate the new bounding box

  CGSize (^sizeDiffWithRotation)(CGSize, DEFloat) = ^(CGSize s, DEFloat r) {
    CGFloat invertedZoom = 1.f / zoomScale;
    return (CGSize) {(s.width * cos(r) + s.height * sin(r)) * invertedZoom,
                     (s.height * cos(r) - s.width * sin(r)) * invertedZoom};
  };

  BOOL resizingFromZero = CGSizeEqualToSize(initialBoundingRect.size, CGSizeZero);
  if (resizingFromZero) {
    // This doesn't work properly with a {0,0} sized initial bounding rect so treat it as {1,1}
    initialBoundingRect.size = CGSizeMake(1, 1);
  }
  CGRect boundingRect = initialBoundingRect;

  CGFloat rotationRadians = rotation.z / 180. * M_PI;
  CGSize sizeOffset = sizeDiffWithRotation({translation.x, translation.y}, -rotationRadians);

  // Remove the scale from the rect based on our scale and pivot - this is
  // to help the gesture track 1:1 with the rect when it's scaled, but it
  // only seems to make sure we start at the right point, but we get off
  // because we're not factoring in scale's effect on the origin somehow.
  CGSize scaledSize = CGSizeMake(boundingRect.size.width / scale.dx, boundingRect.size.height / scale.dy);
  boundingRect.origin = (CGPoint) {
    boundingRect.origin.x + ((boundingRect.size.width - scaledSize.width) * pivot.x),
    boundingRect.origin.y + ((boundingRect.size.height - scaledSize.height) * pivot.y),
  };
  boundingRect.size = scaledSize;

  CGPoint dragOriginAnchor = layerHandleAnchorPoint(handle);
  CGPoint anchor = CGPointMake(1 - dragOriginAnchor.x, 1 - dragOriginAnchor.y);
  // If we are resizing with mirroring (option) and aspect ratio (shift) from a corner
  // then we want to anchor to the middle
  if (mirrorResize && maintainAspect && handleIsResizingCorner(handle)) {
    anchor = CGPointMake(0.5, 0.5);
  }

  // Keep some info about our rect in real/rotated points along with a reference point
  CGPoint pivotPoint = findPointOnRect(boundingRect, pivot);
  DERotatedRectInfo beforeInfo =
    getRotatedRectInfo(boundingRect, pivotPoint, anchor, rotationRadians, NO, CGSizeZero, DELayerHandleAny);

  // Calculate where our mouse position should be
  CGPoint originPoint = findPointOnRect(boundingRect, dragOriginAnchor);
  CGPoint dragPosition = CGPointMake(originPoint.x + sizeOffset.width, originPoint.y - sizeOffset.height);

  // If option is held we want to mirror whatever resizing we perform to the other edge of our bounding rect
  // E.g if we shrink the left edge by 20 points then the right edge should also shrink by 20 points.
  CGSize mirrorOffset = CGSizeZero;
  if (mirrorResize) {
    mirrorOffset = sizeOffset;
  }

  BOOL widthNegated = NO;
  BOOL heightNegated = NO;

  // Horizontal Gesture Handling
  if (handleIsResizingLeft(handle)) {
    boundingRect.size.width = (CGRectGetMaxX(boundingRect) - dragPosition.x) - mirrorOffset.width;
    boundingRect.origin.x = dragPosition.x;
  } else if (handleIsResizingRight(handle)) {
    boundingRect.size.width = (dragPosition.x - boundingRect.origin.x) + mirrorOffset.width;
  }

  // Vertical Gesture Handling
  if (handleIsResizingTop(handle)) {
    boundingRect.size.height = (CGRectGetMaxY(boundingRect) - dragPosition.y) + mirrorOffset.height;
    boundingRect.origin.y = dragPosition.y;
  } else if (handleIsResizingBottom(handle)) {
    boundingRect.size.height = (dragPosition.y - boundingRect.origin.y) - mirrorOffset.height;
  }

  // If our width is negative then make it positive again
  if (boundingRect.size.width < 0) {
    boundingRect.size.width = -boundingRect.size.width;
    boundingRect.origin.x -= boundingRect.size.width;

    // At this point we need to flip the x of our anchor point
    anchor.x = 1 - anchor.x;
    widthNegated = YES;
  }

  // If our height is negative then make it positive again
  if (boundingRect.size.height < 0) {
    boundingRect.size.height = -boundingRect.size.height;
    boundingRect.origin.y -= boundingRect.size.height;

    // At this point we need to flip the y of our anchor point
    anchor.y = 1 - anchor.y;
    heightNegated = YES;
  }

  // Work out if we need to flip what side we're dragging/snapping from
  DELayerHandle snapHandle;
  if (!widthNegated && !heightNegated) {
    snapHandle = handle;
  } else if (widthNegated && !heightNegated) {
    snapHandle = layerHandleOppositeHandleHorizontally(handle);
  } else if (heightNegated && !widthNegated) {
    snapHandle = layerHandleOppositeHandleVertically(handle);
  } else {
    // Negated both ways
    snapHandle = layerHandleOppositeHandleVertically(layerHandleOppositeHandleHorizontally(handle));
  }

  // Aspect ratio calculations
  if (maintainAspect) {
    // Work out an aspect ratio aware size offset
    CGFloat widthRatio = aspectForAxis(DEAspectAxisHorizontal, boundingRect, initialBoundingRect);
    CGFloat heightRatio = aspectForAxis(DEAspectAxisVertical, boundingRect, initialBoundingRect);

    // We want to choose which axis ratio to pick based on what handle the person is dragging from
    if (handle == DELayerHandleTopCenter || handle == DELayerHandleBottomCenter) {
      boundingRect.size.width = boundingRect.size.width * heightRatio;
    } else if (handle == DELayerHandleMidLeft || handle == DELayerHandleMidRight) {
      boundingRect.size.height = boundingRect.size.height * widthRatio;
    } else {
      CGFloat aspectRatio = MIN(widthRatio, heightRatio);
      boundingRect.size = {initialBoundingRect.size.width * aspectRatio, initialBoundingRect.size.height * aspectRatio};
      // We don't need to adjust for this anymore in this case as we're anchoring to the center
      mirrorResize = NO;
    }
  }

  pivotPoint = findPointOnRect(boundingRect, pivot);
  DERotatedRectInfo afterInfo =
    getRotatedRectInfo(boundingRect, pivotPoint, anchor, rotationRadians, mirrorResize, sizeOffset, handle);

  // See how much our reference point has changed in real space
  CGPoint referenceOffset = beforeInfo.referencePoint - afterInfo.referencePoint;

  // Offset all the rotated points by that amount, then rotate back and extrapolate our final bounding rect
  DERotatedRectInfo info = offsetRectInfo(afterInfo, referenceOffset);

  // Rotate back and extrapolate
  info = rotateRectInfo(info, -rotationRadians, pivotPoint);

  boundingRect.origin.y += referenceOffset.y;
  boundingRect.origin.x += referenceOffset.x;

  // We're done!
  return CGRectAndDELayerHandleTuple {boundingRect, snapHandle};
}

#pragma mark - Handle helpers

static BOOL handleIsResizingLeft(DELayerHandle handle)
{
  return (handle == DELayerHandleTopLeft || handle == DELayerHandleMidLeft || handle == DELayerHandleBottomLeft);
}

static BOOL handleIsResizingRight(DELayerHandle handle)
{
  return (handle == DELayerHandleTopRight || handle == DELayerHandleMidRight || handle == DELayerHandleBottomRight);
}

static BOOL handleIsResizingTop(DELayerHandle handle)
{
  return (handle == DELayerHandleTopLeft || handle == DELayerHandleTopCenter || handle == DELayerHandleTopRight);
}

static BOOL handleIsResizingBottom(DELayerHandle handle)
{
  return (handle == DELayerHandleBottomLeft || handle == DELayerHandleBottomCenter ||
          handle == DELayerHandleBottomRight);
}

static BOOL handleIsResizingCorner(DELayerHandle handle)
{
  return (handle == DELayerHandleBottomLeft || handle == DELayerHandleTopLeft || handle == DELayerHandleBottomRight ||
          handle == DELayerHandleTopRight);
}

#pragma mark - Trig helpers

static DERotatedRectInfo offsetRectInfo(DERotatedRectInfo info, CGPoint diff)
{
  info.p1 = info.p1 - diff;
  info.p2 = info.p2 - diff;
  info.p3 = info.p3 - diff;
  info.p4 = info.p4 - diff;
  info.referencePoint = info.referencePoint - diff;
  return info;
}

static DERotatedRectInfo rotateRectInfo(DERotatedRectInfo info, CGFloat rotation, CGPoint pivotPoint)
{
  info.p1 = CGPointRotate(info.p1, pivotPoint, rotation);
  info.p2 = CGPointRotate(info.p2, pivotPoint, rotation);
  info.p3 = CGPointRotate(info.p3, pivotPoint, rotation);
  info.p4 = CGPointRotate(info.p4, pivotPoint, rotation);
  info.referencePoint = CGPointRotate(info.referencePoint, pivotPoint, rotation);
  return info;
}

static DERotatedRectInfo getRotatedRectInfo(CGRect rect,
                                            CGPoint pivotPoint,
                                            CGPoint anchor,
                                            CGFloat rotation,
                                            BOOL mirror,
                                            CGSize sizeOffset,
                                            DELayerHandle handle)
{
  std::vector<CGPoint> points = {{CGRectGetMinX(rect), CGRectGetMinY(rect)},
                                 {CGRectGetMaxX(rect), CGRectGetMinY(rect)},
                                 {CGRectGetMaxX(rect), CGRectGetMaxY(rect)},
                                 {CGRectGetMinX(rect), CGRectGetMaxY(rect)},
                                 findPointOnRect(rect, anchor)};

  if (mirror) {
    points.back() = {
      points.back().x + sizeOffset.width * (handleIsResizingLeft(handle) || handleIsResizingRight(handle)),
      points.back().y - sizeOffset.height * (handleIsResizingTop(handle) || handleIsResizingBottom(handle))};
  }

  // Rotate all our points
  std::transform(
    points.begin(), points.end(), points.begin(), [&](CGPoint p) { return CGPointRotate(p, pivotPoint, rotation); });

  return {
    .p1 = points[0],
    .p2 = points[1],
    .p3 = points[2],
    .p4 = points[3],
    .referencePoint = points.back(),
  };
}

static CGPoint findPointOnRect(CGRect rect, CGPoint anchor)
{
  return (CGPoint) {rect.origin.x + (rect.size.width * anchor.x), rect.origin.y + (rect.size.height * anchor.y)};
}

static CGFloat aspectForAxis(DEAspectAxis a, CGRect boundingRect, CGRect initialRect)
{
  BOOL hz = a == DEAspectAxisHorizontal;
  CGFloat rectSize = hz ? boundingRect.size.width : boundingRect.size.height;
  CGFloat initialSize = hz ? initialRect.size.width : initialRect.size.height;

  if (initialSize == 0) {
    // Don't divide by zero but maintain aspect so that we make a square bounding rect
    return 1.f;
  }
  return rectSize / initialSize;
}

@end
