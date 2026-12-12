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

#import "DEGuidesView.h"

#import <EditorLib/DEStyle.h>
#import <Utils/DSetterDefines.h>
#import <ViewUtils/DELayerUtils.h>

@implementation DEGuidesView {
  BOOL _needsRecreateGuides;
  NSArray *_guideLayers;
  CGAffineTransform _coordinateTransform;
}

- (instancetype)initWithFrame:(NSRect)frame
{
  self = [super initWithFrame:frame];
  if (!self) {
    return nil;
  }

  self.userInteractionEnabled = NO;

  return self;
}

- (CGPoint)convertPointFromSimulatedScreen:(CGPoint)p
{
  return CGPointApplyAffineTransform(p, _coordinateTransform);
}

- (void)recreateGuides
{
  [_guideLayers makeObjectsPerformSelector:@selector(removeFromSuperlayer)];

  NSMutableArray<CALayer *> *const guides = [NSMutableArray array];
  for (__kindof DESnappingGuide *const guide in _guides) {
    const BOOL horiz = guide.axis == DECanvasGuideAxisHorizontal;
    if ([guide isKindOfClass:[DEEdgeSnappingGuide class]]) {
      DEEdgeSnappingGuide *const edgeSnappingGuide = guide;
      const CGPoint p = horiz ? (CGPoint) {.x = edgeSnappingGuide.coordinateToSnapTo}
                              : (CGPoint) {.y = edgeSnappingGuide.coordinateToSnapTo};
      CALayer *const vo = [self _guideViewWithAxis:edgeSnappingGuide.axis atPoint:p];

      [self.layer addSublayer:vo];
      [guides addObject:vo];
    } else {
      DEDimensionSnappingGuide *const dimensionGuide = guide;

      const CGPoint p =
        horiz ? (CGPoint) {.x = dimensionGuide.minCoordinate} : (CGPoint) {.y = dimensionGuide.minCoordinate};
      CALayer *const minGuide = [self _guideViewWithAxis:dimensionGuide.axis atPoint:p];
      [self.layer addSublayer:minGuide];
      [guides addObject:minGuide];

      const CGPoint p2 =
        horiz ? (CGPoint) {.x = dimensionGuide.maxCoordinate} : (CGPoint) {.y = dimensionGuide.maxCoordinate};
      CALayer *const maxGuide = [self _guideViewWithAxis:dimensionGuide.axis atPoint:p2];
      [self.layer addSublayer:maxGuide];
      [guides addObject:maxGuide];
    }
  }

  _guideLayers = [guides copy];
}

- (CALayer *)_guideViewWithAxis:(DECanvasGuideAxis)axis atPoint:(CGPoint)p
{
  const BOOL horiz = axis == DECanvasGuideAxisHorizontal;

  const CGPoint pt = [self convertPointFromSimulatedScreen:p];

  const CGFloat hugeNum = 50000;
  const CGFloat guideWidth = 1;
  CALayer *const vo = [CALayer layer];
  [vo de_disableActions];
  vo.backgroundColor = [NSColor fbeCanvasGuideColor].CGColor;
  vo.position = pt;
  vo.bounds = horiz ? (CGRect) {.size.height = hugeNum, .size.width = guideWidth}
                    : (CGRect) {.size.height = guideWidth, .size.width = hugeNum};
  return vo;
}

- (void)setCoordinateTransform:(CGAffineTransform)coordinateTransform
{
  if (CGAffineTransformEqualToTransform(_coordinateTransform, coordinateTransform)) {
    return;
  }

  _coordinateTransform = coordinateTransform;

  _needsRecreateGuides = YES;
  [self setNeedsLayout];
}

- (void)setGuides:(NSArray<DESnappingGuide *> *)guides
{
  DSetterReturnIfEqualPointers_DOES_NOT_CHECK_OBJECT_EQUALITY_AND_SHOULD_RARELY_BE_USED(_guides, guides);

  _guides = [guides copy];

  _needsRecreateGuides = YES;
  [self setNeedsLayout];
}

- (void)layout
{
  if (_needsRecreateGuides) {
    [self recreateGuides];
    _needsRecreateGuides = NO;
  }
}

@end
