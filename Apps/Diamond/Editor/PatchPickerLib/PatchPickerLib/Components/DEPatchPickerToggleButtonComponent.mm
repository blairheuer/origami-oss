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

#import "DEPatchPickerToggleButtonComponent.h"

#import <DYDesktop/DYContainerView+Subclass.h>
#import <DYDesktop/DYPushButton.h>
#import <DYDesktop/DYView.h>
#import <DYLayout/DYLayout.h>
#import <OrigamiStyles/NSColor+DEColors.h>
#import <OrigamiStyles/NSFont+DEFonts.h>

static const CGFloat kDEPatchPickerToggleButtonComponentHeight = 24.;
static const CGFloat kDEPatchPickerToggleButtonComponentCornerRadius = 4.;
static const CGFloat kDEPatchPickerToggleButtonComponentPatchesButtonWidth = 88.;
static const CGFloat kDEPatchPickerToggleButtonComponentLayersButtonWidth = 82.;

static const CGFloat kDEPatchPickerToggleButtonComponentWidth =
  kDEPatchPickerToggleButtonComponentPatchesButtonWidth + kDEPatchPickerToggleButtonComponentLayersButtonWidth;
static const CGFloat kDEPatchPickerToggleButtonComponentActiveButtonBorderWidth = 0.5;
static const CGFloat kDEPatchPickerToggleButtonComponentInactiveButtonBorderWidth = 0.;
static const CGFloat kDEPatchPickerToggleButtonComponentButtonImageWidth = 16.;
static const CGFloat kDEPatchPickerToggleButtonComponentButtonImageHeight = 16.;
static const NSUInteger kDEPatchPickerToggleButtonComponentMaxSearchCount = 99;

// TODO: Two space prefix provides the correct padding between icon and text
static NSString *const titleSpacer = @"  ";
static NSString *const patchesTitle = NSLocalizedString(@"Patches", @"Title for toggling to patch picker");
static NSString *const layersTitle = NSLocalizedString(@"Layers", @"Title for toggling to layer picker");

@implementation DEPatchPickerToggleButtonComponent {
  DYPushButton *_patchesButton;
  DYPushButton *_layersButton;
  DYNode *_patchesButtonNode;
  DYNode *_layersButtonNode;
  NSInteger _patchesTotal;
  NSInteger _layersTotal;
}

- (instancetype)init
{
  return [self initWithPatchPickerType:DEPatchPickerTypePatch];
}

- (instancetype)initWithTab:(DEPatchType)patchType
{
  DEPatchPickerType patchPickerType = DEDEPatchPickerTypeFromPatchType(patchType);
  return [self initWithPatchPickerType:patchPickerType];
}

- (instancetype)initWithPatchPickerType:(DEPatchPickerType)patchPickerType
{
  self = [super initWithFrame:NSZeroRect];
  if (!self) {
    return nil;
  }

  _tab = patchPickerType;
  _patchesTotal = 0;
  _layersTotal = 0;

  self.root.direction = DYContainerDirectionHorizontal;
  self.root.size = [DYSize W:[DYDimension Fixed:kDEPatchPickerToggleButtonComponentWidth]
                           H:[DYDimension Fixed:kDEPatchPickerToggleButtonComponentHeight]];

  [self setLayerBackgroundColor];
  self.rootView.layer.cornerRadius = kDEPatchPickerToggleButtonComponentCornerRadius;

  // Create patches button
  _patchesButton = [self _configureButton:[DYPushButton new]];
  _patchesButtonNode = [DYNode newWithView:_patchesButton];
  _patchesButtonNode.size = [DYSize W:[DYDimension Fixed:kDEPatchPickerToggleButtonComponentPatchesButtonWidth]
                                    H:DYDimension.Grow];
  _patchesButton.action = @selector(_handlePatchesButtonClick:);

  [self.root addChild:_patchesButtonNode];

  // Create layers button
  _layersButton = [self _configureButton:[DYPushButton new]];
  _layersButtonNode = [DYNode newWithView:_layersButton];
  _layersButtonNode.size = [DYSize W:[DYDimension Fixed:kDEPatchPickerToggleButtonComponentLayersButtonWidth]
                                   H:DYDimension.Grow];
  _layersButton.action = @selector(_handleLayersButtonClick:);
  [self.root addChild:_layersButtonNode];

  [self _updateButtons];

  return self;
}

- (void)viewDidChangeEffectiveAppearance
{
  [self setLayerBackgroundColor];
  [self _setButtonBorderColor:_patchesButton];
  [self _setButtonBorderColor:_layersButton];
  [self _updateButtons];
}

- (void)setLayerBackgroundColor
{
  if ([NSColor deIsDarkMode]) {
    self.rootView.backgroundColor = [NSColor colorWithWhite:0.07 alpha:1.];
  } else {
    self.rootView.backgroundColor = [NSColor colorWithWhite:0.93 alpha:1.];
  }
}

- (void)setSearchCountsForPatches:(NSUInteger)patchesCount layers:(NSUInteger)layersCount
{
  _patchesTotal = patchesCount;
  _layersTotal = layersCount;
  [self _updateInactiveButtons];
}

- (void)_updateInactiveButtons
{
  switch (_tab) {
    case DEPatchPickerTypePatch:
      _layersButton.image = [self _getInactiveGlyph:DEPatchPickerTypeLayer];
      break;
    case DEPatchPickerTypeLayer:
      _patchesButton.image = [self _getInactiveGlyph:DEPatchPickerTypePatch];
      break;
    default:
      break;
  }

  [self layout];
}

- (void)hideButtonForType:(DEPatchPickerType)patchPickerType
{
  [self setHidden:YES forButtonForType:patchPickerType];
}

- (void)showButtonForType:(DEPatchPickerType)patchPickerType
{
  [self setHidden:NO forButtonForType:patchPickerType];
}

- (void)setHidden:(BOOL)isHidden forButtonForType:(DEPatchPickerType)patchPickerType
{
  CGFloat deltaWidth = 0;
  switch (patchPickerType) {
    case DEPatchPickerTypePatch:
      _patchesButtonNode.enable = !isHidden;
      deltaWidth = kDEPatchPickerToggleButtonComponentPatchesButtonWidth;
      break;
    case DEPatchPickerTypeLayer:
      _layersButtonNode.enable = !isHidden;
      deltaWidth = kDEPatchPickerToggleButtonComponentLayersButtonWidth;
      break;
    default:
      break;
  }

  self.root.size = [DYSize W:[DYDimension Fixed:(isHidden ? kDEPatchPickerToggleButtonComponentWidth - deltaWidth
                                                          : kDEPatchPickerToggleButtonComponentWidth)]
                           H:[DYDimension Fixed:kDEPatchPickerToggleButtonComponentHeight]];
}

- (IBAction)_handlePatchesButtonClick:(id)sender
{
  [self _handleButtonWithType:DEPatchPickerTypePatch];
}

- (IBAction)_handleLayersButtonClick:(id)sender
{
  [self _handleButtonWithType:DEPatchPickerTypeLayer];
}

- (void)_handleButtonWithType:(DEPatchPickerType)type
{
  if (_tab == type) {
    return;
  }

  if (_delegate) {
    [_delegate patchPickerToggleDidChange:self newTab:type];
  }

  _tab = type;
  [self _updateButtons];
  [self layout];
}

- (void)setTab:(DEPatchPickerType)tab
{
  if (tab == DEPatchPickerTypePatch) {
    [self _handlePatchesButtonClick:nil];
  } else if (tab == DEPatchPickerTypeLayer) {
    [self _handleLayersButtonClick:nil];
  }
  _tab = tab;
}

- (DYPushButton *)_configureButton:(DYPushButton *)button
{
  button.target = self;
  button.imagePosition = NSImageLeft;
  button.imageHugsTitle = YES;
  button.wantsLayer = YES;
  button.bordered = NO;
  button.layer.cornerRadius = kDEPatchPickerToggleButtonComponentCornerRadius;
  [self _setButtonBorderColor:button];
  button.cell.bezeled = NO;
  button.cell.bordered = NO;
  return button;
}

- (void)_setButtonBorderColor:(DYPushButton *)button
{
  if ([NSColor deIsDarkMode]) {
    button.layer.borderColor = [[NSColor colorWithWhite:1. alpha:0.2] CGColor];
  } else {
    button.layer.borderColor = [[NSColor colorWithWhite:0. alpha:0.2] CGColor];
  }
}

- (void)_updateButtons
{
  switch (_tab) {
    case DEPatchPickerTypePatch:
      [self _updateActiveButton:_patchesButton glyphName:@"glyph-patch-patches" title:patchesTitle];
      [self _updateInactiveButton:_layersButton type:DEPatchPickerTypeLayer title:layersTitle];
      break;
    case DEPatchPickerTypeLayer:
      [self _updateInactiveButton:_patchesButton type:DEPatchPickerTypePatch title:patchesTitle];
      [self _updateActiveButton:_layersButton glyphName:@"glyph-patch-layers" title:layersTitle];
      break;
    default:
      // TODO(Stack): We likely need some logic here
      break;
  }
}

- (void)_updateInactiveButton:(DYPushButton *)button type:(DEPatchPickerType)type title:(NSString *)title
{
  button.image = [self _getInactiveGlyph:type];
  button.attributedTitle =
    [[NSAttributedString alloc] initWithString:[titleSpacer stringByAppendingString:title]
                                    attributes:@{
                                      NSForegroundColorAttributeName : [NSColor deUIBlack60],
                                      NSFontAttributeName : [NSFont fbePatchPickerPopoverToggleButtonTextFont],
                                    }];
  button.layer.backgroundColor = [[NSColor clearColor] CGColor];
  button.layer.borderWidth = kDEPatchPickerToggleButtonComponentInactiveButtonBorderWidth;
}

- (void)_updateActiveButton:(DYPushButton *)button glyphName:(NSString *)glyphName title:(NSString *)title
{
  button.image = [NSImage imageNamed:glyphName];
  button.attributedTitle =
    [[NSAttributedString alloc] initWithString:[titleSpacer stringByAppendingString:title]
                                    attributes:@{
                                      NSForegroundColorAttributeName : [NSColor deUIBlack85],
                                      NSFontAttributeName : [NSFont fbePatchPickerPopoverToggleButtonTextFont],
                                    }];
  [self _setActiveButtonBackgroundColor:button buttonActive:YES];
  button.layer.borderWidth = kDEPatchPickerToggleButtonComponentActiveButtonBorderWidth;
}

- (void)_setActiveButtonBackgroundColor:(DYPushButton *)button buttonActive:(BOOL)buttonActive
{
  if (buttonActive) {
    if ([NSColor deIsDarkMode]) {
      button.layer.backgroundColor = [[NSColor colorWithWhite:33. / 255. alpha:1] CGColor];
    } else {
      button.layer.backgroundColor = [[NSColor whiteColor] CGColor];
    }
  } else {
    button.layer.backgroundColor = [[NSColor clearColor] CGColor];
  }
}

- (NSImage *)_getInactiveGlyph:(DEPatchPickerType)type
{
  NSUInteger searchCount = 0;
  switch (type) {
    case DEPatchPickerTypePatch:
      searchCount = _patchesTotal;
      break;
    case DEPatchPickerTypeLayer:
      searchCount = _layersTotal;
      break;
    default:
      break;
  }
  if (searchCount > 0) {
    return [self _inactiveSearchCountImage:searchCount];
  }

  NSString *glyphName;
  switch (type) {
    case DEPatchPickerTypePatch:
      glyphName = @"glyph-patch-patches";
      break;
    case DEPatchPickerTypeLayer:
      glyphName = @"glyph-patch-layers";
      break;
    default:
      break;
  }
  return [NSImage imageNamed:glyphName];
}

- (NSImage *)_inactiveSearchCountImage:(NSUInteger)count
{
  NSImage *image = [[NSImage alloc] initWithSize:NSMakeSize(kDEPatchPickerToggleButtonComponentButtonImageWidth,
                                                            kDEPatchPickerToggleButtonComponentButtonImageHeight)];
  [image lockFocus];
  NSGraphicsContext *currentContext = [NSGraphicsContext currentContext];
  if (currentContext) {
    currentContext.imageInterpolation = NSImageInterpolationHigh;
  }
  NSRect frame = NSMakeRect(
    0, 0, kDEPatchPickerToggleButtonComponentButtonImageWidth, kDEPatchPickerToggleButtonComponentButtonImageHeight);
  NSBezierPath *path = [NSBezierPath bezierPathWithOvalInRect:frame];
  NSColor *foregroundColor;
  if ([NSColor deIsDarkMode]) {
    [[NSColor deUIBlack70DarkMode] set];
    foregroundColor = [NSColor deUIWhite100DarkMode];
  } else {
    [[NSColor deUIBlack70LightMode] set];
    foregroundColor = [NSColor deUIWhite100LightMode];
  }
  [path fill];
  NSString *countStr;
  NSFont *font;
  CGFloat xNudge;
  CGFloat yNudge;
  if (count > kDEPatchPickerToggleButtonComponentMaxSearchCount) {
    countStr = [NSString stringWithFormat:@"%tu+", kDEPatchPickerToggleButtonComponentMaxSearchCount];
    font = [NSFont fbePatchPickerPopoverToggleButtonCircleTextSmallFont];
    xNudge = 0.5;
    yNudge = 0;
  } else {
    countStr = [NSString stringWithFormat:@"%tu", count];
    font = [NSFont fbePatchPickerPopoverToggleButtonCircleTextLargeFont];
    xNudge = 0;
    yNudge = 1;
  }
  NSDictionary *attributes = @{
    NSForegroundColorAttributeName : foregroundColor,
    NSFontAttributeName : font,
  };
  CGSize textSize = [countStr sizeWithAttributes:attributes];
  CGFloat x = (frame.size.width - textSize.width) / 2.0 + xNudge;
  CGFloat y = ((frame.size.height - textSize.height) / 2.0) + yNudge;
  [countStr drawAtPoint:CGPointMake(frame.origin.x + x, frame.origin.y + y) withAttributes:attributes];
  [image drawAtPoint:NSZeroPoint fromRect:frame operation:NSCompositingOperationSourceOver fraction:1];
  [image unlockFocus];
  return image;
}

- (BOOL)hasFixedSize
{
  return YES;
}

- (CGSize)autoSize:(CGSize)availableSize
{
  return CGSizeMake(kDEPatchPickerToggleButtonComponentWidth, kDEPatchPickerToggleButtonComponentHeight);
}

@end
