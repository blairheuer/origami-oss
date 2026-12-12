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

#import "DEAssetManagerToastView.h"

#import <DEReportObjC/DEReportObjC.h>
#import <DYDesktop/DYContainerView+Subclass.h>
#import <DYDesktop/DYImageView.h>
#import <DYDesktop/DYLabel.h>
#import <DYDesktop/DYPushButton.h>
#import <OrigamiStyles/NSColor+DEColors.h>
#import <OrigamiStyles/NSFont+DEFonts.h>

#import "DEAssetManagerConstants.h"

@implementation DEAssetManagerToastView {
  DYImageView *_icon;
  DYLabel *_label;
  DYPushButton *_closeButton;

  NSTimer *_hideTimer;
}

- (instancetype)init
{
  self = [super initWithFrame:CGRectZero];
  if (!self) {
    return nil;
  }

  [self setupViews];

  return self;
}

- (void)setupViews
{
  self.root.direction = DYContainerDirectionHorizontal;
  self.root.paddings = [DYEdgeInsets Same:kDEAssetManagerSpacing];

  self.window.opaque = NO;
  self.rootView.alpha = 0.;

  [self _configureIcon];
  [self _configureLabel];
  [self _configureCloseButton];
}

- (void)_configureIcon
{
  _icon = [DYImageView new];
  _icon.image = [NSImage imageNamed:@"icon_toast_success"];
  DYNode *iconNode = [DYNode newWithView:_icon];
  iconNode.size = [DYSize W:[DYDimension Fixed:kDEAssetManagerIconWidth]
                          H:[DYDimension Fixed:kDEAssetManagerIconHeight]];
  [self.root addChild:iconNode];
}

- (void)_configureLabel
{
  _label = [[DYLabel alloc] initWithAttributedString:[[NSAttributedString alloc] initWithString:@""]];
  _label.backgroundColor = [NSColor clearColor];

  DYNode *labelNode = [DYNode newWithView:_label];
  labelNode.size = [DYSize W:DYDimension.Grow H:[DYDimension Percentage:100]];
  labelNode.margins = [DYEdgeInsets T:0 R:5 B:0 L:5];
  [self.root addChild:labelNode];
}

- (void)_configureCloseButton
{
  NSImage *image = [NSImage imageNamed:@"button_toast_close"];
  if (!image) {
    DEReportMustFix(@"Image `button_toast_close` not found in bundle.");
    return;
  }
  _closeButton = [DYPushButton new];
  [_closeButton setAction:@selector(closeClicked:)];
  [_closeButton setImage:image];
  [_closeButton setBordered:NO];
  [_closeButton.image setTemplate:YES];

  DYContainer *buttonContainer = [DYContainer newWithView:_closeButton];
  buttonContainer.size = [DYSize W:[DYDimension Fixed:14.] H:[DYDimension Fixed:14.]];
  [self.root addChild:buttonContainer];
}

#pragma mark - Actions

- (void)presentToastWithMessage:(NSString *)message type:(DEAssetManagerToastType)type duration:(NSTimeInterval)duration
{
  [_label setAttributedString:[[NSAttributedString alloc] initWithString:message
                                                              attributes:@{
                                                                NSFontAttributeName : [NSFont fbeAssetManagerToast],
                                                                NSForegroundColorAttributeName : [NSColor whiteColor]
                                                              }]];
  switch (type) {
    case DEAssetManagerToastTypeSuccess:
      self.rootView.backgroundColor = [NSColor deAssetManagerToastSuccess];
      _icon.image = [NSImage imageNamed:@"icon_toast_success"];
      break;
    case DEAssetManagerToastTypeWarning:
      self.rootView.backgroundColor = [NSColor deAssetManagerToastWarning];
      _icon.image = [NSImage imageNamed:@"icon_toast_warning"];
      break;
    case DEAssetManagerToastTypeError:
      self.rootView.backgroundColor = [NSColor deAssetManagerToastError];
      _icon.image = [NSImage imageNamed:@"icon_toast_error"];
      break;
    default:
      DE_SWITCH_UNEXPECTED_VALUE_REPORT(DEAssetManagerToastType, type);
      break;
  }
  [NSAnimationContext runAnimationGroup:^(NSAnimationContext *_Nonnull context) {
    context.duration = 0.3;
    self.rootView.animator.alphaValue = 1.;
  }];

  auto __weak weakSelf = self;
  [_hideTimer invalidate];
  _hideTimer = [NSTimer scheduledTimerWithTimeInterval:duration
                                               repeats:NO
                                                 block:^(NSTimer *_Nonnull timer) {
                                                   [weakSelf hide];
                                                 }];
}

- (void)hide
{
  [_hideTimer invalidate];
  [NSAnimationContext runAnimationGroup:^(NSAnimationContext *_Nonnull context) {
    context.duration = 0.3;
    self.rootView.animator.alphaValue = 0.;
  }];
}

- (void)closeClicked:(NSButton *)sender
{
  [self hide];
}

- (CGSize)autoSize:(CGSize)availableSize
{
  return {availableSize.width, kDEAssetManagerToastViewHeight};
}

- (BOOL)hasFixedSize
{
  return NO;
}

@end
