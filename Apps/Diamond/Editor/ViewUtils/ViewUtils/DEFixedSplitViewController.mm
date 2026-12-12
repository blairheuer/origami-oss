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

#import "DEFixedSplitViewController.h"

#import <DEView/DESafeAreaContainerView.h>
#import <DEView/DESafeAreaObserver.h>
#import <Utils/DSetterDefines.h>

static void *DESafeAreaInsetsKVOContext = &DESafeAreaInsetsKVOContext;

@interface DEFixedSplitViewController ()
@property (nonatomic, strong) DEFixedSplitView *splitView;
@property (nonatomic, strong) DESafeAreaContainerView *view;
@end

@implementation DEFixedSplitViewController

@dynamic view;

+ (instancetype)controllerWithOrientation:(DEFixedSplitViewOrientation)orientation
                    primaryViewController:(NSViewController *)primaryViewController
                  accessoryViewController:(NSViewController *)accessoryViewController
                        accessoryViewSize:(CGFloat)accessoryViewSize
                     headerViewController:(NSViewController *)headerViewController
{
  DEFixedSplitViewController *controller = [[self alloc] init];
  if (!controller) {
    return nil;
  }

  controller->_orientation = orientation;
  controller->_primaryViewController = primaryViewController;
  controller->_accessoryViewController = accessoryViewController;
  controller->_accessoryViewSize = accessoryViewSize;
  controller->_headerViewController = headerViewController;

  return controller;
}

- (void)loadView
{
  self.splitView = [[DEFixedSplitView alloc] initWithFrame:CGRectZero];
  self.view = [[DESafeAreaContainerView alloc] initWithFrame:CGRectZero];
  self.view.automaticallyAdjustsSafeAreaInsets = YES;
  [self.view addSubview:self.splitView];
}

- (void)viewDidLoad
{
  [super viewDidLoad];

  self.splitView.orientation = _orientation;
  self.splitView.accessoryViewSize = _accessoryViewSize;
  self.splitView.accessoryViewVisible = _accessoryViewControllerVisible;
  self.splitView.primaryView = _primaryViewController.view;
  self.splitView.accessoryView = _accessoryViewController.view;
  self.splitView.headerView = _headerViewController.view;

  [self addChildViewController:_primaryViewController];
  [self.splitView addSubview:_primaryViewController.view];

  if (_accessoryViewController) {
    [self addChildViewController:_accessoryViewController];
    [self.splitView addSubview:_accessoryViewController.view];
  }

  if (_headerViewController) {
    [self addChildViewController:_headerViewController];
    [self.splitView addSubview:_headerViewController.view];
  }

  // On Tahoe, our layer list floats, so we need to notify of safe area changes
  if (@available(macOS 26.0, *)) {
    [self.view addObserver:self
                forKeyPath:@"safeAreaInsets"
                   options:NSKeyValueObservingOptionNew | NSKeyValueObservingOptionInitial
                   context:DESafeAreaInsetsKVOContext];
  }
}

- (void)dealloc
{
  if (@available(macOS 26.0, *)) {
    [self.view removeObserver:self forKeyPath:@"safeAreaInsets" context:DESafeAreaInsetsKVOContext];
  }
}

- (void)setAccessoryViewControllerVisible:(BOOL)accessoryViewControllerVisible
{
  DSetterReturnIfSameValue(_accessoryViewControllerVisible, accessoryViewControllerVisible);
  _accessoryViewControllerVisible = accessoryViewControllerVisible;
  self.splitView.accessoryViewVisible = accessoryViewControllerVisible;
}

- (void)setHeaderViewControllerVisible:(BOOL)headerViewControllerVisible
{
  DSetterReturnIfSameValue(_headerViewControllerVisible, headerViewControllerVisible);
  _headerViewControllerVisible = headerViewControllerVisible;
  self.splitView.headerViewVisible = headerViewControllerVisible;
}

- (void)setHeaderViewHeight:(CGFloat)headerViewHeight
{
  DSetterReturnIfSameValue(_headerViewHeight, headerViewHeight);
  _headerViewHeight = headerViewHeight;
  self.splitView.headerViewHeight = headerViewHeight;
}

- (void)observeValueForKeyPath:(NSString *)keyPath
                      ofObject:(id)object
                        change:(NSDictionary<NSKeyValueChangeKey, id> *)change
                       context:(void *)context
{
  if (context != DESafeAreaInsetsKVOContext) {
    [super observeValueForKeyPath:keyPath ofObject:object change:change context:context];
    return;
  }
  NSEdgeInsets newInsets = [change[NSKeyValueChangeNewKey] edgeInsetsValue];
  [self _postSafeAreaChanged:newInsets];
}

- (void)_postSafeAreaChanged:(NSEdgeInsets)insets
{
  // This can be non-zero due to content behind the toolbar, but we don't have a
  // translucent toolbar and always want this to be 0
  insets.top = 0;
  [[NSNotificationCenter defaultCenter]
    postNotificationName:DEViewSafeAreaInsetsDidChangeNotification
                  object:self
                userInfo:@{DEViewSafeAreaInsetsDidChangeInsetsKey : [NSValue valueWithEdgeInsets:insets]}];
}

@end
