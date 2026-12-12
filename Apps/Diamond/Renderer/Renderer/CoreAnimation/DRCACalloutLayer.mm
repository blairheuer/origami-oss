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

#import "DRCACalloutLayer.h"

#if TARGET_OS_IPHONE
#import <UIKit/UIKit.h>
#endif

#import <Common/DRColor+MainColorSpace.h>
#import <Renderer/DREditingLayerInfo.h>

namespace palette {
NS_INLINE CGColorRef calloutColorForType(DRCalloutType type)
{
  switch (type) {
    case DRCalloutTypeLoop:
      return [DRColor colorWithMainColorSpaceRed:102. / 255 green:182. / 255 blue:46. / 255 alpha:1.0].CGColor;
    case DRCalloutTypeSelection:
    default:
      return [DRColor colorWithMainColorSpaceRed:69. / 255 green:148. / 255 blue:222. / 255 alpha:1.0].CGColor;
  }
}
};

@implementation DRCACalloutLayer

+ (instancetype)layerWithIdentifier:(DRIdentifier)identifier
                   editingLayerInfo:(DREditingLayerInfo *)layerInfo
                               type:(DRCalloutType)type
                       calloutWidth:(CGFloat)calloutWidth
                  transformFromRoot:(CATransform3D)transformFromRoot
{
  DRCACalloutLayer *layer = [[self alloc] init];
  if (!layer) {
    return nil;
  }

  layer.borderColor = palette::calloutColorForType(type);
  layer.borderWidth = calloutWidth;
  layer.dr_patchIndexPath = diamond::engine::PatchIndexPath(identifier, 0);

  CATransform3D t = transformFromRoot;

  CGRect bounds = layerInfo.boundingRectInRoot;
  CGPoint center = {CGRectGetMidX(bounds), CGRectGetMidY(bounds)};
  CGSize normalizedSize = (CGSize) {
    layerInfo.untransformedBoundingRectInRoot.size.width * t.m11,
    layerInfo.untransformedBoundingRectInRoot.size.height * t.m22,
  };

  layer.frame = (CGRect) {(CGPoint) {center.x - (normalizedSize.width / 2), center.y - (normalizedSize.height / 2)},
                          normalizedSize};
  layer.transform = CATransform3DMakeRotation(atan2(t.m12, t.m11), 0, 0, 1);

  return layer;
}

@end
