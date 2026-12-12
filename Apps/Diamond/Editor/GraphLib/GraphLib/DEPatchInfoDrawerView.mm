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

#import "DEPatchInfoDrawerView.h"

#import <DYDesktop/DYView.h>
#import <DYLayout/DYLayout.h>
#import <EditorLib/DELoopCountView.h>
#import <EditorLib/DEPerformanceGaugeView.h>
#import <Utils/DSetterDefines.h>
#import <diamond/utils/math.h>

NS_ASSUME_NONNULL_BEGIN

const CGFloat kDEPatchInfoDrawerViewHeight = 16.;

@implementation DEPatchInfoDrawerView {
  DYContainer *_container;
  DYView *_containerView;

  DELoopCountView *_loopCountView;
  DYNode *_loopCountNode;

  DEPerformanceGaugeView *_performanceBarView;
  DYNode *_performanceBarNode;
}

- (instancetype)initWithFrame:(NSRect)frameRect
{
  self = [super initWithFrame:frameRect];
  if (self) {
    [self _setup];
  }
  return self;
}

- (void)_setup
{
  _containerView = [DYView new];
  [self addSubview:_containerView];

  _container = [DYContainer newWithView:_containerView];
  _container.direction = DYContainerDirectionHorizontal;
  _container.alignment = DYAlignmentLeft;
  _container.horizontalSpacing = [DYSpacing Fixed:2.];

  _loopCountView = [[DELoopCountView alloc] initWithFrame:NSZeroRect];
  _loopCountNode = [DYNode newWithView:_loopCountView];
  _loopCountNode.enable = NO; // Will be enabled if value to show
  _loopCountNode.size = [DYSize W:DYDimension.Auto H:DYDimension.Auto];
  [_container addChild:_loopCountNode];

  _performanceBarView = [[DEPerformanceGaugeView alloc] initWithFrame:NSZeroRect];
  _performanceBarNode = [DYNode newWithView:_performanceBarView];
  _performanceBarNode.enable = NO; // Will be enabled if value to show
  _performanceBarNode.size = [DYSize W:DYDimension.Grow H:DYDimension.Auto];
  _performanceBarNode.margins = [DYEdgeInsets Horizontal:2];
  [_container addChild:_performanceBarNode];
}

- (void)setFrame:(NSRect)frame
{
  [super setFrame:frame];
  _container.size = [DYSize fromCGSize:frame.size];
  [_container setNeedsLayout];
}

- (void)setLoopCount:(NSUInteger)loopCount
{
  _loopCountView.loopCount = loopCount;
  _loopCountNode.enable = loopCount > 1;

  [_container setNeedsLayout];
}

- (void)enableLoopCountView:(BOOL)enabled
{
  _loopCountNode.enable = enabled && (_loopCountView.loopCount > 1);
  [_container setNeedsLayout];
}

- (void)setEvaluationPercent:(std::optional<CGFloat>)evaluationPercent
{
  if (diamond::math::OptionalFloatsEqual(_evaluationPercent, evaluationPercent)) {
    return;
  }

  _evaluationPercent = evaluationPercent;

  const CGFloat percent = _evaluationPercent.value_or(0.);
  _performanceBarNode.enable = [DEPerformanceGaugeView shouldShowWithPercent:percent];
  _performanceBarView.percent = percent;

  [_container setNeedsLayout];
}

- (void)enablePerformanceBar:(BOOL)enabled
{
  const CGFloat percent = _evaluationPercent.value_or(0.);
  _performanceBarNode.enable = enabled && [DEPerformanceGaugeView shouldShowWithPercent:percent];
  [_container setNeedsLayout];
}

@end

NS_ASSUME_NONNULL_END
