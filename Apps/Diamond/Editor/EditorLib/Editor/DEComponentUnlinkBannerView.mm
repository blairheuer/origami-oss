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

#import "DEComponentUnlinkBannerView.h"

#import <CoreGraphics/CoreGraphics.h>
#import <QuartzCore/QuartzCore.h>

#import <DYDesktop/DYLabel.h>
#import <DYDesktop/DYPushButton.h>
#import <DYDesktop/DYView.h>
#import <DYLayout/DYLayout.h>
#import <OrigamiStyles/NSColor+DEColors.h>
#import <OrigamiStyles/NSFont+DEFonts.h>

static const CGFloat kDEComponentUnlinkBannerHorizontalPadding = 12.;
static const CGFloat kDEComponentUnlinkBannerVerticalPadding = 16.;
static const CGFloat kDEComponentButtonRadius = 4;

@implementation DEComponentUnlinkBannerView {
  DYLabel *_title;
  DYPushButton *_button;
  __weak id<DEComponentUnlinkBannerViewDelegate> _delegate;
  NSTimer *_hideTimer;
  DYContainer *_root;
  DYContainer *_titleContainer;
}

- (instancetype)initWithDelegate:(id<DEComponentUnlinkBannerViewDelegate>)delegate
{
  self = [super initWithFrame:NSZeroRect];
  if (!self) {
    return nil;
  }
  _delegate = delegate;

  DYView *const bannerView = [DYView new];
  bannerView.wantsLayer = YES;
  bannerView.backgroundColor = [NSColor fbeAccentColor];
  [self addSubview:bannerView];

  _root = [DYContainer newWithView:bannerView];
  _root.horizontalSpacing = DYSpacing.Between;
  _root.direction = DYContainerDirectionHorizontal;
  _root.alignment = DYAlignmentCenter;
  _root.paddings = [DYEdgeInsets T:kDEComponentUnlinkBannerVerticalPadding
                                 R:kDEComponentUnlinkBannerHorizontalPadding
                                 B:kDEComponentUnlinkBannerVerticalPadding
                                 L:kDEComponentUnlinkBannerHorizontalPadding];

  _title = [[DYLabel alloc] initWithAttributedString:[[NSAttributedString alloc] initWithString:@"" attributes:@{}]];

  _titleContainer = [DYContainer newWithView:_title];
  _title.backgroundColor = [NSColor clearColor];
  _titleContainer.size = [DYSize W:DYDimension.Auto H:DYDimension.Auto];
  [_root addChild:_titleContainer];

  _button = [DYPushButton new];
  [_button setTitle:@""];
  [_button setTarget:self];
  [_button setAction:@selector(openUnlinkDialogForExternalComponents:)];

  _button.bordered = NO;
  _button.wantsLayer = YES;
  _button.layer.cornerRadius = kDEComponentButtonRadius;
  _button.layer.backgroundColor = [NSColor colorWithWhite:1 alpha:.3].CGColor;
  _button.attributedTitle = [[NSAttributedString alloc] initWithString:NSLocalizedString(@"Unlink", @"Button title")
                                                            attributes:@{
                                                              NSForegroundColorAttributeName : [NSColor whiteColor],
                                                              NSFontAttributeName : [NSFont fbeComponentUnlinkBanner]
                                                            }];

  DYContainer *_buttonContainer = [DYContainer newWithView:_button];
  _buttonContainer.size = [DYSize W:DYDimension.Auto H:DYDimension.Auto];
  _buttonContainer.paddings = [DYEdgeInsets H:6 V:4];

  [_root addChild:_buttonContainer];

  return self;
}

- (void)layout
{
  [super layout];
  CGSize size = [_root rootSizeComputingIfNecessary];
  size.width = self.frame.size.width;
  _root.size = [DYSize W:[DYDimension Fixed:size.width] H:[DYDimension Fixed:size.height]];
  _calculatedHeight = size.height;
}

- (void)setLibraryName:(NSString *)libraryName
{
  _libraryName = libraryName;

  NSString *libraryInfo;
  if (_libraryName.length == 0) {
    libraryInfo = @"You are inspecting a component.\u0020";
  } else {
    libraryInfo = [NSString stringWithFormat:@"You are inspecting a component from %@.\u0020", _libraryName];
  }

  NSString *const string = [libraryInfo stringByAppendingString:@"Unlink from library to edit."];
  NSMutableAttributedString *stringWithAttributes =
    [[NSMutableAttributedString alloc] initWithString:NSLocalizedString(string, nil)
                                           attributes:@{
                                             NSForegroundColorAttributeName : [NSColor whiteColor],
                                             NSFontAttributeName : [NSFont fbeComponentUnlinkBanner]
                                           }];

  if (_libraryName.length > 0) {
    NSRange range = [string rangeOfString:_libraryName options:NSCaseInsensitiveSearch];
    [stringWithAttributes addAttribute:NSFontAttributeName value:[NSFont fbeComponentUnlinkBannerBold] range:range];
  }

  [_title setAttributedString:stringWithAttributes];
  [_titleContainer setNeedsLayout];
}

- (void)shakeBanner
{
  [self.layer addAnimation:[self getBounceAnimation] forKey:@""];
}

- (CAAnimation *)getBounceAnimation
{
  CABasicAnimation *animation = [CABasicAnimation animationWithKeyPath:@"position"];
  animation.duration = 0.08;
  animation.autoreverses = YES;
  animation.timingFunction = [CAMediaTimingFunction functionWithName:kCAMediaTimingFunctionEaseInEaseOut];
  animation.fromValue =
    [NSValue valueWithPoint:CGPointMake(CGRectGetMinX(self.layer.frame), CGRectGetMinY(self.layer.frame))];
  animation.toValue =
    [NSValue valueWithPoint:CGPointMake(CGRectGetMinX(self.layer.frame), CGRectGetMinY(self.layer.frame) + 3.f)];
  return animation;
}

- (void)openUnlinkDialogForExternalComponents:(NSButton *)sender
{
  [_delegate openUnlinkDialogForExternalComponents];
}

@end
