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

#import "DEPatchUpgradeComparisonView.h"

#import <DEReportObjC/DEReportObjC.h>
#import <DYDesktop/DYContainerView.h>
#import <DYDesktop/DYContainerView+Subclass.h>
#import <DYDesktop/DYImageView.h>
#import <DYDesktop/DYLabel.h>
#import <DYLayout/DYLayout.h>
#import <EngineTypeAdapter/objc_interop.h>
#import <Inspector/DECheckerboardLayer.h>
#import <Model/DEColorStyleModel.h>
#import <OrigamiStyles/NSColor+DEColors.h>
#import <Renderer/DRTextLayer.h>
#import <Utils/DESafeAccess.h>
#import <ViewUtils/DELayerUtils.h>

static const NSUInteger kDELabelPadding = 4;
static const NSUInteger kDELabelWidth = 54;
static const NSUInteger kDELabelHeight = 22;
static const NSUInteger kDELabelTextNudgeBottom = 1;
static const NSUInteger kDEViewPadding = 8;
static const NSUInteger kDEComparisonViewWidth = 241;
static const NSUInteger kDEColoredSquareRadius = 8;
static const NSUInteger kDEColoredSquareSize = 80;

@implementation DEPatchUpgradeComparisonView {
  DECheckerboardLayer *_checkerboardLayer;
  CALayer *_grayLayer;

  DYContainer *_currentViewContainer;
  DYView *_currentView;

  DYContainer *_updateViewContainer;
  DYView *_updateView;

  DYView *_divider;
}

- (instancetype)init
{
  return [self initWithFrame:NSZeroRect];
}

- (instancetype)initWithFrame:(NSRect)frameRect
{
  self = [super initWithFrame:frameRect];
  if (!self) {
    return nil;
  }

  self.root.direction = DYContainerDirectionHorizontal;
  self.root.size = [DYSize W:DYDimension.Auto H:[DYDimension Percentage:100]];
  self.root.alignment = DYAlignmentTopLeft;

  // checkerboard layer
  _checkerboardLayer = [[DECheckerboardLayer alloc] init];
  [self setCheckerboardBackground];
  _checkerboardLayer.componentSize = 5;
  [_checkerboardLayer de_disableActions];
  [self.rootView.layer addSublayer:_checkerboardLayer];
  _checkerboardLayer.hidden = YES;

  // gray layer
  _grayLayer = [CALayer new];
  _grayLayer.backgroundColor = [NSColor fbePatchUpgradeGrayLayerBackground].CGColor;
  [self.rootView.layer addSublayer:_grayLayer];
  _grayLayer.hidden = NO;

  // current view on left
  _currentView = [DYView new];
  _currentViewContainer = [DYContainer newWithView:_currentView];
  _currentViewContainer.direction = DYContainerDirectionVertical;
  _currentViewContainer.size = [DYSize W:[DYDimension Fixed:kDEComparisonViewWidth] H:[DYDimension Percentage:100]];
  _currentViewContainer.alignment = DYAlignmentCenter;
  _currentViewContainer.paddings = [DYEdgeInsets Same:kDEViewPadding];
  _currentView.wantsLayer = YES;

  [self.root addChild:_currentViewContainer];
  [self _addCurrentLabel];

  // center divider
  _divider = [DYView new];
  DYNode *dividerNode = [DYNode newWithView:_divider];
  dividerNode.size = [DYSize W:[DYDimension Fixed:1] H:[DYDimension Percentage:100]];
  [self.root addChild:dividerNode];

  // update view on right
  _updateView = [DYView new];
  _updateViewContainer = [DYContainer newWithView:_updateView];
  _updateViewContainer.size = [DYSize W:[DYDimension Fixed:kDEComparisonViewWidth] H:[DYDimension Percentage:100]];
  _updateViewContainer.direction = DYContainerDirectionVertical;
  _updateViewContainer.alignment = DYAlignmentCenter;
  _updateViewContainer.paddings = [DYEdgeInsets Same:kDEViewPadding];
  _updateView.wantsLayer = YES;
  [self.root addChild:_updateViewContainer];
  [self _addUpdateLabel];

  return self;
}

- (void)layout
{
  [super layout];
  _checkerboardLayer.frame = self.bounds;
  _grayLayer.frame = self.bounds;
}

- (void)viewDidChangeEffectiveAppearance
{
  [self setCheckerboardBackground];
  for (CALayer *layer in _currentView.layer.sublayers) {
    if (DRTextLayer *textLayer = DESafeCastToClass(layer, DRTextLayer)) {
      [self setTextLayerColor:textLayer];
    }
  }
  for (CALayer *layer in _updateView.layer.sublayers) {
    if (DRTextLayer *textLayer = DESafeCastToClass(layer, DRTextLayer)) {
      [self setTextLayerColor:textLayer];
    }
  }
}

- (void)setCheckerboardBackground
{
  if ([NSColor deIsDarkMode]) {
    _checkerboardLayer.primaryColor = [NSColor deWashLightDarkMode];
    _checkerboardLayer.secondaryColor = [NSColor deWashLightestDarkMode];
  } else {
    _checkerboardLayer.primaryColor = [NSColor deWashLightLightMode];
    _checkerboardLayer.secondaryColor = [NSColor deWashLightestLightMode];
  }
}

- (void)setTextLayerColor:(DRTextLayer *)textLayer
{
  if ([NSColor deIsDarkMode]) {
    textLayer.color = [NSColor deUIBlack85DarkMode];
  } else {
    textLayer.color = [NSColor deUIBlack85LightMode];
  }
}

- (void)setBackgroundLayerForType:(DEComparisonContentType)type
{
  switch (type) {
    case DEComparisonContentLayer:
    case DEComparisonContentStyle:
      _checkerboardLayer.hidden = NO;
      _grayLayer.hidden = YES;
      _divider.backgroundColor = [NSColor deUIBlack15];
      break;
    case DEComparisonContentPatch:
      _checkerboardLayer.hidden = YES;
      _grayLayer.hidden = NO;
      _divider.backgroundColor = [NSColor fbePatchUpgradeGrayLayerDividerColor];
      break;
    default:
      DE_SWITCH_UNEXPECTED_VALUE_REPORT(DEComparisonContentType, type);
      break;
  }
}

- (void)clearComparisonView
{
  [self _clearSubviewsInParentViewContainer:_currentViewContainer];
  [self _clearSubviewsInParentViewContainer:_updateViewContainer];

  _currentView.layer.sublayers = nil;
  _updateView.layer.sublayers = nil;

  [self _setNoPreviewTextForViewContainer:_currentViewContainer];
  [self _setNoPreviewTextForViewContainer:_updateViewContainer];

  [self _addCurrentLabel];
  [self _addUpdateLabel];
}

- (void)setCurrentImage:(nullable DRImage *)current
{
  [self _clearSubviewsInParentViewContainer:_currentViewContainer];
  [self _placeDRImage:current inViewContainer:_currentViewContainer];
  [self _addCurrentLabel];
}

- (void)setUpdateImage:(nullable DRImage *)update
{
  [self _clearSubviewsInParentViewContainer:_updateViewContainer];
  [self _placeDRImage:update inViewContainer:_updateViewContainer];
  [self _addUpdateLabel];
}

- (void)_placeDRImage:(nullable DRImage *)image inViewContainer:(DYContainer *)viewContainer
{
  if (image && image.CGImage) {
    DYImageView *viewRender =
      [DYImageView imageViewWithImage:[[NSImage alloc] initWithCGImage:image.CGImage
                                                                  size:CGSizeMake(CGImageGetWidth(image.CGImage),
                                                                                  CGImageGetHeight(image.CGImage))]];
    DYNode *viewRenderNode = [DYNode newWithView:viewRender];
    viewRenderNode.size = [DYSize W:DYDimension.Grow H:DYDimension.Grow];
    [viewContainer addChild:viewRenderNode];
  } else {
    [self _setNoPreviewTextForViewContainer:viewContainer];
  }
}

- (void)setCurrentPatch:(nullable NSImage *)current
{
  [self _clearSubviewsInParentViewContainer:_currentViewContainer];
  if (current) {
    [self _placeNSImage:current inViewContainer:_currentViewContainer];
  }
  [self _addCurrentLabel];
}

- (void)setUpdatePatch:(nullable NSImage *)update
{
  [self _clearSubviewsInParentViewContainer:_updateViewContainer];
  if (update) {
    [self _placeNSImage:update inViewContainer:_updateViewContainer];
  }
  [self _addUpdateLabel];
}

- (void)_placeNSImage:(NSImage *)patchImage inViewContainer:(DYContainer *)viewContainer
{
  if (patchImage != nil) {
    DYImageView *viewRender = [DYImageView imageViewWithImage:patchImage];
    DYNode *viewRenderNode = [DYNode newWithView:viewRender];
    viewRenderNode.size = [DYSize W:DYDimension.Grow H:DYDimension.Grow];
    [viewContainer addChild:viewRenderNode];
  } else {
    [self _setNoPreviewTextForViewContainer:viewContainer];
  }
}

- (void)setCurrentColor:(nullable NSColor *)color
{
  [self _clearSubviewsInParentViewContainer:_currentViewContainer];
  [self _addColoredSquareWithColor:color toViewContainer:_currentViewContainer];
  [self _addCurrentLabel];
}

- (void)setUpdateColor:(nullable NSColor *)color
{
  [self _clearSubviewsInParentViewContainer:_updateViewContainer];
  [self _addColoredSquareWithColor:color toViewContainer:_updateViewContainer];
  [self _addUpdateLabel];
}

- (void)_addColoredSquareWithColor:(nullable NSColor *)color toViewContainer:(DYContainer *)viewContainer
{
  if (color) {
    DYView *coloredSquare = [DYView new];
    DYNode *coloredSquareNode = [DYNode newWithView:coloredSquare];
    coloredSquareNode.size = [DYSize W:[DYDimension Fixed:kDEColoredSquareSize]
                                     H:[DYDimension Fixed:kDEColoredSquareSize]];
    coloredSquare.wantsLayer = YES;
    coloredSquare.layer.cornerRadius = kDEColoredSquareRadius;
    coloredSquare.backgroundColor = color;

    [viewContainer addChild:coloredSquareNode];
  } else {
    [self _setNoPreviewTextForViewContainer:viewContainer];
  }
}

- (void)setCurrentTextStyle:(nullable DETextStyleConfigModel *)textStyle
{
  [self _clearSubviewsInParentViewContainer:_currentViewContainer];
  [self _addTextWithStyle:textStyle toView:_currentView withContainer:_currentViewContainer];
  [self _addCurrentLabel];
}

- (void)setUpdateTextStyle:(nullable DETextStyleConfigModel *)textStyle
{
  [self _clearSubviewsInParentViewContainer:_updateViewContainer];
  [self _addTextWithStyle:textStyle toView:_updateView withContainer:_updateViewContainer];
  [self _addUpdateLabel];
}

- (void)_addTextWithStyle:(nullable DETextStyleConfigModel *)textStyle
                   toView:(DYView *)view
            withContainer:(DYContainer *)viewContainer
{
  if (textStyle) {
    DRTextLayer *textLayer = [DRTextLayer new];
    textLayer.platformName = textStyle.platform;
    NSString *fontName = [NSString stringWithFormat:@"%@-%@", textStyle.fontName, textStyle.weight];
    textLayer.fontName = fontName;
    textLayer.fontSize = textStyle.fontSize;
    textLayer.characterSpacing = textStyle.characterSpacing;
    textLayer.lineHeight = textStyle.lineSpacing;
    textLayer.text = diamond::fromNSString(textStyle.title);
    [self setTextLayerColor:textLayer];
    textLayer.opacity = 1;
    [textLayer de_disableActions];
    CGRect rect = [textLayer boundingRectWithSize:CGSizeZero];
    textLayer.contentsScale = [[NSScreen mainScreen] backingScaleFactor];
    textLayer.frame = CGRectMake((view.bounds.size.width - rect.size.width) / 2,
                                 (view.bounds.size.height - rect.size.height) / 2,
                                 rect.size.width,
                                 rect.size.height);
    [view.layer addSublayer:textLayer];
  } else {
    [self _setNoPreviewTextForViewContainer:viewContainer];
  }
}

- (void)_addCurrentLabel
{
  [self _addLabelWithTitle:@"Current"
            withLabelColor:[NSColor fbePatchUpgradeCurrentLabelColor]
              andTextColor:[NSColor fbePatchUpgradeCurrentLabelTextColor]
          forViewContainer:_currentViewContainer];
}

- (void)_addUpdateLabel
{
  [self _addLabelWithTitle:@"Update"
            withLabelColor:[NSColor fbePatchUpgradeUpdateLabelColor]
              andTextColor:[NSColor fbePatchUpgradeUpdateLabelTextColor]
          forViewContainer:_updateViewContainer];
}

- (void)_addLabelWithTitle:(NSString *)title
            withLabelColor:(NSColor *)labelColor
              andTextColor:(NSColor *)textColor
          forViewContainer:(DYContainer *)viewContainer
{
  DYView *labelView = [DYView new];
  DYContainer *labelViewContainer = [DYContainer newWithView:labelView];
  labelViewContainer.origin = [DYPosition X:kDELabelPadding Y:kDELabelPadding alignment:DYAlignmentTopLeft];
  labelViewContainer.size = [DYSize W:[DYDimension Fixed:kDELabelWidth] H:[DYDimension Fixed:kDELabelHeight]];
  labelViewContainer.direction = DYContainerDirectionHorizontal;
  labelViewContainer.alignment = DYAlignmentCenter;
  labelViewContainer.paddings = [DYEdgeInsets Bottom:kDELabelTextNudgeBottom];
  labelView.wantsLayer = YES;
  labelView.layer.cornerRadius = 4;
  labelView.backgroundColor = labelColor;
  [viewContainer addChild:labelViewContainer];

  DYLabel *text = [[DYLabel alloc]
    initWithAttributedString:[[NSAttributedString alloc]
                               initWithString:NSLocalizedString(title, @"Text for label")
                                   attributes:@{
                                     NSForegroundColorAttributeName : textColor,
                                     NSFontAttributeName : [NSFont systemFontOfSize:12 weight:NSFontWeightMedium],
                                   }]];
  DYNode *textNode = [DYNode newWithView:text];
  [labelViewContainer addChild:textNode];

  [viewContainer setNeedsLayout];
}

- (void)_clearSubviewsInParentViewContainer:(DYContainer *)parentViewContainer
{
  NSArray<DYNode __kindof *> *const children = parentViewContainer.children;
  for (DYNode __kindof *child in children) {
    [parentViewContainer removeChild:child];
  }

  [self.root setNeedsLayout];
}

- (void)_setNoPreviewTextForViewContainer:(DYContainer *)viewContainer
{
  DYLabel *noPreviewText = [[DYLabel alloc]
    initWithAttributedString:[[NSAttributedString alloc]
                               initWithString:NSLocalizedString(@"No Preview",
                                                                @"String to show when there are no previews")
                                   attributes:@{
                                     NSForegroundColorAttributeName : [NSColor deUIBlack30],
                                     NSFontAttributeName : [NSFont systemFontOfSize:18 weight:NSFontWeightMedium],
                                   }]];

  DYContainer *noPreviewTextContainer = [DYContainer newWithView:noPreviewText];
  noPreviewTextContainer.alignment = DYAlignmentCenter;

  [viewContainer addChild:noPreviewTextContainer];
}

@end
