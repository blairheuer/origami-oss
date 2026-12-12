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

#import "DEEditorStatusHostView.h"

#import <DEReportObjC/DEReportObjC.h>
#import <DYDesktop/DYLabel.h>
#import <DYDesktop/DYProgressIndicator.h>
#import <DYDesktop/DYPushButton.h>
#import <DYLayout/DYLayout.h>
#import <OrigamiStyles/NSColor+DEColors.h>
#import <OrigamiStyles/NSFont+DEFonts.h>
#import <ViewUtils/DEMultiParameterAction.h>
#import <ViewUtils/DESimpleClickGestureRecognizer.h>

static const NSUInteger kDEStatusMinWidth = 308;
static const NSUInteger kDEStatusMaxWidth = 480;
static const CGFloat kDEStatusHeight = 36;
static const NSUInteger kDETextMaxWidth = 362;
static const NSUInteger kDEProgressIndicatorSize = 16;
static const CGFloat kDEPaddingLeft = 16;
static const CGFloat kDEPaddingRight = 8;
static const NSUInteger kDEElementSpacing = 16;
static const CGFloat kDESpaceFromBottom = 21;

typedef NS_ENUM(NSUInteger, DEEditorStatusType) {
  DEEditorStatusTypeMessage,
  DEEditorStatusTypeProgress,
  DEEditorStatusTypeAction,
};

@implementation DEEditorStatusHostView {
  DYContainer *_root;
  DYLabel *_messageLabel;
}
- (instancetype)initWithFrame:(NSRect)frameRect
{
  self = [super initWithFrame:CGRectZero];
  if (!self) {
    return nil;
  }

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
  _root.size = [DYSize W:[[DYDimension.Auto withMinValue:kDEStatusMinWidth] withMaxValue:kDEStatusMaxWidth]
                       H:[DYDimension Fixed:kDEStatusHeight]];
  _root.paddings = [DYEdgeInsets T:0 R:kDEPaddingRight B:0 L:kDEPaddingLeft];
  _root.alignment = DYAlignmentCenter;
  _root.direction = DYContainerDirectionHorizontal;
  _root.verticalSpacing = [DYSpacing Fixed:kDEElementSpacing];

  [self addSubview:background];

  DYView *messageContainerView = [DYView new];
  DYContainer *messageContainerNode = [DYContainer newWithView:messageContainerView];
  messageContainerNode.size = [DYSize W:DYDimension.Grow H:DYDimension.Grow];
  [_root addChild:messageContainerNode];
  messageContainerNode.alignment = DYAlignmentLeft;

  DYLabel *messageLabel = [[DYLabel alloc] initWithAttributedString:[[NSAttributedString alloc] initWithString:@""]];
  auto *const messageLabelNode = [DYNode newWithView:messageLabel];
  messageLabelNode.size = [DYSize W:[DYDimension.Auto withMaxValue:kDETextMaxWidth] H:DYDimension.Auto];
  [messageContainerNode addChild:messageLabelNode];

  _messageLabel = messageLabel;

  return self;
}

+ (DYNode *)_progressViewNode
{
  DYProgressIndicator *progressIndicator = [DYProgressIndicator new];
  progressIndicator.controlSize = NSControlSizeRegular;
  progressIndicator.style = NSProgressIndicatorStyleSpinning;
  [progressIndicator startAnimation:self];

  DYNode *progressNode = [DYNode newWithView:progressIndicator];
  progressNode.size = [DYSize W:[DYDimension Fixed:kDEProgressIndicatorSize]
                              H:[DYDimension Fixed:kDEProgressIndicatorSize]];
  return progressNode;
}

+ (DYNode *)_actionButtonNodeWithText:(NSString *)text
{
  DYPushButton *actionButton = [DYPushButton buttonWithTitle:text target:self action:@selector(clickedButton:)];
  actionButton.font = [NSFont fbeEditorStatusMessageFont];

  DYNode *node = [DYNode newWithView:actionButton];
  node.size = [DYSize W:DYDimension.Auto H:DYDimension.Auto];
  return node;
}

static NSDictionary<NSAttributedStringKey, id> *_messageAttrs()
{
  static NSDictionary<NSAttributedStringKey, id> *attrs;
  static dispatch_once_t onceToken;
  dispatch_once(&onceToken, ^{
    NSMutableParagraphStyle *paragraphStyle = [NSMutableParagraphStyle new];
    paragraphStyle.lineBreakMode = NSLineBreakByTruncatingTail;
    paragraphStyle.alignment = NSTextAlignmentCenter;
    attrs = @ {
      NSFontAttributeName : [NSFont fbeEditorStatusMessageFont],
      NSForegroundColorAttributeName : [NSColor deUIBlack85],
      NSParagraphStyleAttributeName : paragraphStyle,
    };
  });
  return attrs;
}

+ (instancetype)newWithMessage:(NSString *)message
{
  return [self newWithType:DEEditorStatusTypeMessage message:message actionLabel:nil];
}

+ (instancetype)newProgressWithMessage:(NSString *)message
{
  return [self newWithType:DEEditorStatusTypeProgress message:message actionLabel:nil];
}

+ (instancetype)newActionWithMessage:(NSString *)message actionLabel:(NSString *)actionLabel
{
  return [self newWithType:DEEditorStatusTypeAction message:message actionLabel:actionLabel];
}

+ (instancetype)newWithType:(DEEditorStatusType)type
                    message:(NSString *)message
                actionLabel:(nullable NSString *)actionLabel
{
  DEEditorStatusHostView *view = [DEEditorStatusHostView new];
  [view->_messageLabel setAttributedString:[[NSAttributedString alloc] initWithString:message
                                                                           attributes:_messageAttrs()]];

  switch (type) {
    case DEEditorStatusTypeAction:
      [view->_root addChild:[self _actionButtonNodeWithText:actionLabel]];
      break;
    case DEEditorStatusTypeProgress:
      [view->_root addChild:[self _progressViewNode]];
      break;
    case DEEditorStatusTypeMessage:
      break;
    default:
      DE_SWITCH_UNEXPECTED_VALUE_REPORT(DEEditorStatusType, type);
      break;
  }

  const auto simpleClickRecognizer = [[DESimpleClickGestureRecognizer alloc] initWithTarget:self
                                                                                     action:@selector(clickedOnToast:)];
  [view addGestureRecognizer:simpleClickRecognizer];
  view->_dismissOnClick = type != DEEditorStatusTypeProgress;

  return view;
}

+ (DEEditorStatusHostView *)findHostViewFromChildView:(NSView *)view
{
  NSView *hostView = view;
  while (hostView && ![hostView isKindOfClass:self]) {
    hostView = hostView.superview;
  }
  return (DEEditorStatusHostView *)hostView;
}

+ (void)clickedOnToast:(NSGestureRecognizer *)recognizer
{
  if (recognizer.state != NSGestureRecognizerStateRecognized) {
    return;
  }
  DEEditorStatusHostView *const hostView = [self findHostViewFromChildView:recognizer.view];
  DECReportMustFixIfNil(hostView, @"Expected to be able to find our host view in the hierarchy, but got nil");
  // Prevent crashing at least if we didn't get a host view instance
  if (hostView) {
    [[hostView de_sendAction] editorStatusDidClickEmptySpace:hostView];
  }
}

+ (void)clickedButton:(NSButton *)sender
{
  DEEditorStatusHostView *const hostView = [self findHostViewFromChildView:sender];
  DECReportMustFixIfNil(hostView, @"Expected to be able to find our host view in the hierarchy, but got nil");
  // Prevent crashing at least if we didn't get a host view instance
  if (hostView) {
    [[hostView de_sendAction] editorStatusDidClickButton:hostView];
  }
}

- (void)setFrameBasedOnParentFrame:(CGRect)parentFrame
{
  const CGSize rootSize = [_root rootSizeComputingIfNecessary];
  self.frame = (CGRect) {.origin =
                           {
                             .x = round(CGRectGetMidX(parentFrame) - rootSize.width / 2),
                             .y = round(CGRectGetMaxY(parentFrame) - rootSize.height - kDESpaceFromBottom),
                           },
                         .size = rootSize};
}

- (CGSize)autoSize:(CGSize)availableSize
{
  return self.intrinsicContentSize;
}

- (BOOL)hasFixedSize
{
  return NO;
}

@end
