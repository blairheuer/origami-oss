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

#import "DECollapsibleViewControllerHeaderView.h"

#import <DYDesktop/DYLabel.h>
#import <DYDesktop/DYView.h>
#import <DYLayout/DYContainer.h>
#import <DYLayout/DYLayout.h>
#import <OrigamiStyles/NSColor+DEColors.h>
#import <ViewUtils/DESimpleClickGestureRecognizer.h>
#import <ViewUtils/NSView+BackingScaleFactor.h>

#import "DEDisclosureArrowView.h"
#import "DEStyle.h"

static const CGFloat kDERootViewPadding = 16.0;
static const CGFloat kDEDisclosureArrowViewHeight = 15.0;
static const CGFloat kDEDisclosureArrowViewWidth = 16.0;

@implementation DECollapsibleViewControllerHeaderView {
  __weak id _target;
  SEL _action;

  DEDisclosureArrowView *_disclosureArrowView;
  bool _disclosureTriangleHidden;
  DYLabel *_titleLabel;
  NSString *_title;
  CALayer *_topSeparatorLayer;
  CALayer *_bottomSeparatorLayer;

  DYContainer *_root;
}

@synthesize title = _title;
@synthesize collapsed = _collapsed;
@synthesize section = _section;

- (instancetype)initWithFrame:(NSRect)frameRect
{
  self = [super initWithFrame:frameRect];
  if (!self) {
    return nil;
  }

  self.wantsLayer = YES;
  self.wantsMouseMovedEvents = YES;

  auto containerView = [DYView new];
  _root = [DYContainer newWithView:containerView];
  _root.direction = DYContainerDirectionHorizontal;
  _root.alignment = DYAlignmentCenter;
  _root.horizontalSpacing = [DYSpacing Between];
  _root.paddings = [DYEdgeInsets Horizontal:kDERootViewPadding];
  [self addSubview:containerView];

  _titleLabel = [[DYLabel alloc]
    initWithAttributedString:[[NSAttributedString alloc] initWithString:@"" attributes:_titleLabelAttrs()]];
  auto titleLabelNode = [DYNode newWithView:_titleLabel];
  titleLabelNode.size = [DYSize W:DYDimension.Auto H:DYDimension.Auto];
  [_root addChild:titleLabelNode];

  _disclosureArrowView = [[DEDisclosureArrowView alloc] initWithFrame:CGRectZero];
  _disclosureArrowView.progress = 0.0;
  auto disclosureArrowViewNode = [DYNode newWithView:(id<DYViewProtocol>)_disclosureArrowView];
  disclosureArrowViewNode.size = [DYSize W:[DYDimension Fixed:kDEDisclosureArrowViewWidth]
                                         H:[DYDimension Fixed:kDEDisclosureArrowViewHeight]];
  [_root addChild:disclosureArrowViewNode];

  DESimpleClickGestureRecognizer *clickGestureRecognizer =
    [[DESimpleClickGestureRecognizer alloc] initWithTarget:self action:@selector(_toggleCollapsedState:)];
  [self addGestureRecognizer:clickGestureRecognizer];

  _topSeparatorLayer = [CALayer layer];
  _topSeparatorLayer.backgroundColor = [NSColor deUIBlack10].CGColor;
  [self.layer addSublayer:_topSeparatorLayer];

  _bottomSeparatorLayer = [CALayer layer];
  _bottomSeparatorLayer.backgroundColor = [NSColor deUIBlack10].CGColor;
  [self.layer addSublayer:_bottomSeparatorLayer];

  _target = nil;
  _disclosureTriangleHidden = YES;

  return self;
}

- (void)layout
{
  [super layout];

  const CGRect bounds = self.bounds;
  _root.size = [DYSize fromCGSize:bounds.size];
  _disclosureArrowView.alphaValue = _disclosureTriangleHidden ? 0 : 0.6;
}

#pragma mark - Interaction

- (void)addTarget:(id)target action:(SEL)action
{
  _target = target;
  _action = action;
}

- (void)_toggleCollapsedState:(DESimpleClickGestureRecognizer *)sender
{
  if (_collapsingEnabled) {
    self.collapsed = !_collapsed;

    if (_target != nil) {
#pragma clang diagnostic push
#pragma clang diagnostic ignored "-Warc-performSelector-leaks"
      [_target performSelector:_action withObject:self];
#pragma clang diagnostic pop
    }
  }
}

- (void)mouseEntered:(NSEvent *)event
{
  if (_collapsingEnabled) {
    _disclosureTriangleHidden = NO;
    [self setNeedsLayout];
  }
}

- (void)mouseExited:(NSEvent *)event
{
  if (_collapsingEnabled) {
    _disclosureTriangleHidden = YES;
    [self setNeedsLayout];
  }
}

- (void)mouseMoved:(NSEvent *)event
{
  // no-op
}

- (void)setCollapsingEnabled:(BOOL)enabled
{
  _collapsingEnabled = enabled;
  _disclosureTriangleHidden = !enabled;
  if (!enabled) {
    self.collapsed = NO;
  }
}

#pragma mark - Getters / Setters

- (void)setTitle:(NSString *)title
{
  _title = [title localizedCapitalizedString];
  [_titleLabel setAttributedString:[[NSAttributedString alloc] initWithString:_title attributes:_titleLabelAttrs()]];
}

- (NSString *)title
{
  return _title;
}

- (void)setCollapsed:(BOOL)collapsed
{
  _collapsed = collapsed;
  _disclosureArrowView.progress = collapsed ? 0.0 : 1.0;
}

- (CGFloat)preferredHeight
{
  return 28.0;
}

#pragma mark - Getters / Setters

static NSDictionary<NSAttributedStringKey, id> *_titleLabelAttrs()
{
  static NSDictionary<NSAttributedStringKey, id> *attrs;
  static dispatch_once_t onceToken;
  dispatch_once(&onceToken, ^{
    NSMutableParagraphStyle *const paragraphStyle = [NSMutableParagraphStyle new];
    paragraphStyle.lineBreakMode = NSLineBreakByTruncatingMiddle;
    attrs = @ {
      NSFontAttributeName : [NSFont systemFontOfSize:11.0 weight:NSFontWeightSemibold],
      NSForegroundColorAttributeName : [NSColor deSidebarCategory],
      NSParagraphStyleAttributeName : paragraphStyle
    };
  });
  return attrs;
}

@end
