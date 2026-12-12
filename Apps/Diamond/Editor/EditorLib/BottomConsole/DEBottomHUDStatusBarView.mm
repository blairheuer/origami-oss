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

#import "DEBottomHUDStatusBarView.h"

#import <DEReportObjC/DEReportObjC.h>
#import <DYDesktop/DYImageButton.h>
#import <DYDesktop/DYLabel.h>
#import <DYLayout/DYContainer.h>
#import <DYLayout/DYLayout.h>
#import <DYLayout/DYNode.h>
#import <DYLayout/DYSize.h>
#import <DesktopUIUtils/NSImage+Color.h>
#import <EditorUtils/DEEditorDefines.h>
#import <EditorUtils/NSBundle+ImageLoading.h>
#import <OrigamiStyles/NSColor+DEColors.h>
#import <DiamondPreferences/DEPreferences.h>
#import <Utils/NSString+DAdditions.h>

static const CGFloat DEToggleDrawerButtonWidth = 34.0;
static const CGFloat DECircularToggleButtonWidth = 25.0;
static const CGFloat DEToggleButtonHeight = DEStatusBarHeight;
static const CGFloat DECircularToggleButtonIconSize = 16.0;
static const CGFloat DETabButtonMinWidth = 60.0;
static const CGFloat DETabButtonHorizontalPadding = 7.0;
static const CGFloat DETabButtonHeight = DEStatusBarHeight;
static const CGFloat DETabSeparatorWidth = 1.0;
static NSString *const kDELoopCountsButtonType = @"LoopCounts";
static NSString *const kDEPerformanceGaugeButtonType = @"PerformanceGauge";
static NSString *const kDEHoverBorderName = @"hoverBorder";
static NSString *const kDEButtonTypeKey = @"buttonType";

@interface DEBottomHUDStatusBarView () <NSGestureRecognizerDelegate>
@end

@implementation DEBottomHUDStatusBarView {
  DYView *_rootView;
  DYContainer *_root;
  DYImageButton *_toggleDrawerButton;
  NSArray<DYImageButton *> *_tabButtons;
  NSArray<DYView *> *_separators;
  DYImageButton *_loopCountsButton;
  DYImageButton *_performanceGaugeView;
  DYLabel *_fpsLabel;
  DYImageButton *_performanceGaugeButton;
  DYContainer *_tabButtonsContainer; // Contains tab buttons and separators between them
  id _assetManagerObserver;
  NSUInteger _assetManagerTabIndex;
  NSUInteger _assetManagerNodeIndex;
}

- (instancetype)initWithSurfaces:(NSArray<NSViewController<DEBottomHUDSurface> *> *)surfaces
{
  self = [super initWithFrame:NSZeroRect];
  if (!self) {
    return nil;
  }

  auto __weak weakSelf = self;
  _assetManagerObserver =
    [[NSNotificationCenter defaultCenter] addObserverForName:DEAssetManagerDocumentSizeChangedNotification
                                                      object:nil
                                                       queue:nil
                                                  usingBlock:^(NSNotification *_Nonnull notification) {
                                                    [weakSelf _updateAssetManagerTabButton];
                                                  }];

  self.backgroundColor = [NSColor deStatusBarBackground];

  _rootView = [DYView new];
  _root = [DYContainer newWithView:_rootView];
  _root.size = [DYSize W:DYDimension.Grow H:[DYDimension Fixed:DEStatusBarHeight]];
  _root.direction = DYContainerDirectionHorizontal;
  _root.alignment = DYAlignmentCenter;
  _root.horizontalSpacing = [DYSpacing Between];
  [self addSubview:_rootView];

  _tabButtonsContainer = [self _createTabButtons:surfaces];

  DYView *const toggleButtonsContainerView = [DYView new];
  toggleButtonsContainerView.wantsLayer = YES;
  toggleButtonsContainerView.layer.masksToBounds = NO;
  DYContainer *const toggleButtonsContainer = [DYContainer newWithView:toggleButtonsContainerView];
  toggleButtonsContainer.direction = DYContainerDirectionHorizontal;
  toggleButtonsContainer.alignment = DYAlignmentCenter;
  DYNode *const loopCountsButtonNode = [self _createLoopCountsButton];
  DYNode *const performanceGaugeNode = [self _createPerformanceGaugeButton];
  DYNode *const toggleDrawerButtonNode = [self _createToggleDrawerButton];
  DYNode *const fpsCounterNode = [self _createFPSCounter];

  [_root addChild:_tabButtonsContainer];
  [toggleButtonsContainer addChild:loopCountsButtonNode];
  [toggleButtonsContainer addChild:performanceGaugeNode];
  [toggleButtonsContainer addChild:fpsCounterNode];
  [toggleButtonsContainer addChild:toggleDrawerButtonNode];
  [_root addChild:toggleButtonsContainer];

  NSClickGestureRecognizer *const emptyClickRecognizer =
    [[NSClickGestureRecognizer alloc] initWithTarget:self action:@selector(_toggleDrawer:)];
  emptyClickRecognizer.delegate = self;
  [self addGestureRecognizer:emptyClickRecognizer];

  return self;
}

- (void)setFrame:(NSRect)frame
{
  [super setFrame:frame];
  _root.size = [DYSize fromCGSize:self.bounds.size];
  [_root setNeedsLayout];
}

- (void)viewDidChangeEffectiveAppearance
{
  [super viewDidChangeEffectiveAppearance];
  self.backgroundColor = [NSColor deStatusBarBackground];
}

- (BOOL)gestureRecognizerShouldBegin:(NSGestureRecognizer *)gestureRecognizer
{
  NSView *const clickedView = [self hitTest:[gestureRecognizer locationInView:self.superview]];
  return clickedView == _rootView;
}

- (DYContainer *)_createTabButtons:(NSArray<NSViewController<DEBottomHUDSurface> *> *)surfaces
{
  DYView *const containerView = [DYView new];
  DYContainer *const tabButtonsContainer = [DYContainer newWithView:containerView];
  tabButtonsContainer.direction = DYContainerDirectionHorizontal;
  tabButtonsContainer.alignment = DYAlignmentCenter;

  NSMutableArray<DYImageButton *> *tabButtons = [NSMutableArray array];
  NSMutableArray<DYView *> *separators = [NSMutableArray array];
  for (NSUInteger i = 0; i < surfaces.count; i++) {
    NSViewController<DEBottomHUDSurface> *const surface = surfaces[i];

    NSImage *const tabIcon = surface.tabIcon;
    if (tabIcon == nil) {
      DEReportMustFix(@"Tab icon not found for surface: %@", surface.title);
    }
    DYImageButton *const tabButton = [DYImageButton buttonWithImage:tabIcon
                                                             target:self
                                                             action:@selector(_tabSelected:)];
    tabButton.contentTintColor = [NSColor textColor];
    tabButton.bordered = NO;
    tabButton.wantsLayer = YES;

    CGFloat tabButtonNodeWidth;
    // If Asset Manager surface, add assets size to tab button
    if ([surface isKindOfClass:NSClassFromString(@"DEAssetManagerHUDController")]) {
      NSString *const assetsSize = [NSString stringFromBytes:surface.assetsTotalSize];
      tabButton.title = [NSString stringWithFormat:NSLocalizedString(@" %@", @"Label showing asset size"), assetsSize];
      tabButton.imagePosition = NSImageLeft;
      tabButton.imageHugsTitle = YES;
      const CGFloat originalWidth = [tabButton intrinsicContentSize].width;
      tabButtonNodeWidth = originalWidth + (DETabButtonHorizontalPadding * 2);

      // Save tab button index for asset size updates
      _assetManagerTabIndex = i;
      _assetManagerNodeIndex = tabButtonsContainer.children.count;
    } else {
      tabButtonNodeWidth = DETabButtonMinWidth;
    }
    [tabButtons addObject:tabButton];

    const auto tabButtonNode = [DYNode newWithView:tabButton];
    tabButtonNode.size = [DYSize W:[DYDimension Fixed:tabButtonNodeWidth] H:[DYDimension Fixed:DETabButtonHeight]];
    [tabButtonsContainer addChild:tabButtonNode];

    // Create separators between tab buttons
    DYView *const separator = [DYView new];
    separator.backgroundColor = [NSColor clearColor];
    [separators addObject:separator];

    DYNode *const separatorNode = [DYNode newWithView:separator];
    separatorNode.size = [DYSize W:[DYDimension Fixed:DETabSeparatorWidth] H:[DYDimension Fixed:DETabButtonHeight]];
    [tabButtonsContainer addChild:separatorNode];
  }

  _separators = [separators copy];
  _tabButtons = [tabButtons copy];
  return tabButtonsContainer;
}

- (DYNode *)_createToggleDrawerButton
{
  _toggleDrawerButton =
    [DYImageButton buttonWithImage:[[self.class bundleImageNamed:@"chevronUp"] tintWithColor:[NSColor deTextPrimary]]
                            target:self
                            action:@selector(_toggleDrawer:)];
  _toggleDrawerButton.bordered = NO;
  [_toggleDrawerButton setButtonType:NSButtonTypeToggle];
  [_toggleDrawerButton
    setAlternateImage:[[self.class bundleImageNamed:@"chevronDown"] tintWithColor:[NSColor deTextPrimary]]];

  const auto toggleDrawerButtonNode = [DYNode newWithView:_toggleDrawerButton];
  toggleDrawerButtonNode.size = [DYSize W:[DYDimension Fixed:DEToggleDrawerButtonWidth]
                                        H:[DYDimension Fixed:DEToggleButtonHeight]];

  return toggleDrawerButtonNode;
}

- (DYNode *)_createLoopCountsButton
{
  NSImage *const loopImage = [NSImage imageWithSystemSymbolName:@"number.circle.fill"
                                       accessibilityDescription:@"Loop Counter button icon"];
  if (loopImage == nil) {
    DEReportMustFix(@"Image not found for loop counts button in Bottom HUD");
  }
  _loopCountsButton = [DYImageButton buttonWithImage:loopImage target:self action:@selector(_toggleLoopCounts:)];
  _loopCountsButton.symbolConfiguration =
    [NSImageSymbolConfiguration configurationWithPointSize:DECircularToggleButtonIconSize weight:NSFontWeightRegular];
  _loopCountsButton.bordered = NO;
  _loopCountsButton.toolTip = NSLocalizedString(@"Toggle Loop Counts", @"");
  NSButtonCell *cell = _loopCountsButton.cell; // disable highlighting on mouseDown
  [cell setHighlightsBy:0];
  [_loopCountsButton setContentTintColor:DEPreferences.showPatchLoopCounts ? [NSColor deLoopIndicatorBackgroundColor]
                                                                           : [NSColor deTextTertiary]];

  NSTrackingArea *const trackingArea = [[NSTrackingArea alloc]
    initWithRect:_loopCountsButton.frame
         options:(NSTrackingMouseEnteredAndExited | NSTrackingActiveAlways | NSTrackingInVisibleRect)
           owner:self
        userInfo:@{kDEButtonTypeKey : kDELoopCountsButtonType}];
  [_loopCountsButton addTrackingArea:trackingArea];

  DYNode *const loopCountsButtonNode = [DYNode newWithView:_loopCountsButton];
  loopCountsButtonNode.size = [DYSize W:[DYDimension Fixed:DECircularToggleButtonWidth]
                                      H:[DYDimension Fixed:DEToggleButtonHeight]];

  return loopCountsButtonNode;
}

- (DYNode *)_createPerformanceGaugeButton
{
  NSImage *const perfGaugeImage = [NSImage imageWithSystemSymbolName:@"circle.lefthalf.filled"
                                            accessibilityDescription:@"Performance Gauge button icon"];
  if (perfGaugeImage == nil) {
    DEReportMustFix(@"Image not found for performance gauge button in Bottom HUD");
  }
  _performanceGaugeButton = [DYImageButton buttonWithImage:perfGaugeImage
                                                    target:self
                                                    action:@selector(_togglePerformanceGauge:)];
  _performanceGaugeButton.symbolConfiguration =
    [NSImageSymbolConfiguration configurationWithPointSize:DECircularToggleButtonIconSize weight:NSFontWeightRegular];
  _performanceGaugeButton.bordered = NO;
  _performanceGaugeButton.toolTip = NSLocalizedString(@"Toggle Patch/Layer Performance Gauge", @"");

  NSButtonCell *cell = _performanceGaugeButton.cell; // disable highlighting on mouseDown
  [cell setHighlightsBy:0];
  [_performanceGaugeButton
    setContentTintColor:DEPreferences.showPatchPerformance ? [NSColor deTextPrimary] : [NSColor deTextTertiary]];

  NSTrackingArea *const trackingArea = [[NSTrackingArea alloc]
    initWithRect:_performanceGaugeButton.frame
         options:(NSTrackingMouseEnteredAndExited | NSTrackingActiveAlways | NSTrackingInVisibleRect)
           owner:self
        userInfo:@{kDEButtonTypeKey : kDEPerformanceGaugeButtonType}];
  [_performanceGaugeButton addTrackingArea:trackingArea];

  DYNode *const performanceGaugeNode = [DYNode newWithView:_performanceGaugeButton];
  performanceGaugeNode.size = [DYSize W:[DYDimension Fixed:DECircularToggleButtonWidth]
                                      H:[DYDimension Fixed:DEToggleButtonHeight]];

  return performanceGaugeNode;
}

- (DYNode *)_createFPSCounter
{
  NSAttributedString *const initString =
    [[NSAttributedString alloc] initWithString:NSLocalizedString(@"-- FPS", @"FPS Count") attributes:_fpsAttrs()];
  _fpsLabel = [[DYLabel alloc] initWithAttributedString:initString];
  DYNode *const fpsCounterNode = [DYNode newWithView:_fpsLabel];
  fpsCounterNode.size = [DYSize W:[DYDimension Fixed:65] H:DYDimension.Auto];

  return fpsCounterNode;
}

- (void)_toggleDrawer:(id)sender
{
  [self.delegate statusBarViewDidToggleDrawer:self];
}

- (void)_toggleLoopCounts:(id)sender
{
  DEPreferences.showPatchLoopCounts = !DEPreferences.showPatchLoopCounts;
  [_loopCountsButton setContentTintColor:DEPreferences.showPatchLoopCounts ? [NSColor deLoopIndicatorBackgroundColor]
                                                                           : [NSColor deTextTertiary]];
}

- (void)_togglePerformanceGauge:(id)sender
{
  DEPreferences.showPatchPerformance = !DEPreferences.showPatchPerformance;
  [_performanceGaugeButton
    setContentTintColor:DEPreferences.showPatchPerformance ? [NSColor deTextPrimary] : [NSColor deTextTertiary]];
}

- (void)_tabSelected:(id)sender
{
  NSUInteger index = [_tabButtons indexOfObject:sender];
  if (index == NSNotFound) {
    DEReportWarning(@"Failed to find the right tab index for button: %@", sender);
    return;
  }
  [self.delegate statusBarView:self didSelectTabAtIndex:index];
}

- (void)_deselectTabButton:(NSUInteger)index
{
  if (index == NSNotFound || index >= _tabButtons.count || index >= _separators.count) {
    return;
  }
  _tabButtons[index].layer.backgroundColor = nil;
  // Disable separator
  if (index > 0) {
    _separators[index - 1].backgroundColor = [NSColor clearColor];
  }
  _separators[index].backgroundColor = [NSColor clearColor];
}

- (void)_selectTabButton:(NSUInteger)index
{
  if (index == NSNotFound || index >= _tabButtons.count || index >= _separators.count) {
    return;
  }
  [self.effectiveAppearance performAsCurrentDrawingAppearance:^{
    _tabButtons[index].layer.backgroundColor = [NSColor deWashLightest].CGColor;
  }];
  // Display bordering separator
  if (index > 0) {
    _separators[index - 1].backgroundColor = [NSColor separatorColor];
  }
  _separators[index].backgroundColor = [NSColor separatorColor];
}

- (void)_updateAssetManagerTabButton
{
  if (_assetManagerTabIndex != NSNotFound && _assetManagerNodeIndex != NSNotFound &&
      _assetManagerTabIndex < _tabButtons.count && _assetManagerNodeIndex < _tabButtonsContainer.children.count) {
    DYImageButton *const tabButton = _tabButtons[_assetManagerTabIndex];

    const NSUInteger assetsSize = [self.delegate getAssetsTotalSizeOfSurfaceAtIndex:_assetManagerTabIndex];
    NSString *const assetsSizeString = [NSString stringFromBytes:assetsSize];
    tabButton.title =
      [NSString stringWithFormat:NSLocalizedString(@" %@", @"Label showing asset size"), assetsSizeString];
    tabButton.imagePosition = NSImageLeft;
    tabButton.imageHugsTitle = YES;

    const CGFloat originalWidth = [tabButton intrinsicContentSize].width;
    const CGFloat tabButtonNodeWidth = originalWidth + (DETabButtonHorizontalPadding * 2);

    DYNode *const buttonNode = _tabButtonsContainer.children[_assetManagerNodeIndex];
    buttonNode.size = [DYSize W:[DYDimension Fixed:tabButtonNodeWidth] H:[DYDimension Fixed:DETabButtonHeight]];
  }
}

- (void)_showHoverForButton:(NSView *)button
{
  button.wantsLayer = YES;
  button.layer.masksToBounds = NO;

  CAShapeLayer *const borderLayer = [CAShapeLayer layer];
  borderLayer.name = kDEHoverBorderName;

  const CGFloat centerX = (DECircularToggleButtonWidth / 2);
  const CGFloat centerY = (DEToggleButtonHeight / 2);
  const CGFloat circleRadius = DECircularToggleButtonIconSize / 2;
  const CGFloat borderWidth = 4.0;
  const CGFloat drawRadius = circleRadius + (borderWidth / 2.0);

  const CGMutablePathRef path = CGPathCreateMutable();
  CGPathAddArc(path, NULL, centerX, centerY, drawRadius, 0, 2 * M_PI, YES);

  borderLayer.path = path;
  borderLayer.fillColor = [NSColor clearColor].CGColor;
  borderLayer.strokeColor = [NSColor deUIBlack10].CGColor;
  borderLayer.lineWidth = borderWidth;

  CGPathRelease(path);

  [button.layer addSublayer:borderLayer];
}

- (void)_hideHoverForButton:(NSView *)button
{
  for (CALayer *layer in button.layer.sublayers) {
    if ([layer.name isEqualToString:kDEHoverBorderName]) {
      [layer removeFromSuperlayer];
      break;
    }
  }
}

static NSDictionary<NSAttributedStringKey, id> *_fpsAttrs()
{
  NSMutableParagraphStyle *const paragraphStyle = [NSMutableParagraphStyle new];
  paragraphStyle.alignment = NSTextAlignmentCenter;
  static NSDictionary<NSAttributedStringKey, id> *attrs;
  static dispatch_once_t onceToken;
  dispatch_once(&onceToken, ^{
    attrs = @ {
      NSFontAttributeName : [NSFont monospacedSystemFontOfSize:NSFont.systemFontSize weight:NSFontWeightRegular],
      NSForegroundColorAttributeName : NSColor.textColor,
      NSParagraphStyleAttributeName : paragraphStyle
    };
  });
  return attrs;
}

- (void)mouseEntered:(NSEvent *)event
{
  NSString *const buttonType = [event trackingArea].userInfo[kDEButtonTypeKey];
  if ([buttonType isEqualToString:kDELoopCountsButtonType]) {
    [self _showHoverForButton:_loopCountsButton];
  } else if ([buttonType isEqualToString:kDEPerformanceGaugeButtonType]) {
    [self _showHoverForButton:_performanceGaugeButton];
  }
}

- (void)mouseExited:(NSEvent *)event
{
  NSString *const buttonType = [event trackingArea].userInfo[kDEButtonTypeKey];
  if ([buttonType isEqualToString:kDELoopCountsButtonType]) {
    [self _hideHoverForButton:_loopCountsButton];
  } else if ([buttonType isEqualToString:kDEPerformanceGaugeButtonType]) {
    [self _hideHoverForButton:_performanceGaugeButton];
  }
}

- (void)selectTabAtIndex:(NSUInteger)index
{
  [self deselectAllTabs];
  [self _selectTabButton:index];
}

- (void)deselectAllTabs
{
  for (NSUInteger i = 0; i < _tabButtons.count; i++) {
    [self _deselectTabButton:i];
  }
}

- (void)setToggleButtonExpanded:(BOOL)expanded
{
  _toggleDrawerButton.state = expanded ? NSControlStateValueOn : NSControlStateValueOff;
}

- (void)updateFPSLabelUI:(NSUInteger)fpsNumber
{
  if (_fpsLabel) {
    _fpsLabel.attributedString =
      [[NSAttributedString alloc] initWithString:[NSString stringWithFormat:@"%lu FPS", fpsNumber]
                                      attributes:_fpsAttrs()];
  }
}

@end
