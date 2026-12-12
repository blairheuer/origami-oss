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

#import "DRCALayerCornerRadiusApplier.h"

#import "DRCALayer.h"
#import "DRCALayerShapeGeometry.h"

NS_ASSUME_NONNULL_BEGIN

@implementation DRCALayerCornerRadiusApplier

+ (void)clearCornerRadiusForLayer:(CALayer<DRCALayerStorageProtocol> *)layer
{
  [DRCALayerShapeGeometry clearCornerRadiusMaskLayerForLayer:layer];
  layer.cornerRadius = 0;
  layer.maskedCorners = 0;
}

+ (void)applyCornerRadiusToLayer:(CALayer<DRCALayerStorageProtocol> *)layer
                     renderLayer:(const diamond::engine::RenderLayer &)renderLayer
                        hostPlan:(const DRCARenderLayerHostPlan &)hostPlan
                     frameNumber:(diamond::engine::FrameNumber)frameNumber
{
  layer.cornerCurve = renderLayer.hasContinuousCorners() ? kCACornerCurveContinuous : kCACornerCurveCircular;

  if (!hostPlan.hasCornerRadius()) {
    [self clearCornerRadiusForLayer:layer];
    return;
  }

  if (hostPlan.usesShapeGeometryCornerRadius()) {
    return;
  }

  if (hostPlan.usesNativeCornerRadius()) {
    [DRCALayerShapeGeometry clearCornerRadiusMaskLayerForLayer:layer];
    layer.cornerRadius = [DRCALayerShapeGeometry constrainedCornerRadiusForLayer:layer renderLayer:renderLayer];
    layer.maskedCorners =
      static_cast<CACornerMask>([DRCALayerShapeGeometry maskedCornerRadiusForCornerRadius:renderLayer.cornerRadius]);
    return;
  }

  DRCAShapeLayer<DRCALayerStorageProtocol> *cornerRadiusMaskLayer = layer.dr_cornerRadiusMaskLayer;
  if (cornerRadiusMaskLayer == nil) {
    cornerRadiusMaskLayer = [[DRCAShapeLayer alloc] init];
  }
  layer.cornerRadius = 0;
  layer.maskedCorners = 0;

  CGRect bounds = layer.bounds;
  CGPathRef updatedPath = [DRCALayerShapeGeometry updatedPathForLayer:cornerRadiusMaskLayer
                                                          renderLayer:renderLayer
                                                                 rect:bounds
                                                               radius:renderLayer.cornerRadius
                                                           adjustment:0
                                                        minimumRadius:CGFLOAT_MIN];
  if (updatedPath == NULL) {
    return;
  }

  cornerRadiusMaskLayer.frame = bounds;
  cornerRadiusMaskLayer.path = updatedPath;
  CGPathRelease(updatedPath);

  cornerRadiusMaskLayer.dr_patchIndexPath = renderLayer.layerPath;
  cornerRadiusMaskLayer.dr_lastChangeFrameNumber = frameNumber;
  cornerRadiusMaskLayer.dr_renderLayerInfo = layer.dr_renderLayerInfo;
  cornerRadiusMaskLayer.masksToBounds = YES;

  layer.dr_cornerRadiusMaskLayer = cornerRadiusMaskLayer;
  layer.mask = cornerRadiusMaskLayer;
}

@end

NS_ASSUME_NONNULL_END
