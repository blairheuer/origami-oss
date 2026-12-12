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

#import "DESmartGroupingWithLayout.h"

#import <cmath>
#import <numeric>
#import <set>
#import <tuple>
#import <vector>

#import <DEReportObjC/DEReportObjC.h>
#import <EditorLib/DELayout.h>
#import <Model/DEIdentifier.h>
#import <Utils/NSArray+DAdditions.h>
#import <diamond/utils/math.h>

NS_ASSUME_NONNULL_BEGIN

static const CGFloat maxPadding = 30;

typedef NS_ENUM(NSUInteger, DESmartGroupVerticalAlignment) {
  DESmartGroupVerticalAlignmentTop = 0,
  DESmartGroupVerticalAlignmentCenter,
  DESmartGroupVerticalAlignmentBottom,
};

typedef NS_ENUM(NSUInteger, DESmartGroupHorizontalAlignment) {
  DESmartGroupHorizontalAlignmentLeft = 0,
  DESmartGroupHorizontalAlignmentCenter,
  DESmartGroupHorizontalAlignmentRight,
};

@implementation DESmartGroupingWithLayout

#pragma mark - Utils

static CGPoint _calculatePositionOfLayer(DEVisualLayoutLayer __kindof *layer, const CGSize &containerSize)
{
  auto positionLambda = [](CGFloat c, CGFloat a, CGFloat pS, CGFloat lS) { return c + (a * (pS - lS)); };

  return {
    positionLambda(layer.origin.x, layer.anchor.x, containerSize.width, layer.size.width.value),
    positionLambda(layer.origin.y, layer.anchor.y, containerSize.height, layer.size.height.value),
  };
}

static CGRect _boundingRectFromLayers(NSArray<DEVisualLayoutLayer __kindof *> *layers, const CGSize &containerSize)
{
  CGRect unionRect = CGRectZero;
  for (NSUInteger i = 0; i < layers.count; i++) {
    DEVisualLayoutLayer *layer = layers[i];
    CGPoint pos = _calculatePositionOfLayer(layer, containerSize);
    CGRect childRect = CGRectMake(pos.x, pos.y, layer.size.width.value, layer.size.height.value);
    if (i == 0) {
      unionRect = childRect;
    } else {
      unionRect = CGRectUnion(unionRect, childRect);
    }
  }
  return unionRect;
}

static std::vector<CGRect> _smartGroupingFramesFromChildren(NSArray<DEVisualLayoutLayer __kindof *> *children,
                                                            const CGPoint &offset,
                                                            const CGSize &containerSize)
{
  std::vector<CGRect> frames;
  for (DEVisualLayoutLayer *child in children) {
    CGPoint pos = _calculatePositionOfLayer(child, containerSize);
    CGRect rect = CGRectMake(pos.x - offset.x, pos.y - offset.y, child.size.width.value, child.size.height.value);
    frames.push_back(rect);
  }
  return frames;
}

static CGFloat _range(const std::vector<CGRect> &v,
                      std::function<CGFloat(CGRect)> propFn,
                      const std::optional<CGFloat> extraValue = std::nullopt)
{
  DECReportMustFixIfTrue(v.empty(), @"Vector frames should not be empty at this point.");
  DECReportMustFixIfFalse(propFn, @"Lambda should be provided for this function");

  if (v.empty() || !propFn) {
    return 0.;
  }

  auto result =
    std::minmax_element(v.begin(), v.end(), [propFn](CGRect s1, CGRect s2) { return propFn(s1) < propFn(s2); });

  CGRect rMin = CGRect(*result.first);
  CGRect rMax = CGRect(*result.second);
  CGFloat min = propFn(rMin);
  CGFloat max = propFn(rMax);
  if (extraValue.has_value()) {
    min = std::min(extraValue.value(), min);
    max = std::max(extraValue.value(), max);
  }
  return max - min;
}

#pragma mark - Direction Utils

static DEContainerDirection _directionFromFrames(const std::vector<CGRect> &frames)
{
  if (frames.empty()) {
    DECReportMustFix(@"Vector frames should not be empty at this point.");
    return DEContainerDirectionVertical;
  }

  CGFloat microX = std::min({_range(frames, [](CGRect f) -> CGFloat { return CGRectGetMinX(f); }),
                             _range(frames, [](CGRect f) -> CGFloat { return CGRectGetMidX(f); }),
                             _range(frames, [](CGRect f) -> CGFloat { return CGRectGetMaxX(f); })});

  CGFloat microY = std::min({_range(frames, [](CGRect f) -> CGFloat { return CGRectGetMinY(f); }),
                             _range(frames, [](CGRect f) -> CGFloat { return CGRectGetMidY(f); }),
                             _range(frames, [](CGRect f) -> CGFloat { return CGRectGetMaxY(f); })});
  return (microX > microY) ? DEContainerDirectionHorizontal : DEContainerDirectionVertical;
}

#pragma mark - Reorder  Utils

static NSArray<DEVisualLayoutLayer __kindof *> *_reorderLayersOnProperty(
  NSArray<DEVisualLayoutLayer __kindof *> *children, std::function<CGFloat(CGRect)> propFn, const CGSize &containerSize)
{
  return
    [children sortedArrayUsingComparator:^NSComparisonResult(DEVisualLayoutLayer *obj1, DEVisualLayoutLayer *obj2) {
      CGPoint pos1 = _calculatePositionOfLayer(obj1, containerSize);
      CGPoint pos2 = _calculatePositionOfLayer(obj2, containerSize);
      CGRect obj1Rect = CGRectMake(pos1.x, pos1.y, obj1.size.width.value, obj1.size.height.value);
      CGRect obj2Rect = CGRectMake(pos2.x, pos2.y, obj2.size.width.value, obj2.size.height.value);

      if (propFn(obj1Rect) < propFn(obj2Rect)) {
        return NSOrderedAscending;
      } else if (propFn(obj1Rect) > propFn(obj2Rect)) {
        return NSOrderedDescending;
      }
      return NSOrderedSame;
    }];
}

// Frames that tie on `propFn` are ordered by descending `tieBreakFn`, so the spacing between consecutive frames is
// measured across rows (or columns), not between frames sharing one.
static void _sortFramesOnProperty(std::vector<CGRect> &frames,
                                  std::function<CGFloat(CGRect)> propFn,
                                  std::function<CGFloat(CGRect)> tieBreakFn)
{
  std::sort(frames.begin(), frames.end(), [propFn, tieBreakFn](const CGRect &r1, const CGRect &r2) -> bool {
    if (propFn(r1) != propFn(r2)) {
      return propFn(r1) < propFn(r2);
    }
    return tieBreakFn(r1) > tieBreakFn(r2);
  });
}

static NSArray<DEVisualLayoutLayer __kindof *> *
_reorderLayersAndFramesWithDirection(NSArray<DEVisualLayoutLayer __kindof *> *children,
                                     std::vector<CGRect> &frames,
                                     DEContainerDirection direction,
                                     const CGSize &containerSize)
{
  std::function<CGFloat(CGRect)> minX = [](CGRect f) -> CGFloat { return CGRectGetMinX(f); };
  std::function<CGFloat(CGRect)> minY = [](CGRect f) -> CGFloat { return CGRectGetMinY(f); };
  BOOL isHorizontal = direction == DEContainerDirectionHorizontal;
  std::function<CGFloat(CGRect)> propFn = isHorizontal ? minX : minY;
  std::function<CGFloat(CGRect)> tieBreakFn = isHorizontal ? minY : minX;
  _sortFramesOnProperty(frames, propFn, tieBreakFn);
  return _reorderLayersOnProperty(children, propFn, containerSize);
}

#pragma mark - Alignment Utils

static DEContainerAlignment
_visualLayoutAlignmentFromVerticalAndHorizontalAlignment(DESmartGroupHorizontalAlignment hAlignment,
                                                         DESmartGroupVerticalAlignment vAlignment)
{
  switch (hAlignment) {
    case DESmartGroupHorizontalAlignmentLeft: {
      switch (vAlignment) {
        case DESmartGroupVerticalAlignmentTop:
          return DEContainerAlignmentTopLeft;
        case DESmartGroupVerticalAlignmentCenter:
          return DEContainerAlignmentLeft;
        case DESmartGroupVerticalAlignmentBottom:
          return DEContainerAlignmentBottomLeft;
        default:
          DE_SWITCH_UNEXPECTED_VALUE_REPORT_AND_ABORT(DESmartGroupVerticalAlignment, vAlignment);
      }
      break;
    }
    case DESmartGroupHorizontalAlignmentCenter: {
      switch (vAlignment) {
        case DESmartGroupVerticalAlignmentTop:
          return DEContainerAlignmentTop;
        case DESmartGroupVerticalAlignmentCenter:
          return DEContainerAlignmentCenter;
        case DESmartGroupVerticalAlignmentBottom:
          return DEContainerAlignmentBottom;
        default:
          DE_SWITCH_UNEXPECTED_VALUE_REPORT_AND_ABORT(DESmartGroupVerticalAlignment, vAlignment);
      }
      break;
    }
    case DESmartGroupHorizontalAlignmentRight: {
      switch (vAlignment) {
        case DESmartGroupVerticalAlignmentTop:
          return DEContainerAlignmentTopRight;
        case DESmartGroupVerticalAlignmentCenter:
          return DEContainerAlignmentRight;
        case DESmartGroupVerticalAlignmentBottom:
          return DEContainerAlignmentBottomRight;
        default:
          DE_SWITCH_UNEXPECTED_VALUE_REPORT_AND_ABORT(DESmartGroupVerticalAlignment, vAlignment);
      }
      break;
    }
    default:
      DE_SWITCH_UNEXPECTED_VALUE_REPORT_AND_ABORT(DESmartGroupHorizontalAlignment, hAlignment);
  }
}

static DEContainerAlignment _alignmentFromFrames(const std::vector<CGRect> &frames, const CGSize &maxLayerSize)
{
  if (frames.empty()) {
    DECReportMustFix(@"Vector frames should not be empty at this point.");
    return DEContainerAlignmentTopLeft;
  }

  CGFloat rangeMinX = _range(frames, [](CGRect f) -> CGFloat { return CGRectGetMinX(f); }, 0);
  CGFloat rangeMinY = _range(frames, [](CGRect f) -> CGFloat { return CGRectGetMinY(f); }, 0);

  CGFloat rangeMidX = _range(frames, [](CGRect f) -> CGFloat { return CGRectGetMidX(f); }, maxLayerSize.width / 2.);
  CGFloat rangeMidY = _range(frames, [](CGRect f) -> CGFloat { return CGRectGetMidY(f); }, maxLayerSize.height / 2.);

  CGFloat rangeMaxX = _range(frames, [](CGRect f) -> CGFloat { return CGRectGetMaxX(f); }, maxLayerSize.width);
  CGFloat rangeMaxY = _range(frames, [](CGRect f) -> CGFloat { return CGRectGetMaxY(f); }, maxLayerSize.height);

  CGFloat minMidX = CGRectGetMidX(
    CGRect(*std::min_element(frames.begin(), frames.end(), [](const CGRect &r1, const CGRect &r2) -> bool {
      return CGRectGetMidX(r1) < CGRectGetMidX(r2);
    })));

  DESmartGroupHorizontalAlignment alignmentX = DESmartGroupHorizontalAlignmentLeft;
  DESmartGroupVerticalAlignment alignmentY = DESmartGroupVerticalAlignmentTop;

  if (rangeMinX < rangeMidX && rangeMinX < rangeMaxX) {
    alignmentX = DESmartGroupHorizontalAlignmentLeft;
  } else if (rangeMidX < rangeMinX && rangeMidX < rangeMaxX) {
    alignmentX = DESmartGroupHorizontalAlignmentCenter;
  } else if (minMidX > 0 && rangeMaxX < rangeMinX && rangeMaxX < rangeMidX) {
    alignmentX = DESmartGroupHorizontalAlignmentRight;
  }

  if (rangeMinY < rangeMidY && rangeMinY < rangeMaxY) {
    alignmentY = DESmartGroupVerticalAlignmentTop;
  } else if (rangeMidY < rangeMinY && rangeMidY < rangeMaxY) {
    alignmentY = DESmartGroupVerticalAlignmentCenter;
  } else if (rangeMaxY < rangeMinY && rangeMaxY < rangeMidY) {
    alignmentY = DESmartGroupVerticalAlignmentBottom;
  }

  return _visualLayoutAlignmentFromVerticalAndHorizontalAlignment(alignmentX, alignmentY);
}

#pragma mark - Spacing Utils

static DEVisualLayoutContainer *_updateContainerForSpacingWithFrames(DEVisualLayoutContainer *group,
                                                                     const std::vector<CGRect> &frames,
                                                                     const CGSize &size)
{
  std::multiset<CGFloat> spacingsX;
  std::multiset<CGFloat> spacingsY;

  for (NSUInteger i = 0; i < frames.size(); i++) {
    CGRect frame = frames[i];
    NSUInteger pos = i + 1;
    if (pos < frames.size()) {
      CGRect nextFrame = frames[pos];

      CGFloat preSpacingX = CGRectGetMinX(nextFrame) - CGRectGetMaxX(frame);
      if (preSpacingX > 0) {
        spacingsX.insert(preSpacingX);
      }

      CGFloat preSpacingY = CGRectGetMinY(nextFrame) - CGRectGetMaxY(frame);
      if (preSpacingY > 0) {
        spacingsY.insert(preSpacingY);
      }
    }
  }

  auto mode = [](const std::multiset<CGFloat> &spacings) -> CGFloat {
    NSUInteger count = 0;
    CGFloat value = 0;
    for (const CGFloat space : spacings) {
      NSUInteger c = spacings.count(space);
      if (c > count) {
        count = c;
        value = space;
      }
    }
    return value;
  };

  CGFloat modeSpacingX = mode(spacingsX);
  CGFloat modeSpacingY = mode(spacingsY);

  DESizeDimension dWidth = group.size.width;
  DESizeDimension dHeight = group.size.height;

  DESpacing horizontalSpacing = group.horizontalSpacing;
  DESpacing verticalSpacing = group.verticalSpacing;
  DEContainerDirection direction = group.direction;

  if (!diamond::math::FloatIsZero(modeSpacingX) && !diamond::math::FloatIsZero(modeSpacingY)) {
    horizontalSpacing = DESpacingMake(modeSpacingX);
    verticalSpacing = DESpacingMake(modeSpacingY);
    direction = DEContainerDirectionGrid;
    dWidth = DESizeDimensionMake(size.width);
  } else if (direction == DEContainerDirectionHorizontal && !spacingsX.empty()) {
    CGFloat hValue = std::floor(std::accumulate(spacingsX.begin(), spacingsX.end(), 0) / spacingsX.size());
    if (hValue > maxPadding && dWidth.type != DESizeDimensionTypeFixed) {
      horizontalSpacing = DESpacingBetween;
      dWidth = DESizeDimensionMake(size.width);
    } else {
      horizontalSpacing = DESpacingMake(hValue);
    }
  } else if (direction == DEContainerDirectionVertical && !spacingsY.empty()) {
    CGFloat vValue = std::floor(std::accumulate(spacingsY.begin(), spacingsY.end(), 0) / spacingsY.size());
    if (vValue > maxPadding && dHeight.type != DESizeDimensionTypeFixed) {
      verticalSpacing = DESpacingBetween;
      dHeight = DESizeDimensionMake(size.height);
    } else {
      verticalSpacing = DESpacingMake(vValue);
    }
  }
  return [[DEVisualLayoutContainer alloc] initWithIdentifier:group.identifier
                                                      origin:group.origin
                                                      anchor:group.anchor
                                                        size: {.width = dWidth, .height = dHeight}
                                                     margins:group.margins
                                               layoutEnabled:group.layoutEnabled
                                                    paddings:group.paddings
                                                   direction:direction
                                                   alignment:group.alignment
                                           horizontalSpacing:horizontalSpacing
                                             verticalSpacing:verticalSpacing
                                                    children:group.children];
}

#pragma mark - Padding Utils

static DEVisualLayoutContainer *_updateContainerForPadding(DEVisualLayoutContainer *group, const CGRect &unionRect)
{
  DEPaddings paddings = DEPaddingsZero;

  CGFloat w = group.size.width.value;
  CGFloat h = group.size.height.value;

  DESizeDimension dWidth = group.size.width;
  DESizeDimension dHeight = group.size.height;

  // Top, right, bottom, left paddings
  // Negative padding doesn't make sense so for now we clamp to positive numbers
  // TODO: In the future we may want to apply negative margins to layers that are partially outside the group bounds
  paddings = (DEPaddings) {std::fmaxf(0, unionRect.origin.y),
                           std::fmaxf(0, w - CGRectGetMaxX(unionRect)),
                           std::fmaxf(0, h - CGRectGetMaxY(unionRect)),
                           std::fmaxf(0, unionRect.origin.x)};

  if (paddings.top > maxPadding) {
    paddings.top = 0;
    if (paddings.bottom < maxPadding) {
      paddings.top = paddings.bottom;
    }
    dHeight = DESizeDimensionMake(h);
  }

  if (paddings.right > maxPadding) {
    paddings.right = 0;
    if (paddings.left < maxPadding) {
      paddings.right = paddings.left;
    }
    dWidth = DESizeDimensionMake(w);
  }

  if (paddings.bottom > maxPadding) {
    paddings.bottom = paddings.top;
    dHeight = DESizeDimensionMake(h);
  }
  if (paddings.left > maxPadding) {
    paddings.left = paddings.right;
    dWidth = DESizeDimensionMake(w);
  }

  // If we had a value other than a fixed size we shouldn't change it
  if (group.size.width.type != DESizeDimensionTypeFixed) {
    dWidth = group.size.width;
  }
  if (group.size.height.type != DESizeDimensionTypeFixed) {
    dHeight = group.size.height;
  }

  return [[DEVisualLayoutContainer alloc] initWithIdentifier:group.identifier
                                                      origin:group.origin
                                                      anchor:group.anchor
                                                        size: {.width = dWidth, .height = dHeight}
                                                     margins:group.margins
                                               layoutEnabled:group.layoutEnabled
                                                    paddings:paddings
                                                   direction:group.direction
                                                   alignment:group.alignment
                                           horizontalSpacing:group.horizontalSpacing
                                             verticalSpacing:group.verticalSpacing
                                                    children:group.children];
}

#pragma mark - Size Utils

static std::tuple<BOOL, BOOL> _anyChildrenHasGrowingSize(NSArray<DEVisualLayoutLayer __kindof *> *children)
{
  BOOL widthHasGrow = NO;
  BOOL heightHasGrow = NO;
  for (DEVisualLayoutLayer *layer in children) {
    if (layer.size.width.type == DESizeDimensionTypeGrow) {
      widthHasGrow = YES;
    }
    if (layer.size.height.type == DESizeDimensionTypeGrow) {
      heightHasGrow = YES;
    }

    // If we found that in both axis size is set to grow we don't need to look for more.
    if (widthHasGrow && heightHasGrow) {
      break;
    }
  }
  return std::tuple<BOOL, BOOL> {widthHasGrow, heightHasGrow};
}

#pragma mark - Smart Grouping Methods

+ (DEVisualLayoutContainer *)smartLayoutGroupingLayers:(NSArray<DEVisualLayoutLayer __kindof *> *)children
                                            parentSize:(CGSize)parentSize
{
  /*
   *  1. Calculate the bounding rect of all children
   *  2. Set the either vertical or horizontal direction
   *  3. Based on direction reorder the layers
   *  4. Calculate the alignment based on the widest and longest layer
   *  5. Update spacing
   *    5.1 Based on spacing set the new direction to grid if needed.
   *    5.2 Get the new size based on spacing
   *    5.2.1 If one of the children has Grow in its width or height apply that to the group
   */

  if (!children || children.count == 0) {
    DEReportMustFix(@"Cannot group an empty set of layers");
    return [[DEVisualLayoutContainer alloc] initWithIdentifier:DEIdentifierCreate()
                                                        origin:DEPositionZero
                                                        anchor:CGPointZero
                                                          size:DESizeMake(0, 0)
                                                       margins:DEMarginsZero
                                                 layoutEnabled:YES
                                                      paddings:DEPaddingsZero
                                                     direction:DEContainerDirectionVertical
                                                     alignment:DEContainerAlignmentTopLeft
                                             horizontalSpacing:DESpacingZero
                                               verticalSpacing:DESpacingZero
                                                      children:@[]];
  }

  CGRect unionRect = _boundingRectFromLayers(children, parentSize);
  CGPoint offset = unionRect.origin;
  unionRect = CGRectOffset(unionRect, -offset.x, -offset.y);

  std::vector<CGRect> frames = _smartGroupingFramesFromChildren(children, offset, parentSize);

  CGRect widestFrame = CGRect(*std::max_element(
    frames.begin(), frames.end(), [](CGRect &r1, CGRect &r2) -> bool { return r1.size.width < r2.size.width; }));

  CGRect longestFrame = CGRect(*std::max_element(
    frames.begin(), frames.end(), [](CGRect &r1, CGRect &r2) -> bool { return r1.size.height < r2.size.height; }));

  DEContainerDirection direction = _directionFromFrames(frames);
  NSArray<DEVisualLayoutLayer __kindof *> *sortedChildren =
    _reorderLayersAndFramesWithDirection(children, frames, direction, parentSize);

  DEContainerAlignment alignment = _alignmentFromFrames(frames, {widestFrame.size.width, longestFrame.size.height});

  BOOL widthNeedsGrow = NO;
  BOOL heightNeedsGrow = NO;
  std::tie(widthNeedsGrow, heightNeedsGrow) = _anyChildrenHasGrowingSize(children);
  DESize groupSize = DESizeMake(widthNeedsGrow ? DESizeDimensionTypeGrow : DESizeDimensionTypeAuto,
                                heightNeedsGrow ? DESizeDimensionTypeGrow : DESizeDimensionTypeAuto);

  auto group =
    [[DEVisualLayoutContainer alloc] initWithIdentifier:DEIdentifierCreate()
                                                 origin:DEPositionMake(unionRect.origin.x, unionRect.origin.y)
                                                 anchor:CGPointZero
                                                   size:groupSize
                                                margins:DEMarginsZero
                                          layoutEnabled:YES
                                               paddings:DEPaddingsZero
                                              direction:direction
                                              alignment:alignment
                                      horizontalSpacing:DESpacingZero
                                        verticalSpacing:DESpacingZero
                                               children:sortedChildren];

  group = _updateContainerForSpacingWithFrames(group, frames, unionRect.size);

  return group;
}

+ (DEVisualLayoutContainer *)smartLayoutOnGroup:(DEVisualLayoutContainer *)group
{
  // If the group doesn't contain any children, then just enable layout
  // and don't attempt to do any logic for smart grouping.
  if (!group.children || group.children.count == 0) {
    return [group containerByChangingLayoutEnabled:YES];
  }

  CGSize groupSize = {group.size.width.value, group.size.height.value};

  std::vector<CGRect> frames = _smartGroupingFramesFromChildren(group.children, CGPointZero, groupSize);

  CGRect unionRect = _boundingRectFromLayers(group.children, groupSize);

  DEContainerDirection direction = _directionFromFrames(frames);
  NSArray<DEVisualLayoutLayer __kindof *> *sortedChildren =
    _reorderLayersAndFramesWithDirection(group.children, frames, direction, groupSize);

  DEContainerAlignment alignment = _alignmentFromFrames(frames, groupSize);

  auto newGroup = [[DEVisualLayoutContainer alloc] initWithIdentifier:group.identifier
                                                               origin:group.origin
                                                               anchor:group.anchor
                                                                 size:group.size
                                                              margins:DEMarginsZero
                                                        layoutEnabled:YES
                                                             paddings:DEPaddingsZero
                                                            direction:direction
                                                            alignment:alignment
                                                    horizontalSpacing:DESpacingZero
                                                      verticalSpacing:DESpacingZero
                                                             children:sortedChildren];

  newGroup = _updateContainerForPadding(newGroup, unionRect);
  newGroup = _updateContainerForSpacingWithFrames(newGroup, frames, groupSize);

  return newGroup;
}

@end

NS_ASSUME_NONNULL_END
