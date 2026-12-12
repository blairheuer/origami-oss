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

#import "DESectionedViewController.h"

#import <QuartzCore/QuartzCore.h>

#import <DEView/DEView.h>
#import <DesktopUIUtils/NSView+DEAdditions.h>
#import <EditorLib/DECollapsibleViewController.h>
#import <EditorLib/DECollapsibleViewControllerHeaderView.h>
#import <OrigamiStyles/NSColor+DEColors.h>
#import <Utils/DBuildInfo.h>
#import <Utils/NSArray+DAdditions.h>

NS_ASSUME_NONNULL_BEGIN

NSString *const kIgnoreScrollViewContentOffsetAdjustmentsDuringLayoutSubviews =
  @"kIgnoreScrollViewContentOffsetAdjustmentsDuringLayoutSubviews";

@interface DESectionedClipView : NSClipView
@end

@implementation DESectionedClipView

- (instancetype)initWithFrame:(NSRect)frameRect
{
  self = [super initWithFrame:frameRect];
  if (!self) {
    return nil;
  }

  // CAScrollLayer is better than the standard layer (since it does tiled rendering).
  self.wantsLayer = YES;
  self.layer = [CAScrollLayer layer];

  return self;
}

- (void)scrollToPoint:(NSPoint)newOrigin
{
  if ([[CATransaction valueForKey:kIgnoreScrollViewContentOffsetAdjustmentsDuringLayoutSubviews] boolValue]) {
    return;
  }
  [super scrollToPoint:newOrigin];
}

@end

@interface DESectionedViewController () <DECollapsibleViewControllerDelegate>

@property (atomic, strong) DEView *view;

@end

@implementation DESectionedViewController {
  NSTextField *_buildText;
  NSScrollView *_scrollView;
  DEView *_containerView;
  NSView *_footerView;

  NSArray<NSViewController<DECollapsibleViewControllerProtocol> *> *_viewControllers;
  // These are created from the list in _viewControllers when _loadViewControllers runs
  NSArray<DECollapsibleViewController *> *_collapsibleViewControllers;

  NSViewController *_footerViewController;

  NSMapTable<NSString *, DECollapsibleViewController *> *_sectionIdentifierToCollapsibleViewControllerMap;
  NSMutableSet<NSString *> *_expandedSectionIdentifiers;

  CGFloat _searchViewHeight;
}

@dynamic view;

- (instancetype)initWithViewControllers:
                  (NSArray<NSViewController<DECollapsibleViewControllerProtocol> *> *)viewControllers
                   footerViewController:(NSViewController *)footerViewController
{
  self = [super initWithNibName:nil bundle:nil];
  if (!self) {
    return nil;
  }

  _viewControllers = [viewControllers copy];
  _footerViewController = footerViewController;

  return self;
}

- (void)loadView
{
  self.view = [[DEView alloc] initWithFrame:CGRectZero];
  self.view.backgroundColor = [NSColor clearColor];

  _containerView = [[DEView alloc] initWithFrame:CGRectZero];

  _buildText = [NSTextField labelWithAttributedString:DBuildInfo.buildInfoWithSandboxModeAttributedString];
  _buildText.font = [NSFont systemFontOfSize:11 weight:NSFontWeightMedium];
  _buildText.textColor = [NSColor deTextTertiary];
  _buildText.alignment = NSTextAlignmentRight;
  _buildText.toolTip = DBuildInfo.buildInfoString;
  [self.view addSubview:_buildText];

  _scrollView = [[NSScrollView alloc] initWithFrame:CGRectZero];
  _scrollView.contentView = [[DESectionedClipView alloc] initWithFrame:CGRectZero];
  _scrollView.autoresizingMask = (NSViewWidthSizable | NSViewHeightSizable);
  _scrollView.documentView = _containerView;
  _scrollView.hasVerticalScroller = YES;
  _scrollView.hasHorizontalScroller = YES;
  _scrollView.drawsBackground = NO;
  _scrollView.borderType = NSNoBorder;
  _scrollView.scrollerStyle = NSScrollerStyleOverlay;
  _scrollView.automaticallyAdjustsContentInsets = NO;
  [self.view addSubview:_scrollView];

  if (_footerViewController) {
    _footerView = _footerViewController.view;
    [self.view addSubview:_footerView];
  }

  [_scrollView addObserver:self
                forKeyPath:NSStringFromSelector(@selector(scrollerStyle))
                   options:NSKeyValueObservingOptionNew
                   context:nil];

  // Start with all view controllers expanded
  NSArray<NSString *> *expandedSectionIdentifiers =
    [_viewControllers map:^NSString *(NSViewController<DECollapsibleViewControllerProtocol> *viewController) {
      return viewController.collapsibleIdentifier;
    }];
  _expandedSectionIdentifiers = [NSMutableSet setWithArray:expandedSectionIdentifiers];

  [self _loadViewControllers];
}

- (void)dealloc
{
  [_scrollView removeObserver:self forKeyPath:NSStringFromSelector(@selector(scrollerStyle))];
}

- (void)mouseDown:(NSEvent *)event
{
  [super mouseDown:event];

  const CGPoint locationInView = [self.view convertPoint:event.locationInWindow toView:nil];

  __block BOOL clickedEmptyArea = YES;
  [_collapsibleViewControllers
    enumerateObjectsUsingBlock:^(DECollapsibleViewController *collapsibleViewController, NSUInteger idx, BOOL *stop) {
      if (CGRectContainsPoint(collapsibleViewController.view.frame, locationInView)) {
        clickedEmptyArea = NO;
        *stop = YES;
      }
    }];

  if (clickedEmptyArea) {
    [_collapsibleViewControllers
      enumerateObjectsUsingBlock:^(DECollapsibleViewController *collapsibleViewController, NSUInteger idx, BOOL *stop) {
        id tableViewOrCollectionView = FBViewDescendantBFS(
          collapsibleViewController.viewController.view, ^BOOL(NSView *subview, NSUInteger depth, BOOL *ptrStop) {
            return ([subview isKindOfClass:[NSTableView class]] || [subview isKindOfClass:[NSCollectionView class]]);
          });

        if (tableViewOrCollectionView != nil) {
          [tableViewOrCollectionView deselectAll:nil];
        }
      }];
  }
}

- (void)_loadViewControllers
{
  [_collapsibleViewControllers
    enumerateObjectsUsingBlock:^(DECollapsibleViewController *collapsibleViewController, NSUInteger idx, BOOL *stop) {
      [collapsibleViewController removeFromParentViewController];
      [collapsibleViewController.view removeFromSuperview];
    }];
  [_sectionIdentifierToCollapsibleViewControllerMap removeAllObjects];

  __block NSMapTable<NSString *, DECollapsibleViewController *> *sectionIdentifierToCollapsibleViewControllerMap =
    [NSMapTable strongToWeakObjectsMapTable];

  _collapsibleViewControllers = [_viewControllers
    map:^DECollapsibleViewController *(NSViewController<DECollapsibleViewControllerProtocol> *viewController) {
      DECollapsibleViewController *collapsibleViewController =
        [[DECollapsibleViewController alloc] initWithViewController:viewController];
      collapsibleViewController.contentInsets = NSEdgeInsetsMake(0., 4., 4., 4.);
      collapsibleViewController.delegate = self;
      [self addChildViewController:collapsibleViewController];
      [self->_containerView addSubview:collapsibleViewController.view];
      [sectionIdentifierToCollapsibleViewControllerMap setObject:collapsibleViewController
                                                          forKey:viewController.collapsibleIdentifier];
      return collapsibleViewController;
    }];

  _sectionIdentifierToCollapsibleViewControllerMap = sectionIdentifierToCollapsibleViewControllerMap;

  [self.view setNeedsLayout];
}

- (void)viewDidLayout
{
  [super viewDidLayout];

  const CGRect bounds = self.view.bounds;

  // HACK: When setting a frame of a table/outline or its container. AppKit scrolls to the top
  // In order to prevent this weird behavior we set this global to prevent the scrolling to happen.
  [CATransaction begin];
  [CATransaction setValue:@YES forKey:kIgnoreScrollViewContentOffsetAdjustmentsDuringLayoutSubviews];

  __block CGFloat heightNeeded = 0.0;
  [_collapsibleViewControllers
    enumerateObjectsUsingBlock:^(DECollapsibleViewController *collapsibleViewController, NSUInteger idx, BOOL *stop) {
      [collapsibleViewController resizeToFitContentWithWidth:bounds.size.width yPosition:heightNeeded];
      heightNeeded += collapsibleViewController.view.frame.size.height;
    }];

  _containerView.frame = CGRectMake(0.0, 0.0, bounds.size.width, heightNeeded);

  _buildText.frame = CGRectMake(
    bounds.size.width - _buildText.bounds.size.width - 8, 8, _buildText.frame.size.width, _buildText.frame.size.height);
  _scrollView.frame = CGRectMake(0.0, 52.0, bounds.size.width, bounds.size.height - 52.0);

  [CATransaction commit];

  if (_footerViewController) {
    _footerView.hidden = NO;
    _footerView.frame = CGRectMake(0, bounds.size.height - 34, bounds.size.width, 34);
    const CGRect scrollView = _scrollView.frame;
    _scrollView.frame =
      CGRectMake(scrollView.origin.x, scrollView.origin.y, scrollView.size.width, scrollView.size.height - 34);
  } else {
    _footerView.hidden = YES;
  }
}

- (void)_expandOrCollapseSections
{
  if (![self isViewLoaded]) {
    return;
  }

  // Expand any requested sections.
  [_collapsibleViewControllers
    enumerateObjectsUsingBlock:^(DECollapsibleViewController *collapsibleViewController, NSUInteger index, BOOL *stop) {
      collapsibleViewController.collapsed =
        ![self->_expandedSectionIdentifiers containsObject:collapsibleViewController.collapsibleIdentifier];
    }];
}

- (void)titlebarStyleChanged:(BOOL)expanded
{
  _titlebarExpanded = expanded;
  [self.view setNeedsLayout];
}

#pragma mark - KVO

- (void)observeValueForKeyPath:(nullable NSString *)keyPath
                      ofObject:(nullable id)object
                        change:(nullable NSDictionary<NSKeyValueChangeKey, id> *)change
                       context:(nullable void *)context
{
  if ([keyPath isEqualToString:NSStringFromSelector(@selector(scrollerStyle))]) {
    [self.view setNeedsLayout];
  }
}

#pragma mark - DECollapsibleViewControllerDelegate

- (void)collapsibleViewControllerDidToggleCollapseState:(DECollapsibleViewController *)collapsibleViewController
{
  if (collapsibleViewController.collapsed) {
    [_expandedSectionIdentifiers removeObject:collapsibleViewController.collapsibleIdentifier];
  } else {
    [_expandedSectionIdentifiers addObject:collapsibleViewController.collapsibleIdentifier];
  }

  [self.view setNeedsLayout];
}

- (void)collapsibleViewControllerContentHeightChanged:(DECollapsibleViewController *)collapsibleViewController
{
  [self.view setNeedsLayout];
}

#pragma mark - Getters / Setters

- (void)setViewControllers:(NSArray<NSViewController<DECollapsibleViewControllerProtocol> *> *)viewControllers
{
  if ([viewControllers isEqualToArray:_viewControllers]) {
    return;
  }

  _viewControllers = [viewControllers copy];

  if ([self isViewLoaded]) {
    [self _loadViewControllers];
  }
}

- (nullable NSSet<NSString *> *)expandedSectionIdentifiers
{
  return _expandedSectionIdentifiers;
}

- (void)setExpandedSectionIdentifiers:(nullable NSSet<NSString *> *)expandedSectionIdentifiers
{
  if ([_expandedSectionIdentifiers isEqualToSet:expandedSectionIdentifiers]) {
    return;
  }

  if (expandedSectionIdentifiers == nil) {
    expandedSectionIdentifiers =
      [NSSet setWithArray:[_collapsibleViewControllers
                            map:^NSString *(DECollapsibleViewController *collapsibleViewController) {
                              return collapsibleViewController.collapsibleIdentifier;
                            }]];
  }

  _expandedSectionIdentifiers = [expandedSectionIdentifiers mutableCopy];

  [self _expandOrCollapseSections];
}

@end

NS_ASSUME_NONNULL_END
