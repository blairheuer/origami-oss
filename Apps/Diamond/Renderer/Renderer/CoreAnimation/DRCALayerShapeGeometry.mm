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

#import "DRCALayerShapeGeometry.h"

#import <CornerGeometryObjcSwift/CornerGeometryObjcSwift-Swift.h>
#import <DEReportObjC/DEReportObjC.h>
#import <EngineTypeAdapter/CGPathFromPath.h>
#import <RendererBase/DRShapePaths.h>
#import <diamond/foundation/ShapePaths.h>

NS_ASSUME_NONNULL_BEGIN

@implementation DRCALayerShapeGeometry

+ (CGFloat)constrainedCornerRadiusForLayer:(CALayer<DRCALayerStorageProtocol> *)layer
                               renderLayer:(const diamond::engine::RenderLayer &)renderLayer
{
  const diamond::engine::Float radius = renderLayer.radius();
  const diamond::engine::Size layerBoundsSize =
    diamond::engine::deSizeMake(layer.bounds.size.width, layer.bounds.size.height);

  CGFloat minRadius = CGFLOAT_MIN;
  if (auto stroke = renderLayer.stroke) {
    if (diamond::engine::BorderPosition::Inside == renderLayer.stroke->borderPosition) {
      minRadius = static_cast<CGFloat>(stroke->strokeWidth) / 2.;
    }
  }

  return diamond::engine::ConstrainedCornerRadius(layerBoundsSize, radius, minRadius);
}

+ (NSUInteger)maskedCornerRadiusForCornerRadius:(const diamond::engine::FloatVec4 &)cornerRadius
{
  NSUInteger cornerMask = 0;
  if (cornerRadius.x > 0.0) {
    cornerMask |= kCALayerMinXMinYCorner;
  }
  if (cornerRadius.y > 0.0) {
    cornerMask |= kCALayerMaxXMinYCorner;
  }
  if (cornerRadius.z > 0.0) {
    cornerMask |= kCALayerMinXMaxYCorner;
  }
  if (cornerRadius.w > 0.0) {
    cornerMask |= kCALayerMaxXMaxYCorner;
  }
  return cornerMask;
}

+ (CGPathRef _Nullable)updatedPathForLayer:(CALayer<DRCALayerStorageProtocol> *)layer
                               renderLayer:(const diamond::engine::RenderLayer &)renderLayer
                                      rect:(const CGRect &)rect
                                    radius:(const diamond::engine::FloatVec4 &)radius
                                adjustment:(CGFloat)adjustment
                             minimumRadius:(CGFloat)minimumRadius
{
  BOOL pathNeedsUpdate = YES;

  if (layer.dr_shapePathKey) {
    switch (renderLayer.standardShape) {
      case diamond::engine::StandardShape::ELLIPSE:
        pathNeedsUpdate = ![layer.dr_shapePathKey isEqualToEllipseForRect:rect adjustment:adjustment];
        break;

      default:
      case diamond::engine::StandardShape::RECTANGLE:
        pathNeedsUpdate = ![layer.dr_shapePathKey isEqualToRectangleForRect:rect
                                                                     radius:radius
                                                              smoothCorners:renderLayer.hasContinuousCorners()
                                                                 adjustment:adjustment];
        break;
    }
  }

  if (!pathNeedsUpdate) {
    return NULL;
  }

  CGPathRef path;
  const auto rectangle =
    diamond::engine::deRectangleMake(rect.origin.x, rect.origin.y, rect.size.width, rect.size.height);
  switch (renderLayer.standardShape) {
    case diamond::engine::StandardShape::ELLIPSE: {
      auto enginePath = diamond::engine::ShapePathForEllipse(rectangle, adjustment);
      path = diamond::renderer::CGPathFromPath(enginePath);
      layer.dr_shapePathKey = [DRShapePathKey newWithEllipseForRect:rect adjustment:adjustment];
      break;
    }
    case diamond::engine::StandardShape::RECTANGLE: {
      if (renderLayer.hasContinuousCorners()) {
        const auto adjustedRect = diamond::engine::adjustRect(rectangle, adjustment);
        const auto adjustedRadius = [&](diamond::engine::Float component) {
          if (component <= 0) {
            return CGFloat {0};
          }
          return static_cast<CGFloat>(
            diamond::engine::ConstrainedCornerRadius(adjustedRect.size(), component - adjustment, minimumRadius));
        };
        const CGRect bounds =
          CGRectMake(adjustedRect.xPos(), adjustedRect.yPos(), adjustedRect.width(), adjustedRect.height());
        path = CGPathCreateCopy([DRContinuousCornerPath pathInRect:bounds
                                                           topLeft:adjustedRadius(radius.x)
                                                          topRight:adjustedRadius(radius.y)
                                                        bottomLeft:adjustedRadius(radius.z)
                                                       bottomRight:adjustedRadius(radius.w)]);
      } else {
        auto enginePath = diamond::engine::ShapePathForRectangle(
          rectangle, {radius.x, radius.y, radius.z, radius.w}, 0, adjustment, minimumRadius);
        path = diamond::renderer::CGPathFromPath(enginePath);
      }
      layer.dr_shapePathKey = [DRShapePathKey newWithRectangleForRect:rect
                                                               radius:radius
                                                        smoothCorners:renderLayer.hasContinuousCorners()
                                                           adjustment:adjustment];
      break;
    }
    default:
      DE_SWITCH_UNEXPECTED_VALUE_REPORT(diamond::engine::StandardShape, renderLayer.standardShape);
      break;
  }

  return path;
}

+ (void)clearCornerRadiusMaskLayerForLayer:(CALayer<DRCALayerStorageProtocol> *)layer
{
  DRCAShapeLayer *cornerRadiusMaskLayer = layer.dr_cornerRadiusMaskLayer;
  if (cornerRadiusMaskLayer != nil) {
    layer.dr_cornerRadiusMaskLayer = nil;
    layer.mask = nil;
  }
}

@end

NS_ASSUME_NONNULL_END
