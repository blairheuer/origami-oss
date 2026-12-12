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

#import "DEBottomHUDViewController.h"

#import <queue>

#import <DYDesktop/DYLabel.h>
#import <DYDesktop/DYView.h>
#import <DYLayout/DYContainer.h>
#import <DYLayout/DYNode.h>
#import <EditorLib/DEAppAppearance.h>
#import <OrigamiStyles/NSColor+DEColors.h>
#import <Utils/DESafeAccess.h>
#import <Utils/DRunLoopObserver.h>

#import "DEBottomHUDContainerViewController.h"
#import "DEBottomHUDStatusBarView.h"

static const CGFloat DEDrawerLabelHeight = DEStatusBarHeight;
static const NSTimeInterval kDEFPSLabelUpdateTime = 1; // seconds
static const CGFloat kDERunningAverageFactor = 0.6;

@interface DEBottomHUDViewController () <DEBottomHUDStatusBarViewDelegate,
                                         DEAppAppearanceObserver,
                                         DEBottomHUDSurfaceAPI>
@end

@implementation DEBottomHUDViewController {
  DEBottomHUDStatusBarView *_statusBarView;
  DYView *_rootView;
  DYContainer *_rootContainer;
  DYContainer *_titleContainer;
  DYLabel *_drawerLabel;
  DYView *_dividerView;
  DYView *_drawerContentView;
  __weak DEBottomHUDContainerViewController *_containerViewController;
  NSArray<NSViewController<DEBottomHUDSurface> *> *_surfaces;
  NSInteger _selectedIndex;
  /* FPS Counter */
  NSTimeInterval _prevFPSLabelUpdateTime;
  CGFloat _prevFrameDuration;
  NSTimeInterval _prevFrameTime;
  BOOL _viewerControllerIsPaused;

  NSMutableDictionary<NSString *, DYNode *> *_hudToolbarButtons;
  NSMutableDictionary<NSString *, NSButton *> *_hudToolbarButtonInstances;
}

- (instancetype)initWithSurfaces:(NSArray<NSViewController<DEBottomHUDSurface> *> *)surfaces
{
  self = [super initWithNibName:nil bundle:nil];
  if (!self) {
    return nil;
  }

  _hudToolbarButtons = [NSMutableDictionary new];
  _hudToolbarButtonInstances = [NSMutableDictionary new];

  _rootView = [DYView new];
  _rootContainer = [DYContainer newWithView:_rootView];
  _rootContainer.size = [DYSize W:DYDimension.Grow H:DYDimension.Auto];
  _rootContainer.direction = DYContainerDirectionVertical;
  _rootContainer.alignment = DYAlignmentCenter;

  for (NSViewController<DEBottomHUDSurface> *surface in surfaces) {
    [surface setHUDAPI:self];
  }

  _surfaces = surfaces;
  _selectedIndex = 0;
  _viewerControllerIsPaused = NO;

  return self;
}

- (void)loadView
{
  self.view = [DEView new];
}

- (void)viewDidLoad
{
  [super viewDidLoad];
  self.view.wantsLayer = YES;
  self.view.layer.backgroundColor = [NSColor deWashLightest].CGColor;
  [self.view addSubview:_rootView];

  _containerViewController = DESafeCastToClass(self.parentViewController, DEBottomHUDContainerViewController);

  _statusBarView = [[DEBottomHUDStatusBarView alloc] initWithSurfaces:_surfaces];
  DYNode *statusBarNode = [DYNode newWithView:_statusBarView];
  statusBarNode.size = [DYSize W:DYDimension.Grow H:[DYDimension Fixed:DEStatusBarHeight]];

  DYContainer *const drawerContainer = [DYContainer newWithView:[DYView new]];
  drawerContainer.size = [DYSize W:DYDimension.Grow H:DYDimension.Grow];

  _drawerLabel =
    [[DYLabel alloc] initWithAttributedString:[self _attributedStringForLabel:_surfaces[_selectedIndex].title]];
  _titleContainer = [DYContainer newWithView:[DYView new]]; // Use container for vertical centering
  _titleContainer.direction = DYContainerDirectionHorizontal;
  _titleContainer.alignment = DYAlignmentLeft;
  _titleContainer.size = [DYSize W:DYDimension.Grow H:[DYDimension Fixed:DEDrawerLabelHeight]];
  _titleContainer.paddings = [DYEdgeInsets Horizontal:16.0];
  _titleContainer.horizontalSpacing = [DYSpacing Fixed:8];
  DYNode *labelNode = [DYNode newWithView:_drawerLabel];
  labelNode.size = [DYSize W:DYDimension.Auto H:DYDimension.Auto];
  [_titleContainer addChild:labelNode];

  _dividerView = [DYView new];
  _dividerView.backgroundColor = [NSColor separatorColor];
  DYNode *dividerNode = [DYNode newWithView:_dividerView];
  dividerNode.size = [DYSize W:DYDimension.Grow H:[DYDimension Fixed:1.0]];
  dividerNode.margins = [DYEdgeInsets Horizontal:8.0];

  _drawerContentView = [DYView new];
  _drawerContentView.backgroundColor = [NSColor deWashLightest];
  DYNode *drawerContentNode = [DYNode newWithView:_drawerContentView];
  drawerContentNode.size = [DYSize W:DYDimension.Grow H:DYDimension.Grow];

  [_rootContainer addChild:statusBarNode];
  [drawerContainer addChild:_titleContainer];
  [drawerContainer addChild:dividerNode];
  [drawerContainer addChild:drawerContentNode];
  [_rootContainer addChild:drawerContainer];

  _statusBarView.delegate = self;
  [[DEAppAppearanceManager sharedInstance] addObserver:self];
  [[NSNotificationCenter defaultCenter] addObserver:self
                                           selector:@selector(windowDidBecomeMain:)
                                               name:NSWindowDidBecomeMainNotification
                                             object:self.view.window];
  [[NSNotificationCenter defaultCenter] addObserver:self
                                           selector:@selector(windowDidResignMain:)
                                               name:NSWindowDidResignMainNotification
                                             object:self.view.window];
}

- (void)viewDidLayout
{
  [super viewDidLayout];

  _rootContainer.size = [DYSize fromCGSize:self.view.bounds.size];
  [_rootContainer layoutIfNeeded];

  _surfaces[_selectedIndex].view.frame = _drawerContentView.bounds;
}

- (DEBottomHUDStatusBarView *)statusBarView
{
  return _statusBarView;
}

- (nullable NSViewController<DEBottomHUDSurface> *)selectedSurface
{
  if (_selectedIndex < _surfaces.count) {
    return _surfaces[_selectedIndex];
  }
  return nil;
}

- (void)selectTabAtIndex:(NSUInteger)index
{
  if (index >= _surfaces.count) {
    return;
  }

  _selectedIndex = index;
  [self _switchDrawerContentViewAtIndex:index];
  [_statusBarView selectTabAtIndex:index];
}

#pragma mark - DEBottomHUDStatusBarViewDelegate

- (void)statusBarViewDidToggleDrawer:(DEBottomHUDStatusBarView *)view
{
  // Call container to resize drawer/primaryVC
  BOOL shouldExpand = ![_containerViewController isDrawerExpanded];
  [self _configureHUDForDrawerExpansion:shouldExpand];
}

- (void)statusBarView:(DEBottomHUDStatusBarView *)view didSelectTabAtIndex:(NSUInteger)index
{
  BOOL shouldExpand = ![_containerViewController isDrawerExpanded];
  if (shouldExpand) {
    // Drawer is collapsed -> expand and display selected tab
    _selectedIndex = index;
    [self _configureHUDForDrawerExpansion:YES];
  } else if (_selectedIndex != index) {
    // Drawer is expanded and another tab was clicked -> display newly selected tab
    _selectedIndex = index;
    [self _switchDrawerContentViewAtIndex:index];
    [view selectTabAtIndex:index];
  } else {
    // Drawer is expanded and same tab re-clicked -> collapse
    [self _configureHUDForDrawerExpansion:NO];
  }
}

- (NSUInteger)getAssetsTotalSizeOfSurfaceAtIndex:(NSUInteger)index
{
  if (index == NSNotFound || index >= _surfaces.count) {
    return 0;
  }
  return _surfaces[index].assetsTotalSize;
}

#pragma mark - Helpers

- (void)_switchDrawerContentViewAtIndex:(NSUInteger)index
{
  for (NSView *subview in _drawerContentView.subviews) {
    [subview removeFromSuperview];
  }

  NSViewController<DEBottomHUDSurface> *selectedSurface = _surfaces[index];
  [_drawerLabel setAttributedString:[self _attributedStringForLabel:selectedSurface.title]];
  selectedSurface.view.frame = _drawerContentView.bounds;
  [_drawerContentView addSubview:(id<DYViewProtocol>)selectedSurface.view];

  [_rootContainer setNeedsLayout];
  [self.view setNeedsLayout:YES];
}

- (void)_configureHUDForDrawerExpansion:(BOOL)shouldExpand
{
  if (shouldExpand) {
    [_containerViewController toggleDrawerForStatusBarView:_statusBarView];
    [_statusBarView selectTabAtIndex:_selectedIndex];
    [self _switchDrawerContentViewAtIndex:_selectedIndex];
    [_statusBarView setToggleButtonExpanded:YES];
  } else {
    [_containerViewController toggleDrawerForStatusBarView:_statusBarView];
    [_statusBarView deselectAllTabs];
    [_statusBarView setToggleButtonExpanded:NO];
  }
}

static NSDictionary<NSAttributedStringKey, id> *_labelAttrs()
{
  static NSDictionary<NSAttributedStringKey, id> *attrs;
  static dispatch_once_t onceToken;
  dispatch_once(&onceToken, ^{
    attrs = @ {
      NSFontAttributeName : [NSFont paletteFontOfSize:0],
      NSForegroundColorAttributeName : NSColor.textColor,
    };
  });
  return attrs;
}

- (NSAttributedString *)_attributedStringForLabel:(NSString *)title
{
  return [[NSAttributedString alloc] initWithString:title ?: @"" attributes:_labelAttrs()];
}

- (void)_updateColorAppearance
{
  [self.view.effectiveAppearance performAsCurrentDrawingAppearance:^{
    self.view.layer.backgroundColor = [NSColor deWashLightest].CGColor;
  }];
  _drawerContentView.backgroundColor = [NSColor deWashLightest];
  [_drawerLabel setAttributedString:[self _attributedStringForLabel:_surfaces[_selectedIndex].title]];
  if ([_containerViewController isDrawerExpanded]) {
    [_statusBarView selectTabAtIndex:_selectedIndex];
  }
}

- (void)_updateFPSLabel:(NSUInteger)fpsNumber
{
  [_statusBarView updateFPSLabelUI:fpsNumber];
}

#pragma mark - DEAppAppearanceObserver

- (void)appAppearanceDidChange
{
  [self _updateColorAppearance];
}

- (void)dealloc
{
  [[DEAppAppearanceManager sharedInstance] removeObserver:self];
}

- (void)windowDidBecomeMain:(NSNotification *)notification
{
  if (notification.object == self.view.window) {
    [self _updateColorAppearance];
    _viewerControllerIsPaused = NO;
    // We want delay of 'kDEFPSLabelUpdateTime' seconds after un-pausing
    _prevFPSLabelUpdateTime = CACurrentMediaTime();
  }
}

- (void)windowDidResignMain:(NSNotification *)notification
{
  if (notification.object == self.view.window) {
    _viewerControllerIsPaused = YES;
  }
}

#pragma mark - DEEvaluatorObserver

- (void)evaluator:(DREvaluator *)evaluator finishedFrameNumber:(int64_t)frameNumber
{
  // We don't want to calculate FPS if document is paused
  if (_viewerControllerIsPaused) {
    return;
  }
  const NSTimeInterval currentTime = CACurrentMediaTime();
  // If first frame, no frame duration to calculate
  if (!_prevFrameTime) {
    _prevFrameTime = currentTime;
    _prevFrameDuration = 0;
    // We want delay of 'kDEFPSLabelUpdateTime' seconds after the first frame
    _prevFPSLabelUpdateTime = CACurrentMediaTime();
    return;
  }
  // Average calculated based on: https://en.wikipedia.org/wiki/Exponential_smoothing
  const NSTimeInterval timeDiff = currentTime - _prevFrameTime;
  const NSTimeInterval currentFrameDuration =
    (kDERunningAverageFactor * timeDiff) + (1 - kDERunningAverageFactor) * _prevFrameDuration;
  _prevFrameDuration = currentFrameDuration;
  _prevFrameTime = currentTime;
  // Update FPS Label UI
  if (currentTime - _prevFPSLabelUpdateTime >= kDEFPSLabelUpdateTime) {
    // Calculate FPS from frame duration
    const NSUInteger fpsValue = round(1.0 / currentFrameDuration);
    // UI updates should occur on main thread
    auto __weak weakSelf = self;
    [DRunLoopObserver performOnNextRunloop:^{
      [weakSelf _updateFPSLabel:fpsValue];
    }];

    _prevFPSLabelUpdateTime = currentTime;
  }
}

#pragma mark - DEBottomHUDSurfaceAPI

- (void)addTitlebarButtonWithIdentifier:(NSString *)identifier button:(NSButton *)button
{
  DYNode *const node = [DYNode newWithView:(id<DYViewProtocol>)button];
  [button sizeToFit];
  node.size = [DYSize fromCGSize:button.fittingSize];
  [_titleContainer addChild:node];
  _hudToolbarButtons[identifier] = node;
  _hudToolbarButtonInstances[identifier] = button;
}

- (void)removeTitlebarButtonWithIdentifier:(NSString *)identifier
{
  DYNode *const node = _hudToolbarButtons[identifier];
  if (node) {
    [_titleContainer removeChild:node];
    _hudToolbarButtons[identifier] = nil;
    _hudToolbarButtonInstances[identifier] = nil;
  }
}

- (BOOL)buttonExistsWithIdentifier:(NSString *)identifier
{
  return _hudToolbarButtonInstances[identifier] != nil;
}

- (void)updateButtonWithIdentifier:(NSString *)identifier
                       updateBlock:(void (^)(NSButton *_Nullable existing))updateBlock
{
  NSButton *button = _hudToolbarButtonInstances[identifier];
  DESafeCallBlock(updateBlock, button);
  [button sizeToFit];
  // Force our node to update
  [_hudToolbarButtons[identifier] setNeedsLayout];
}

@end
