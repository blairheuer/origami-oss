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

#import "DYContainer.h"

#import <TargetConditionals.h>

#import <DEReportObjC/DEReportObjC.h>
#import <Utils/DRunLoopObserver.h>
#import <Utils/DSetterDefines.h>

#import "DYEdgeInsets.h"
#import "DYNode+Internal.h"
#import "DYPosition.h"
#import "DYSize.h"
#import "DYSpacing.h"
#import "DYUtils.h"

NS_ASSUME_NONNULL_BEGIN

@implementation DYContainer {
  NSMutableArray<DYNode __kindof *> *_children;
  BOOL _needsLayout;
  BOOL _scheduledLayoutPass;
  BOOL _hasEverDoneLayout;
}

- (instancetype)initWithView:(id<DYViewProtocol>)view
{
  self = [super initWithView:view];
  if (!self) {
    return nil;
  }

  _children = [NSMutableArray array];
  _scheduledLayoutPass = NO;
  _needsLayout = NO;
  _hasEverDoneLayout = NO;

  _paddings = DYEdgeInsets.Zero;
  _horizontalSpacing = DYSpacing.Zero;
  _verticalSpacing = DYSpacing.Zero;

  _alignment = DYAlignmentTopLeft;
  _direction = DYContainerDirectionVertical;

  // Default size to auto instead of zero for a more reasonable default.
  self.size = [DYSize W:DYDimension.Auto H:DYDimension.Auto];

  return self;
}

+ (instancetype)newWithView:(id<DYViewProtocol>)view
{
  DYContainer *container = [[DYContainer alloc] initWithView:view];
  return container;
}

- (NSArray<DYNode __kindof *> *)children
{
  return [_children copy];
}

- (void)addChild:(DYNode __kindof *)child
{
  // Prevent adding a child twice.
  // a quick check if the parent is this one means it was already in its children.
  if (child.parent == self) {
    DEReportMustFix(@"Attempted to add DYNode to DYContainer that it is already in.");
    return;
  } else if (child.parent != nil) {
    DEReportMustFix(@"Attempted to add DYNode to DYContainer that is already in another DYContainer.");
    return;
  }

  [_children addObject:child];
  child.parent = self;

  [self.managedView addSubview:child.managedView];
  [self setNeedsLayout];
}

- (void)removeChild:(DYNode __kindof *)child
{
  // Prevent removing a child twice or from a different parent.
  if (child.parent != self) {
    DEReportMustFix(@"Attempted to remove DYNode from DYContainer of which it is not a child.");
    return;
  }

  [_children removeObject:child];
  child.parent = nil;

  [child.managedView removeFromSuperview];
  [self setNeedsLayout];
}

static YGConfigRef globalConfig()
{
  static YGConfigRef config;
  static dispatch_once_t onceToken;
  dispatch_once(&onceToken, ^{
    config = YGConfigNew();
    YGConfigSetErrata(config, YGErrataClassic);
#if TARGET_OS_IPHONE
    YGConfigSetPointScaleFactor(config, UIScreen.mainScreen.scale);
#else
    YGConfigSetPointScaleFactor(config, [NSScreen mainScreen].backingScaleFactor);
#endif
  });
  return config;
}

- (void)performLayoutPass
{
  // This case happens commonly during the initial configuration.
  // Where a container has no parent (making it the root of the tree) yet, because we haven't finished the configuration.
  // However we might've already scheduled a layout pass at that point.
  // So we need to make sure that once we're performing the layout this is still the root of the tree, otherwise bubble up the call.
  if (self.parent) {
    [self.parent setNeedsLayout];
    return;
  }

  _needsLayout = NO;
  _hasEverDoneLayout = YES;

  // Convert hierarchy to Yoga
  YGConfigRef config = globalConfig();

  YGNodeRef yogaParent = convertDYNodeToYoga(self, nil, NO, config);

  // Compute the layout
  YGNodeCalculateLayout(yogaParent, YGUndefined, YGUndefined, YGDirectionLTR);

  // Update enabled
  updateViewHiddenFromDYNodes(self);

  // Set the Views
  updateViewFramesFromYoga(yogaParent, CGSizeZero);

  // Free Yoga hierarchy
  YGNodeFreeRecursive(yogaParent);
}

- (void)setNeedsLayout
{
  if (self.parent) {
    // Defer to parent, if any, recursively to make sure this is applied at the highest level.
    [self.parent setNeedsLayout];
  } else if (!_needsLayout) {
    _needsLayout = YES;
    if (_scheduledLayoutPass == NO) {
      // If there's no more parents this is the root, we need to compute the layout now.
      // only if we haven't scheduled a layout pass.
      // this should happen in the next run loop.
      _scheduledLayoutPass = YES;
      auto __weak weakSelf = self;
      [DRunLoopObserver performOnNextRunloop:^{
        if (auto strongSelf = weakSelf) {
          strongSelf->_scheduledLayoutPass = NO;
          if (strongSelf->_needsLayout) {
            [strongSelf performLayoutPass];
          }
        }
      }];
    }
  }
}

- (CGSize)rootSizeComputingIfNecessary
{
  if (self.parent) {
    DEReportMustFix(@"You should only need to call this method on the root DYContainer for layout.");
    return CGSizeZero;
  } else if (self.size.width.isGrow || self.size.height.isGrow) {
    DEReportMustFix(@"Cannot calculate the root size if width or height is set to grow.");
    return CGSizeZero;
  } else if (self.size.width.isPercentage || self.size.height.isPercentage) {
    DEReportMustFix(@"Cannot calculate the root size if width or height is set to percentage.");
    return CGSizeZero;
  } else if (self.size.width.isFixed && self.size.height.isFixed) {
    // Width and height are fixed, so we can just read and return them.
    return CGSizeMake(self.size.width.value.floatValue, self.size.height.value.floatValue);
  } else {
    // Width and/or height must be auto, so we need to perform a layout pass and return computed size.
    DECReportMustFixIfNot(self.size.width.isAuto || self.size.height.isAuto,
                          @"Expected width or height to be auto. Maybe a new size type was added?");
    // If we have never done layout or already have a scheduled pass, then force a layout
    // pass so that we can get the computed size off the frame.
    if (!_hasEverDoneLayout || _needsLayout) {
      [self performLayoutPass];
    }
    return self.computedFrame.size;
  }
}

- (void)layoutIfNeeded
{
  if (self.parent) {
    // Defer to parent, if any, recursively to make sure this is applied at the highest level.
    [self.parent layoutIfNeeded];
  } else if (!_hasEverDoneLayout || _needsLayout) {
    [self performLayoutPass];
  }
}

#pragma mark - Setters

- (void)setPaddings:(DYEdgeInsets *)paddings
{
  DSetterReturnIfEqualObjects(_paddings, paddings);
  _paddings = paddings;
  [self setNeedsLayout];
}

- (void)setDirection:(DYContainerDirection)direction
{
  DSetterReturnIfSameValue(_direction, direction);
  _direction = direction;
  [self setNeedsLayout];
}

- (void)setAlignment:(DYAlignment)alignment
{
  DSetterReturnIfSameValue(_alignment, alignment);
  _alignment = alignment;
  [self setNeedsLayout];
}

- (void)setHorizontalSpacing:(DYSpacing *)horizontalSpacing
{
  DSetterReturnIfEqualObjects(_horizontalSpacing, horizontalSpacing);
  _horizontalSpacing = horizontalSpacing;
  [self setNeedsLayout];
}

- (void)setVerticalSpacing:(DYSpacing *)verticalSpacing
{
  DSetterReturnIfEqualObjects(_verticalSpacing, verticalSpacing);
  _verticalSpacing = verticalSpacing;
  [self setNeedsLayout];
}

@end

NS_ASSUME_NONNULL_END
