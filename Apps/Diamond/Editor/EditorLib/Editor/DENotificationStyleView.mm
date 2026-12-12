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

#import "DENotificationStyleView.h"

#import <DYDesktop/DYImageView.h>
#import <DYDesktop/DYLabel.h>
#import <DYDesktop/DYPushButton.h>
#import <DYDesktop/DYView.h>
#import <DYLayout/DYLayout.h>
#import <EditorUtils/NSBundle+ImageLoading.h>
#import <OrigamiStyles/NSColor+DEColors.h>
#import <ViewUtils/DEVerticallyCenteredTextField.h>

static const NSUInteger kDENotificationWidth = 344;
static const NSUInteger kDENotificationHeight = 64;
static const NSUInteger kDENotificationHeightWithDescription = 83;
static const NSUInteger kDENotificationDescriptionWidth = 273;
static const NSUInteger kDEButtonWidth = 70;
static const CGFloat kDESpaceFromBottom = 21;

#pragma mark -

// Simple button that fills the space for the buttons. Uses an
// NSTextField so that we have more control over the rendering.
@interface _DYNotificationButton : DEVerticallyCenteredTextField <DYViewProtocol>
@end

@implementation _DYNotificationButton

- (instancetype)initWithFrame:(NSRect)frameRect
{
  self = [super initWithFrame:frameRect];
  if (self) {
    self.drawsBackground = NO;
    self.editable = NO;
    self.selectable = NO;
    self.bordered = NO;
    self.alignment = NSTextAlignmentCenter;
  }
  return self;
}

- (void)mouseDown:(NSEvent *)event
{
  // HACK: For some reason having this method added fixes the issue for this to stop recognizing the mouseUp event when the Console is up
  // It needs to be empty calling super (which is the equivalent of not implementing this method) breaks that case.
}

- (void)mouseUp:(NSEvent *)event
{
  // We just want to forward the specified action to the target
  // instead of doing any normal NSTextField stuff.
  [self sendAction:self.action to:self.target];
}

@end

#pragma mark - DENotificationStyleView

@implementation DENotificationStyleView {
  __weak id<DENotificationStyleViewDelegate> _delegate;
  DYContainer *_root;
}

- (instancetype)initWithDelegate:(id<DENotificationStyleViewDelegate>)delegate
                           title:(NSString *)title
                     description:(nullable NSString *)description
                       topButton:(NSString *)topButton
                    bottomButton:(NSString *)bottomButton
                            icon:(NSImage *)image
                       iconColor:(nullable NSColor *)iconColor
{
  self = [super
    initWithFrame:CGRectMake(0,
                             0,
                             kDENotificationWidth,
                             description.length == 0 ? kDENotificationHeight : kDENotificationHeightWithDescription)];
  if (self == nil) {
    return nil;
  }

  _delegate = delegate;

  // background of the popover
  DYView *const background = [DYView new];
  background.backgroundColor = [NSColor deWashLightest];
  background.wantsLayer = YES;
  background.layer.cornerRadius = 8;
  background.layer.shadowOpacity = 0.5;
  background.layer.shadowOffset = CGSizeMake(0, 1);
  background.layer.shadowRadius = 8;
  background.layer.borderColor = [NSColor separatorColor].CGColor;
  background.layer.borderWidth = 1;
  _root = [DYContainer newWithView:background];
  _root.size = [DYSize
    W:[DYDimension Fixed:kDENotificationWidth]
    H:[DYDimension Fixed:description.length == 0 ? kDENotificationHeight : kDENotificationHeightWithDescription]];
  _root.direction = DYContainerDirectionHorizontal;
  _root.alignment = DYAlignmentCenter;
  [self addSubview:background];

  DYView *const instructionView = [DYView new];
  DYContainer *const instructionNode = [DYContainer newWithView:instructionView];
  instructionNode.size = [DYSize W:[DYDimension Fixed:kDENotificationDescriptionWidth] H:[DYDimension Percentage:100]];
  instructionNode.alignment = DYAlignmentLeft;
  instructionNode.paddings = [DYEdgeInsets Same:10];
  instructionNode.direction = DYContainerDirectionHorizontal;
  [_root addChild:instructionNode];

  // icon
  if (image != nil) {
    DYImageView *const iconImageView = [DYImageView new];
    iconImageView.wantsLayer = YES;
    iconImageView.layer.backgroundColor = [NSColor clearColor].CGColor;
    iconImageView.contentTintColor = iconColor;
    iconImageView.layer.masksToBounds = NO;
    iconImageView.image = image;
    [iconImageView.image setTemplate:YES];
    DYNode *const iconImageNode = [DYNode newWithView:iconImageView];
    iconImageNode.size = [DYSize W:[DYDimension Fixed:32] H:[DYDimension Fixed:50]];
    [instructionNode addChild:iconImageNode];
  }

  DYView *const textContainerView = [DYView new];
  DYContainer *const textContainerNode = [DYContainer newWithView:textContainerView];
  textContainerNode.size = [DYSize W:[DYDimension Fixed:240] H:[DYDimension Percentage:100]];
  textContainerNode.alignment = DYAlignmentLeft;
  textContainerNode.direction = DYContainerDirectionVertical;

  // title
  DYLabel *const titleLabel = [[DYLabel alloc]
    initWithAttributedString:[[NSAttributedString alloc] initWithString:title
                                                             attributes:@{
                                                               NSForegroundColorAttributeName : [NSColor deTextPrimary],
                                                             }]];
  DYNode *const titleNode = [DYNode newWithView:titleLabel];
  titleNode.size = [DYSize W:DYDimension.Auto H:DYDimension.Auto];
  titleNode.margins = [DYEdgeInsets Bottom:2];
  [textContainerNode addChild:titleNode];

  // description
  if (description.length != 0) {
    DYLabel *const descriptionLabel =
      [[DYLabel alloc] initWithAttributedString:[[NSAttributedString alloc]
                                                  initWithString:description
                                                      attributes:@{
                                                        NSForegroundColorAttributeName : [NSColor deTextSecondary],
                                                      }]];
    DYNode *const descriptionNode = [DYNode newWithView:descriptionLabel];
    descriptionNode.size = [DYSize W:DYDimension.Auto H:DYDimension.Auto];
    [textContainerNode addChild:descriptionNode];
  }

  [instructionNode addChild:textContainerNode];

  // divider
  DYView *const verticalDividerView = [DYView new];
  verticalDividerView.backgroundColor = [NSColor separatorColor];
  DYNode *const verticalDividerNode = [DYNode newWithView:verticalDividerView];
  verticalDividerNode.size = [DYSize W:[DYDimension Fixed:1] H:[DYDimension Percentage:100]];
  [_root addChild:verticalDividerNode];

  // buttonsView
  DYView *const buttonsView = [DYView new];
  DYContainer *const buttonsNode = [DYContainer newWithView:buttonsView];
  buttonsNode.size = [DYSize W:[DYDimension Fixed:kDEButtonWidth] H:[DYDimension Percentage:100]];
  [_root addChild:buttonsNode];

  // review button
  auto *const reviewButtonView = [[_DYNotificationButton alloc] initWithFrame:NSZeroRect];
  reviewButtonView.stringValue = topButton;
  reviewButtonView.target = _delegate;
  reviewButtonView.action = @selector(topButtonClicked);
  DYNode *const reviewButtonNode = [DYNode newWithView:reviewButtonView];
  reviewButtonNode.size = [DYSize W:DYDimension.Grow H:DYDimension.Grow];
  [buttonsNode addChild:reviewButtonNode];

  // divider
  DYView *const horizontalDividerView = [DYView new];
  horizontalDividerView.backgroundColor = [NSColor separatorColor];
  DYNode *const horizontalDividerNode = [DYNode newWithView:horizontalDividerView];
  horizontalDividerNode.size = [DYSize W:DYDimension.Grow H:[DYDimension Fixed:1]];
  [buttonsNode addChild:horizontalDividerNode];

  // dismiss button
  auto *const dismissButtonView = [[_DYNotificationButton alloc] initWithFrame:NSZeroRect];
  dismissButtonView.stringValue = bottomButton;
  dismissButtonView.target = _delegate;
  dismissButtonView.action = @selector(bottomButtonClicked);
  DYNode *const dismissButtonNode = [DYNode newWithView:dismissButtonView];
  dismissButtonNode.size = [DYSize W:DYDimension.Grow H:DYDimension.Grow];
  [buttonsNode addChild:dismissButtonNode];

  return self;
}

- (void)centerLowerFrameBasedOnParentFrame:(CGRect)parentFrame
{
  self.frame = (CGRect) {
    .origin =
      (CGPoint) {
        .x = round(CGRectGetMidX(parentFrame) - self.frame.size.width / 2),
        .y = round(CGRectGetMaxY(parentFrame) - self.frame.size.height - kDESpaceFromBottom),
      },
    .size = self.frame.size,
  };
}

@end
