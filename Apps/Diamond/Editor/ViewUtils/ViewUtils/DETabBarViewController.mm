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

#import "DETabBarViewController.h"

#import <DEReportObjC/DEReportObjC.h>
#import <DEView/DESafeAreaContainerView.h>
#import <EditorUtils/DEReusePool.h>
#import <OrigamiStyles/DEColor.h>
#import <OrigamiStyles/NSColor+DEColors.h>
#import <Utils/DESafeAccess.h>
#import <Utils/DSetterDefines.h>
#import <ViewUtils/DETahoeStyleSegmentedControl.h>

#import "DEButton.h"
#import "DEGraphicsUtils.h"
#import "DEHiddenScrollerScrollView.h"
#import "DEVerticallyCenteredTextField.h"

static const CGFloat kTabBarHeight = 29; // Taken from Xcode and leave room for the divider

#pragma mark - Tab Bar Button

@interface DETabBarButton : DEButton
@property (nonatomic, strong) NSAttributedString *title;
@property (nonatomic, assign) NSUInteger tabIndex;
@end

@implementation DETabBarButton {
  DEVerticallyCenteredTextField *_label;
}

- (instancetype)initWithFrame:(NSRect)frameRect
{
  if (!(self = [super initWithFrame:frameRect])) {
    return nil;
  }
  self.backgroundColor = NSColor.clearColor;
  _label = [[DEVerticallyCenteredTextField alloc] initWithFrame:CGRectZero];
  _label.textColor = NSColor.controlTextColor;
  _label.alignment = NSTextAlignmentCenter;
  _label.bordered = NO;
  _label.backgroundColor = NSColor.clearColor;
  _label.selectable = NO;
  _label.editable = NO;
  [self addSubview:_label];
  return self;
}

- (void)setTitle:(NSAttributedString *)title
{
  DSetterReturnIfEqualObjects(_title, title);
  _title = title;
  // Format our title to be center aligned in our button
  NSMutableAttributedString *const mutableString = [title mutableCopy];
  static NSParagraphStyle *paragraphStyle = nil;
  static dispatch_once_t onceToken;
  dispatch_once(&onceToken, ^{
    NSMutableParagraphStyle *const mutableStyle = [NSMutableParagraphStyle new];
    mutableStyle.alignment = NSTextAlignmentCenter;
    paragraphStyle = mutableStyle;
  });
  [mutableString addAttribute:NSParagraphStyleAttributeName value:paragraphStyle range:NSMakeRange(0, title.length)];
  _label.attributedStringValue = mutableString;
}

- (void)setSelected:(BOOL)selected
{
  self.backgroundColor = selected ? [NSColor deWashLightest] : NSColor.clearColor;
  _label.textColor = selected ? NSColor.selectedTextColor : NSColor.controlTextColor;
}

- (void)sizeToFitHeight:(CGFloat)height
{
  [_label sizeToFit];
  self.frame = {
    // Add horizontal padding
    .size = {_label.bounds.size.width + 16, height}};
  _label.frame = self.bounds;
}

@end

typedef void (^DETabChangedFn)(void);

/**
 Small wrapper for blocks that get notified when the tab switches
 */
@interface DETabChangeObserver : NSObject
@property (nonatomic, copy) DETabChangedFn callback;

- (void)notify;
@end

@implementation DETabChangeObserver
- (void)setCallback:(DETabChangedFn)callback
{
  _callback = [callback copy];
}

- (void)notify
{
  DESafeCallBlock(_callback);
}

@end

#pragma mark - DETabBarViewController

@implementation DETabBarViewController {
  __weak id<DETabBarViewControllerDelegate> _delegate;
  DETabBarStyle _style;
  NSMutableArray<NSViewController *> *_tabs;
  DEReusePool<DETabBarButton *> *_tabButtonPool;
  // Contains the buttons so we can support infinite tabs
  DEHiddenScrollerScrollView *_tabBarButtonsScrollView;
  DETahoeStyleSegmentedControl *_segmentedControl;
  NSVisualEffectView *_tabBarBlurView;
  NSMutableSet<DETabBarButton *> *_onScreenButtons;
  DEView *_dividerView;
  DEView *_contentView;
  NSColor *_tabBackgroundColor;
  NSMutableDictionary<NSNumber *, NSMutableArray<DETabChangeObserver *> *> *_tabChangeObservers;
}

- (instancetype)initWithDelegate:(id<DETabBarViewControllerDelegate>)delegate style:(DETabBarStyle)style
{
  if (!(self = [super initWithNibName:nil bundle:nil])) {
    return nil;
  }
  _delegate = delegate;
  _style = style;
  _tabs = [NSMutableArray array];
  _tabChangeObservers = [NSMutableDictionary new];
  auto __weak weakSelf = self;
  _tabButtonPool = [[DEReusePool<DETabBarButton *> alloc]
    initWithCreateBlock:^DETabBarButton *_Nonnull {
      if (const auto strongSelf = weakSelf) {
        DETabBarButton *const button = [[DETabBarButton alloc] initWithFrame:CGRectZero];
        [button addTarget:strongSelf action:@selector(_tabButtonTapped:) forControlEvents:DEControlEventMouseUpInside];
        return button;
      }
      DECReportMustFix(
        @"Failed to get a strong reference inside the pool creation block for DETabBarViewController tab buttons");
      return nil;
    }
           dequeueBlock:nil
           recycleBlock:nil];
  _onScreenButtons = [NSMutableSet set];
  _selectedTabIndex = NSNotFound;
  return self;
}

- (void)loadView
{
  self.view = [[DEView alloc] initWithFrame:CGRectZero];
}

- (void)viewDidLoad
{
  [super viewDidLoad];
  [self _prepareContentViewIfNeeded];
}

- (void)viewDidLayout
{
  [super viewDidLayout];
  // Position our tab bar
  // Content view takes up the rest
  CGFloat tabHeight = kTabBarHeight;
  // We only support additional safe insets on the top here
  const CGRect tabBarFrame = CGRectMake(0, self.view.safeAreaInsets.top, self.view.bounds.size.width, tabHeight);

  if (_useSegmentedControl) {
    _segmentedControl.frame = CGRectInset(tabBarFrame, 8, 0);
  } else {
    _tabBarBlurView.frame = tabBarFrame;
    // On Tahoe, our scroll view gets automatic insets for the floating layer list
    // but we want to add a little more padding here for breathing room
    if (@available(macOS 26.0, *)) {
      [_tabBarButtonsScrollView setContentInsets:NSEdgeInsetsMake(0, 8, 0, 8)];
    }
    _tabBarButtonsScrollView.frame = tabBarFrame;
    _tabBarButtonsScrollView.documentView.frame = {
      .size = {_tabBarButtonsScrollView.documentView.bounds.size.width, _tabBarButtonsScrollView.bounds.size.height}};
    // We need to re-layout our buttons here as well
    for (DETabBarButton *const tabButton in _onScreenButtons) {
      CGPoint origin = tabButton.frame.origin;
      [tabButton sizeToFitHeight:_tabBarButtonsScrollView.bounds.size.height];
      tabButton.frame = {origin, tabButton.bounds.size};
    }
  }
  CGFloat yOrigin = CGRectGetMaxY(tabBarFrame);
  if (_useSegmentedControl) {
    yOrigin += 8;
  }
  _dividerView.frame = CGRectMake(0, yOrigin, self.view.bounds.size.width, 1);
  if (_useSegmentedControl || _style == DETabBarStyleContentBelowTabs) {
    _contentView.frame = CGRectMake(
      0, yOrigin + 1 /* for the divider */, self.view.bounds.size.width, self.view.bounds.size.height - yOrigin);
  } else {
    _contentView.frame = self.view.bounds;
  }
}

- (void)setUseSegmentedControl:(BOOL)useSegmentedControl
{
  _useSegmentedControl = useSegmentedControl;
  [_contentView removeFromSuperview];
  _contentView = nil;
  [self _prepareContentViewIfNeeded];
}

- (void)setTabBackgroundColor:(NSColor *)tabBackgroundColor
{
  _tabBackgroundColor = tabBackgroundColor;
  if (_tabBarButtonsScrollView) {
    _tabBarButtonsScrollView.backgroundColor = tabBackgroundColor;
  }
}

- (void)_prepareContentViewIfNeeded
{
  if (_contentView) {
    return;
  }
  // Content view is first as the tabs could be rendered above with translucency
  _contentView = [[DEView alloc] initWithFrame:CGRectZero];
  [self.view addSubview:_contentView];
  if (_useSegmentedControl) {
    _segmentedControl = [[DETahoeStyleSegmentedControl alloc] initWithFrame:CGRectZero];
    _segmentedControl.action = @selector(_segmentChanged:);
    _segmentedControl.target = self;
    _segmentedControl.segmentStyle = NSSegmentStyleRounded;
    [self.view addSubview:_segmentedControl];
  } else {
    _tabBarButtonsScrollView = [[DEHiddenScrollerScrollView alloc] initWithFrame:CGRectZero];
    DEView *const documentView = [[DEView alloc] initWithFrame:CGRectZero];
    documentView.backgroundColor = NSColor.clearColor;
    _tabBarButtonsScrollView.drawsBackground = YES;
    _tabBarButtonsScrollView.backgroundColor = _tabBackgroundColor;
    _tabBarButtonsScrollView.documentView = documentView;
    _tabBarButtonsScrollView.hasHorizontalScroller = YES;
    _tabBarButtonsScrollView.hasVerticalScroller = NO;
    _tabBarButtonsScrollView.verticalScrollElasticity = NSScrollElasticityNone;
    _tabBarButtonsScrollView.automaticallyAdjustsContentInsets = NO;
    // Only supported for the scrollview version
    if (_style == DETabBarStyleContentTranslucency) {
      _tabBarBlurView = [[NSVisualEffectView alloc] initWithFrame:_tabBarButtonsScrollView.bounds];
      _tabBarBlurView.material = NSVisualEffectMaterialMenu;
      _tabBarBlurView.blendingMode = NSVisualEffectBlendingModeWithinWindow;
      [self.view addSubview:_tabBarBlurView];
    }
    [self.view addSubview:_tabBarButtonsScrollView];
  }
  _dividerView = [[DEView alloc] initWithFrame:CGRectZero];
  _dividerView.backgroundColor = deColorOr([NSColor quaternaryLabelColor], [NSColor deUIBlack05]);
  _dividerView.hidden = _useSegmentedControl;
  [self.view addSubview:_dividerView];
}

#pragma mark - Safe Area Insets

- (void)setAutomaticallyAdjustSafeAreaInsets:(BOOL)automaticallyAdjustSafeAreaInsets
{
  DSetterReturnIfSameValue(_automaticallyAdjustSafeAreaInsets, automaticallyAdjustSafeAreaInsets);
  _automaticallyAdjustSafeAreaInsets = automaticallyAdjustSafeAreaInsets;
  [_contentView removeFromSuperview];
  if (automaticallyAdjustSafeAreaInsets) {
    _contentView = [DESafeAreaContainerView new];
    [self.view addSubview:_contentView];
  } else {
    _contentView = [DEView new];
    [self.view addSubview:_contentView];
  }
}

#pragma mark - Tab API

- (void)selectTabAtIndex:(NSUInteger)index
{
  [self _transitionSelectionTo:index];
}

- (void)addTabViewController:(__kindof NSViewController *)viewController
{
  // Our view may not have loaded yet so we need to ensure we're setup properly
  [self _prepareContentViewIfNeeded];
  [_tabs addObject:viewController];
  [self addChildViewController:viewController];
  NSView *const view = viewController.view;
  view.autoresizingMask = NSViewWidthSizable | NSViewHeightSizable;
  [_contentView addSubview:view];
  [_delegate tabViewController:self didAddTabWithViewController:viewController];
  [self _transitionSelectionTo:_tabs.count - 1];
}

- (void)removeTabViewController:(__kindof NSViewController *)viewController
{
  [_tabs removeObject:viewController];
  [viewController.view removeFromSuperview];
  [viewController removeFromParentViewController];
  if (_tabs.count == 0) {
    [self _transitionSelectionTo:NSNotFound];
  }
  [_delegate tabViewController:self didRemoveTabWithViewController:viewController];
  // We just removed this view controller so we don't want this
  // method to try and hide our view as it no longer exists
  [self _transitionSelectionTo:_tabs.count - 1 justRemovedContent:YES];
}

- (void)removeFirstTabViewControllerPassingTest:(BOOL (^)(__kindof NSViewController *const viewController))test
{
  NSViewController *toRemove = nil;
  for (NSViewController *tabController in _tabs) {
    if (test(tabController)) {
      toRemove = tabController;
      break;
    }
  }
  if (toRemove) {
    [self removeTabViewController:toRemove];
  }
}

- (NSUInteger)tabBarTopInset
{
  return kTabBarHeight + 1; // Account for divider
}

- (NSViewController *)currentTabViewController
{
  if (_selectedTabIndex == NSNotFound) {
    return nil;
  }
  return _tabs[_selectedTabIndex];
}

- (void)invalidateTitles
{
  [self _layoutTabButtons];
}

- (void)notifyWhenTabWithIndex:(NSUInteger)index isSelected:(void (^)())callback
{
  DETabChangeObserver *const observer = [DETabChangeObserver new];
  observer.callback = callback;
  NSMutableArray<DETabChangeObserver *> *observers = _tabChangeObservers[@(index)];
  if (!observers) {
    observers = [NSMutableArray new];
    _tabChangeObservers[@(index)] = observers;
  }
  [observers addObject:observer];
}

- (void)_flushTabChangeObserversForIndex:(NSUInteger)index
{
  NSMutableArray<DETabChangeObserver *> *const observers = _tabChangeObservers[@(index)];
  for (DETabChangeObserver *obs in observers) {
    [obs notify];
  }
  _tabChangeObservers[@(index)] = nil;
}

#pragma mark - Tab Layout/Actions

- (void)_segmentChanged:(NSSegmentedControl *)segmentControl
{
  [self _transitionSelectionTo:segmentControl.selectedSegment justRemovedContent:NO];
  // Notify our delegate
  [_delegate tabViewController:self didSelectTabAtIndex:segmentControl.selectedSegment];
}

- (void)_transitionSelectionTo:(NSUInteger)selection
{
  [self _transitionSelectionTo:selection justRemovedContent:NO];
}

- (void)_transitionSelectionTo:(NSUInteger)selection justRemovedContent:(BOOL)justRemovedContent
{
  // Notify observers that this tab was switched to
  [self _flushTabChangeObserversForIndex:selection];

  // Mark the old tab view as dissapearing if we have an active view
  if (!justRemovedContent && _selectedTabIndex != NSNotFound) {
    _tabs[_selectedTabIndex].view.hidden = YES;
  }

  // Update our state and re-flow our tab buttons
  _selectedTabIndex = selection;
  if (selection < _segmentedControl.segmentCount) {
    _segmentedControl.selectedSegment = selection;
  }
  [self _layoutTabButtons];

  // Show our new view if we have a valid tab
  if (_selectedTabIndex != NSNotFound) {
    NSView *const view = _tabs[_selectedTabIndex].view;
    view.frame = _contentView.bounds;
    view.hidden = NO;
  }
}

- (void)_layoutTabButtons
{
  if (_useSegmentedControl) {
    [_segmentedControl setSegmentCount:_tabs.count];
    NSUInteger index = 0;
    for (NSViewController *const tab in _tabs) {
      NSAttributedString *tabTitle;
      if (const id<DETabBarSurfaceUsesAttributedTitle> attributedTab =
            DESafeCastToProtocol(tab, DETabBarSurfaceUsesAttributedTitle)) {
        tabTitle = [attributedTab attributedTitleForSelected:index == _selectedTabIndex];
      } else {
        tabTitle =
          [[NSAttributedString alloc] initWithString:tab.title ?: @""
                                          attributes:@{
                                            NSFontAttributeName : [NSFont labelFontOfSize:NSFont.labelFontSize],
                                            NSForegroundColorAttributeName : NSColor.labelColor
                                          }];
      }
      [_segmentedControl setAttributedStringLabel:tabTitle forSegment:index];
      index++;
    }
    if (_selectedTabIndex < _segmentedControl.segmentCount) {
      _segmentedControl.selectedSegment = _selectedTabIndex;
    }
    return;
  }
  for (DETabBarButton *const tabButton in _onScreenButtons) {
    [_tabButtonPool recycleObject:tabButton];
    [tabButton removeFromSuperview];
  }
  [_onScreenButtons removeAllObjects];
  CGFloat xOffset = 0.f;
  NSUInteger index = 0;
  for (NSViewController *const tab in _tabs) {
    DETabBarButton *const button = [_tabButtonPool dequeueObject];
    button.tabIndex = index;
    button.selected = (_selectedTabIndex == index);
    if (const id<DETabBarSurfaceUsesAttributedTitle> attributedTab =
          DESafeCastToProtocol(tab, DETabBarSurfaceUsesAttributedTitle)) {
      button.title = [attributedTab attributedTitleForSelected:index == _selectedTabIndex];
    } else {
      button.title = [[NSAttributedString alloc] initWithString:tab.title ?: @""];
    }
    [button sizeToFitHeight:_tabBarButtonsScrollView.bounds.size.height];
    button.frame = {{xOffset, 0}, button.bounds.size};
    [_tabBarButtonsScrollView.documentView addSubview:button];
    [_onScreenButtons addObject:button];
    xOffset += button.bounds.size.width;
    index++;
  }
  _tabBarButtonsScrollView.documentView.frame = {.size = {xOffset, _tabBarButtonsScrollView.bounds.size.height}};
}

- (void)_tabButtonTapped:(DETabBarButton *)button
{
  [self _transitionSelectionTo:button.tabIndex];
  // Notify our delegate
  [_delegate tabViewController:self didSelectTabAtIndex:button.tabIndex];
}

@end

@implementation NSViewController (DETabBarViewController)

- (DETabBarViewController *)tabBarViewController
{
  // Walk the responder chain until we find the tab bar controller
  NSResponder *nextResponder = self.nextResponder;
  while (nextResponder) {
    if ([nextResponder isKindOfClass:DETabBarViewController.class]) {
      return (DETabBarViewController *)nextResponder;
    }
    nextResponder = nextResponder.nextResponder;
  }
  return nil;
}

@end
