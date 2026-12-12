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

#import "DECollapsibleViewController.h"

#import <DEReportObjC/DEReportObjC.h>
#import <DEView/DEView.h>
#import <Utils/DESafeAccess.h>
#import <Utils/DSetterDefines.h>
#import <Utils/NSArray+DAdditions.h>
#import <Utils/NSEvent+DAdditions.h>
#import <diamond/utils/math.h>

#import "DECollapsibleViewControllerHeaderView.h"

using namespace diamond::math;

@implementation NSViewController (DECollapsibleViewController)

- (DECollapsibleViewController *)collapsibleViewController
{
  return DESafeCastToClass(self.parentViewController, DECollapsibleViewController);
}

@end

@interface DECollapsibleViewControllerView : DEView

@property (nonatomic, strong) DEView<DECollapsibleViewControllerHeaderViewProtocol> *headerView;
@property (nonatomic, strong) NSView *viewControllerView;
@property (nonatomic, assign) NSEdgeInsets contentInsets;

@end

@implementation DECollapsibleViewControllerView

- (void)setHeaderView:(DEView<DECollapsibleViewControllerHeaderViewProtocol> *)headerView
{
  if (_headerView != nil) {
    [_headerView removeFromSuperview];
  }

  _headerView = headerView;

  [self addSubview:_headerView positioned:NSWindowAbove relativeTo:_viewControllerView];
}

- (void)setViewControllerView:(NSView *)viewControllerView
{
  if (_viewControllerView != nil) {
    [_viewControllerView removeFromSuperview];
  }

  _viewControllerView = viewControllerView;

  [self addSubview:_viewControllerView positioned:NSWindowBelow relativeTo:_headerView];
}

@end

@interface DECollapsibleViewController ()

@property (atomic, strong) DECollapsibleViewControllerView *view;
@property (nonatomic, assign) BOOL didToggleCollapseStateFromButton;

@end

@implementation DECollapsibleViewController {
  NSViewController<DECollapsibleViewControllerProtocol> *_viewController;
}

@dynamic view;

@synthesize viewController = _viewController;

- (instancetype)initWithViewController:(NSViewController<DECollapsibleViewControllerProtocol> *)wrappedViewController
{
  if (![wrappedViewController isKindOfClass:[NSViewController class]]) {
    DEReportMustFix(@"This class must be initialized with an NSViewController subclass.");
    return nil;
  }

  self = ([super initWithNibName:nil bundle:nil]);
  if (!self) {
    return nil;
  }

  _viewController = wrappedViewController;

  return self;
}

- (void)loadView
{
  self.view = [[DECollapsibleViewControllerView alloc] initWithFrame:CGRectZero];

  // Load the view if it isn't already loaded... do not call -loadView.
  if (![_viewController isViewLoaded]) {
    [_viewController view];
  }

  [self addChildViewController:_viewController];

  [self invalidate];
}

- (void)resizeToFitContentWithWidth:(CGFloat)width yPosition:(CGFloat)yPosition
{
  CGRect viewFrame = self.view.frame;
  viewFrame.origin.y = yPosition;
  viewFrame.size.width = width;

  self.view.headerView.frame = CGRectMake(0.0, 0.0, width, self.view.headerView.preferredHeight);

  NSView *viewControllerView = self.view.viewControllerView;
  if (!viewControllerView.hidden) {
    [_viewController updatePreferredContentSize];
    CGFloat preferredHeight = _viewController.preferredContentSize.height;
    auto insets = self.view.contentInsets;
    viewControllerView.frame = CGRectMake(insets.left,
                                          CGRectGetMaxY(self.view.headerView.frame) + insets.top,
                                          width - (insets.left + insets.right),
                                          preferredHeight);
  }

  if (!viewControllerView.hidden && !FloatsEqual(0.0, viewControllerView.frame.size.height)) {
    viewFrame.size.height = CGRectGetMaxY(viewControllerView.frame) + self.view.contentInsets.bottom;
  } else {
    viewFrame.size.height = CGRectGetMaxY(self.view.headerView.frame);
  }

  self.view.frame = viewFrame;
}

- (void)invalidate
{
  DEView<DECollapsibleViewControllerHeaderViewProtocol> *customHeaderView = [_viewController collapsibleHeaderView];
  if (customHeaderView == nil) {
    DECollapsibleViewControllerHeaderView *headerView =
      [[DECollapsibleViewControllerHeaderView alloc] initWithFrame:CGRectZero];
    headerView.collapsingEnabled = _viewController.isCollapsingEnabled;
    headerView.collapsed = self.collapsed;
    headerView.title = (_viewController.title ?: @"");
    [headerView addTarget:self action:@selector(_toggleCollapsedState:)];
    self.view.headerView = headerView;
  } else {
    self.view.headerView = customHeaderView;
  }

  self.view.viewControllerView = _viewController.view;

  [_viewController configureForCollapsibility:self];
  [_viewController applyContentInsets:_contentInsets forCollapsibleViewController:self];

  // HACK: This is disgusting, but when we create the header view, it has no size until the
  // parent view controller does layout and updates all the view sizes. So we have to make
  // sure that it runs to size us or the headers disappear. I don't know a cleaner fix without
  // rebuilding this whole thing.
  [self.parentViewController.view setNeedsLayout:YES];
}

- (void)preferredContentSizeDidChangeForViewController:(NSViewController *)viewController
{
  [super preferredContentSizeDidChangeForViewController:viewController];

  if (viewController == _viewController) {
    if (!_collapsed) {
      if (viewController.view.frame.size.height != viewController.preferredContentSize.height) {
        [self.delegate collapsibleViewControllerContentHeightChanged:self];
      }
    }
  }
}

- (void)_toggleCollapsedState:(DECollapsibleViewControllerHeaderView *)headerView
{
  // When the disclosureIndicatorButton is pressed, the [setCollapsed:] setter function should be aware of this to determine how to
  // manage the layout. Then immediately toggle the Bool back to NO, to allow  other functions to set the collapse state differently.
  self.didToggleCollapseStateFromButton = YES;
  self.collapsed = headerView.collapsed;
  self.didToggleCollapseStateFromButton = NO;

  if ([NSApplication sharedApplication].currentEvent.optionIsDown && _collapsed) {
    if ([_viewController respondsToSelector:@selector(collapseContents:)]) {
      [_viewController collapseContents:self];
    }
  }
}

#pragma mark - Getters / Setters

- (void)setCollapsed:(BOOL)collapsed
{
  if ((_collapsed == collapsed) && (_collapsed == _viewController.view.hidden)) {
    return;
  }

  // If expanding the view, but the viewController was previously hidden. First check if this function has been called
  // from tapping the disclosureIndicatorButton. If this is NOT the case, then the view should retain its collapsed state
  if (!collapsed && _viewController.view.hidden) {
    if (_didToggleCollapseStateFromButton || [_viewController collapsedBySearchLayers]) {
      _collapsed = collapsed;
    }
  } else {
    _collapsed = collapsed;
  }

  // The header view is just a generic protocol for now, so collapsion state is only supported on the internal header view, but not exposed through the protocol.
  if ([self.view.headerView respondsToSelector:@selector(setCollapsed:)]) {
    [(id)self.view.headerView setCollapsed:_collapsed];
  }

  _viewController.view.hidden = _collapsed;

  [self.delegate collapsibleViewControllerDidToggleCollapseState:self];
}

- (void)setViewController:(NSViewController<DECollapsibleViewControllerProtocol> *)viewController
{
  DSetterReturnIfEqualPointers_DOES_NOT_CHECK_OBJECT_EQUALITY_AND_SHOULD_RARELY_BE_USED(_viewController,
                                                                                        viewController);
  _viewController = viewController;

  if ([self isViewLoaded]) {
    self.view.viewControllerView = viewController.view;
  }
}

- (void)setContentInsets:(NSEdgeInsets)contentInsets
{
  if (NSEdgeInsetsEqual(_contentInsets, contentInsets)) {
    return;
  }

  _contentInsets = contentInsets;
  self.view.contentInsets = contentInsets;
  [_viewController applyContentInsets:contentInsets forCollapsibleViewController:self];
}

- (NSString *)collapsibleIdentifier
{
  return _viewController.collapsibleIdentifier;
}

@end
