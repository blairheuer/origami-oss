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

#import "DEWelcomeWindowHeaderView.h"

#import <QuartzCore/QuartzCore.h>

#import <DEView/DEView.h>
#import <DYDesktop/DYContainerView+Subclass.h>
#import <DYDesktop/DYImageView.h>
#import <DYDesktop/DYLabel.h>
#import <OrigamiStyles/NSColor+DEColors.h>
#import <OrigamiStyles/NSFont+DEFonts.h>
#import <Utils/DBuildInfo.h>
#import <Utils/NSArray+DAdditions.h>
#import <Utils/NSEvent+DAdditions.h>
#import <ViewUtils/DEGraphicsUtils.h>
#import <ViewUtils/NSView+BackingScaleFactor.h>
#import <pop/POPSpringAnimation.h>

// ;)
//
// cc @scotthorsfall, no u
//

static NSColor *DEDominantColorFromCGImage(CGImageRef image)
{
  if (image == NULL) {
    return nil;
  }

  // Downscale to a tiny thumbnail and average the opaque pixels.
  // Good enough for an accent color; not a real histogram.
  const size_t thumbSize = 32;
  CGColorSpaceRef colorSpace = CGColorSpaceCreateWithName(kCGColorSpaceSRGB);
  if (colorSpace == NULL) {
    return nil;
  }
  CGContextRef ctx =
    CGBitmapContextCreate(nil,
                          thumbSize,
                          thumbSize,
                          8,
                          thumbSize * 4,
                          colorSpace,
                          static_cast<CGBitmapInfo>(kCGImageAlphaPremultipliedLast) | kCGBitmapByteOrder32Big);
  CGColorSpaceRelease(colorSpace);
  if (ctx == NULL) {
    return nil;
  }

  CGContextSetInterpolationQuality(ctx, kCGInterpolationHigh);
  CGContextDrawImage(ctx, CGRectMake(0.0, 0.0, thumbSize, thumbSize), image);

  const UInt8 *pixels = static_cast<const UInt8 *>(CGBitmapContextGetData(ctx));
  if (pixels == NULL) {
    CGContextRelease(ctx);
    return nil;
  }

  double rSum = 0.0, gSum = 0.0, bSum = 0.0;
  NSUInteger count = 0;
  const NSUInteger total = thumbSize * thumbSize;
  for (NSUInteger i = 0; i < total; ++i) {
    const UInt8 r = pixels[i * 4];
    const UInt8 g = pixels[i * 4 + 1];
    const UInt8 b = pixels[i * 4 + 2];
    const UInt8 a = pixels[i * 4 + 3];
    if (a < 128) {
      continue;
    }
    const double alpha = a / 255.0;
    rSum += r / alpha;
    gSum += g / alpha;
    bSum += b / alpha;
    ++count;
  }
  CGContextRelease(ctx);

  if (count == 0) {
    return nil;
  }
  return [NSColor colorWithRed:rSum / count / 255.0 green:gSum / count / 255.0 blue:bSum / count / 255.0 alpha:1.0];
}

@implementation DEWelcomeWindowBouncyConfettiView {
  NSView<DYViewProtocol> *_containedView;

  NSTrackingArea *_hoverArea;

  BOOL _commandDown;
  BOOL _mouseInside;

  BOOL _readyToPush;

  id _eventMonitor;

  NSArray<NSColor *> *_colors;
}

- (void)setContainedView:(NSView<DYViewProtocol> *)containedView
{
  if (_containedView != nil) {
    [_containedView removeFromSuperview];
    _containedView = nil;
  }

  _containedView = containedView;
  [self addSubview:containedView];

  _commandDown = NO;
  _mouseInside = NO;
  _readyToPush = NO;

  _eventMonitor = nil;

  CGImageRef iconImage = [NSApp.applicationIconImage CGImageForProposedRect:NULL context:NULL hints:NULL];

  NSColor *accentColor = DEDominantColorFromCGImage(iconImage);
  if (accentColor != nil) {
    CGFloat hue, saturation, brightness;
    [accentColor getHue:&hue saturation:&saturation brightness:&brightness alpha:nil];

    NSColor *dimmerColor = [NSColor colorWithHue:hue saturation:0.88 brightness:brightness + 0.44 alpha:1.0];
    NSColor *brighterColor = [NSColor colorWithHue:hue saturation:0.10 brightness:0.96 alpha:1.0];
    _colors = @[ accentColor, brighterColor, dimmerColor ];
  }

  [self setNeedsLayout:YES];
}

- (instancetype)initWithFrame:(NSRect)frameRect
{
  self = [super initWithFrame:frameRect];
  if (self) {
    self.clipsToBounds = NO;
  }
  return self;
}

- (void)dealloc
{
  [self _stopObservingCommandKeyPress];
}

- (void)viewDidMoveToWindow
{
  if (self.window != nil) {
    [self _startObservingCommandKeyPress];
  } else {
    [self _stopObservingCommandKeyPress];
  }
}

- (void)_startObservingCommandKeyPress
{
  if (_eventMonitor != nil) {
    [self _stopObservingCommandKeyPress];
  }

  auto __weak weakSelf = self;
  _eventMonitor = [NSEvent addLocalMonitorForEventsMatchingMask:NSEventMaskFlagsChanged
                                                        handler:^NSEvent *(NSEvent *event) {
                                                          [weakSelf _commandKeyChangedState:event.commandIsDown];
                                                          return event;
                                                        }];
}

- (void)_stopObservingCommandKeyPress
{
  if (_eventMonitor != nil) {
    [NSEvent removeMonitor:_eventMonitor];
    _eventMonitor = nil;
  }
}

- (void)updateTrackingAreas
{
  [super updateTrackingAreas];

  if (_hoverArea) {
    [self removeTrackingArea:_hoverArea];
    _hoverArea = nil;
  }

  _hoverArea = [[NSTrackingArea alloc] initWithRect:self.bounds
                                            options:(NSTrackingActiveInKeyWindow | NSTrackingMouseEnteredAndExited)
                                              owner:self
                                           userInfo:nil];
  [self addTrackingArea:_hoverArea];
}

- (void)layout
{
  [super layout];

  _containedView.frame = self.bounds;
  _containedView.layer.anchorPoint = CGPointMake(0.5, 0.5);
  _containedView.layer.position = roundPointToPixelGrid(
    CGPointMake(self.bounds.size.width / 2.0, self.bounds.size.height / 2.0), self.de_backingScaleFactor);
}

#pragma mark - Mouse Events

- (void)_smolSmush
{
  if (!_commandDown || !_mouseInside) {
    [self _unsmolSmush];
    return;
  }

  if (_readyToPush) {
    return;
  }

  [CATransaction begin];
  [CATransaction setDisableActions:YES];
  _containedView.layer.anchorPoint = CGPointMake(0.5, 0.5);
  _containedView.layer.position = roundPointToPixelGrid(
    CGPointMake(self.bounds.size.width / 2.0, self.bounds.size.height / 2.0), self.de_backingScaleFactor);
  [CATransaction commit];

  POPSpringAnimation *anim = ([_containedView.layer pop_animationForKey:kPOPLayerScaleXY]
                                ?: [POPSpringAnimation animationWithPropertyNamed:kPOPLayerScaleXY]);
  anim.springSpeed = 20.0;
  anim.springBounciness = 20.0;
  anim.toValue = [NSValue valueWithCGPoint:CGPointMake(0.95, 0.95)];
  [_containedView.layer pop_addAnimation:anim forKey:kPOPLayerScaleXY];

  _readyToPush = YES;
}

- (void)_unsmolSmush
{
  POPSpringAnimation *anim = ([_containedView.layer pop_animationForKey:kPOPLayerScaleXY]
                                ?: [POPSpringAnimation animationWithPropertyNamed:kPOPLayerScaleXY]);
  anim.springSpeed = 20.0;
  anim.springBounciness = 20.0;
  anim.toValue = [NSValue valueWithCGPoint:CGPointMake(1.0, 1.0)];
  [_containedView.layer pop_addAnimation:anim forKey:kPOPLayerScaleXY];

  _readyToPush = NO;
}

- (void)_commandKeyChangedState:(BOOL)pressed
{
  _commandDown = pressed;

  [self _smolSmush];
}

- (void)mouseEntered:(NSEvent *)event
{
  _mouseInside = YES;

  [self _smolSmush];
}

- (void)mouseExited:(NSEvent *)event
{
  _mouseInside = NO;

  [self _smolSmush];
}

- (void)mouseDown:(NSEvent *)event
{
  if (!_readyToPush) {
    return;
  }

  POPSpringAnimation *anim = ([_containedView.layer pop_animationForKey:kPOPLayerScaleXY]
                                ?: [POPSpringAnimation animationWithPropertyNamed:kPOPLayerScaleXY]);
  anim.springSpeed = 20.0;
  anim.springBounciness = 5.0;
  anim.velocity = [NSValue valueWithCGPoint:CGPointMake(-20.0, -20.0)];
  anim.toValue = [NSValue valueWithCGPoint:CGPointMake(0.66, 0.66)];
  [_containedView.layer pop_addAnimation:anim forKey:kPOPLayerScaleXY];
}

- (void)mouseUp:(NSEvent *)event
{
  if (!_readyToPush) {
    return;
  }

  __block BOOL _poppedConfetti = NO;
  auto __weak weakSelf = self;

  POPSpringAnimation *anim = ([_containedView.layer pop_animationForKey:kPOPLayerScaleXY]
                                ?: [POPSpringAnimation animationWithPropertyNamed:kPOPLayerScaleXY]);
  anim.springSpeed = 20.0;
  anim.springBounciness = 20.0;
  anim.velocity = [NSValue valueWithCGPoint:CGPointMake(30.0, 30.0)];
  anim.toValue = [NSValue valueWithCGPoint:CGPointMake(1.0, 1.0)];
  anim.animationDidReachToValueBlock = ^(POPAnimation *a) {
    if (_poppedConfetti) {
      return;
    }

    [weakSelf _goGoGadgetConfetti];
    _poppedConfetti = YES;
  };
  [_containedView.layer pop_addAnimation:anim forKey:kPOPLayerScaleXY];
}

- (void)_goGoGadgetConfetti
{
  [self _createParticles];
}

- (void)_createParticles
{
  CAEmitterLayer *particleLayer = [CAEmitterLayer layer];
  particleLayer.frame = self.bounds;

  particleLayer.emitterPosition = CGPointMake(self.frame.size.width / 2.0, (self.frame.size.height / 2.0) + 32.0);
  particleLayer.emitterShape = kCAEmitterLayerCircle;
  particleLayer.emitterSize = CGSizeMake(1.0, 1.0);
  particleLayer.renderMode = kCAEmitterLayerBackToFront;

  particleLayer.emitterCells = [_colors map:^CAEmitterCell *(NSColor *color) {
    return _emitterCell(color);
  }];
  particleLayer.zPosition = 100.0;

  NSRect windowFrame = [NSScreen mainScreen].visibleFrame;
  NSWindow *childWindow = [[NSWindow alloc] initWithContentRect:windowFrame
                                                      styleMask:NSWindowStyleMaskBorderless
                                                        backing:NSBackingStoreBuffered
                                                          defer:YES];
  childWindow.backgroundColor = [NSColor clearColor];
  childWindow.contentView = [DEView new];
  childWindow.contentView.wantsLayer = YES;
  childWindow.contentView.layer.masksToBounds = NO;
  childWindow.contentView.layer.backgroundColor = [NSColor clearColor].CGColor;

  [self.window addChildWindow:childWindow ordered:NSWindowAbove];
  particleLayer.masksToBounds = NO;

  [childWindow.contentView.layer addSublayer:particleLayer];

  CGRect frameInWindow = [self convertRect:self.bounds toView:nil];
  CGRect frameInScreen = [self.window convertRectToScreen:frameInWindow];
  CGRect frameInChildWindow = [childWindow convertRectFromScreen:frameInScreen];

  particleLayer.frame = [childWindow.contentView convertRect:frameInChildWindow fromView:nil];

  dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.08 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
    particleLayer.birthRate = 0.0f;

    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(2.0 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
      [self.window removeChildWindow:childWindow];
    });
  });

  particleLayer.beginTime = CACurrentMediaTime();
}

static inline CAEmitterCell *_emitterCell(NSColor *color)
{
  CAEmitterCell *cell = [CAEmitterCell emitterCell];
  cell.birthRate = 2500.0;
  cell.lifetime = 2.0;
  cell.lifetimeRange = 1.0;
  cell.velocity = 800.0;
  cell.yAcceleration = 1900;
  cell.velocityRange = 800.0;
  cell.emissionLongitude = -M_PI / 2.0;
  cell.emissionRange = (M_PI / 3.0);
  cell.spin = 1;
  cell.spinRange = 3;
  cell.scaleRange = 0.5;
  cell.scaleSpeed = -0.05;

  CALayer *shapeLayer = [CALayer layer];
  shapeLayer.frame = CGRectMake(0.0, 0.0, 8.0, 8.0);
  shapeLayer.backgroundColor = color.CGColor;

  CGColorSpaceRef colorSpace = CGColorSpaceCreateDeviceRGB();
  CGContextRef ctx = CGBitmapContextCreate(
    nil, shapeLayer.frame.size.width, shapeLayer.frame.size.height, 8, 0, colorSpace, kCGImageAlphaPremultipliedLast);

  [shapeLayer renderInContext:ctx];

  CGImageRef image = CGBitmapContextCreateImage(ctx);

  CFRelease(colorSpace);
  CFRelease(ctx);

  cell.contents = (__bridge id)image;

  CFRelease(image);

  return cell;
}

@end

@implementation DEWelcomeWindowHeaderView

- (instancetype)init
{
  self = [super initWithFrame:NSZeroRect];
  if (!self) {
    return nil;
  }
  self.root.direction = DYContainerDirectionHorizontal;
  self.root.alignment = DYAlignmentLeft;
  self.root.paddings = [DYEdgeInsets T:48 R:16 B:24 L:16];

  const auto logoImageView = [DYImageView new];
  logoImageView.image = NSApp.applicationIconImage;

  const auto logoContainerView = [[DEWelcomeWindowBouncyConfettiView alloc] initWithFrame:CGRectZero];
  logoContainerView.containedView = logoImageView;
  const auto logoContainerNode = [DYNode newWithView:logoContainerView];
  logoContainerNode.size = [DYSize Same:[DYDimension Fixed:64]];
  [self.root addChild:logoContainerNode];

  const auto appNameAndVersionContainer = [DYContainer newWithView:[DYView new]];
  appNameAndVersionContainer.direction = DYContainerDirectionVertical;
  appNameAndVersionContainer.alignment = DYAlignmentTopLeft;
  appNameAndVersionContainer.margins = [DYEdgeInsets Left:4];

  [self.root addChild:appNameAndVersionContainer];

  const auto appNameLabel =
    [DYNode newWithView:[[DYLabel alloc]
                          initWithAttributedString:[[NSAttributedString alloc]
                                                     initWithString:@"Origami"
                                                         attributes:@{
                                                           NSFontAttributeName : NSFont.fbeWelcomeWindowAppNameFont,
                                                         }]]];
  [appNameAndVersionContainer addChild:appNameLabel];

  const auto versionLabel = [[DYLabel alloc]
    initWithAttributedString:[[NSAttributedString alloc]
                               initWithString:DBuildInfo.appVersionString
                                   attributes:@{
                                     NSFontAttributeName : NSFont.fbeWelcomeWindowVersionFont,
                                     NSForegroundColorAttributeName : NSColor.fbeWelcomeWindowVersionTextColor,
                                   }]];
  const auto versionLabelNode = [DYNode newWithView:versionLabel];
  [appNameAndVersionContainer addChild:versionLabelNode];

  [versionLabel addGestureRecognizer:[[NSClickGestureRecognizer alloc] initWithTarget:self
                                                                               action:@selector(copyVersion)]];

  return self;
}

- (void)copyVersion
{
  if (NSEvent.modifierFlags == NSEventModifierFlagCommand) {
    [NSPasteboard.generalPasteboard clearContents];
    [NSPasteboard.generalPasteboard setString:DBuildInfo.appVersionString forType:NSPasteboardTypeString];
  }
}

#pragma mark - DYAutoSizableView

- (CGSize)autoSize:(CGSize)availableSize
{
  return CGSizeMake(availableSize.width, 136.);
}

- (BOOL)hasFixedSize
{
  return YES;
}

@end
