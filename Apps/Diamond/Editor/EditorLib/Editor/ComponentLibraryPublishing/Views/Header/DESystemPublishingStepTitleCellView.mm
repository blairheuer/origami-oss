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

#import "DESystemPublishingStepTitleCellView.h"

#import <Common/DRCursor.h>
#import <DEReportObjC/DEReportObjC.h>
#import <DYDesktop/DYContainerView.h>
#import <DYDesktop/DYContainerView+Subclass.h>
#import <DYDesktop/DYImageView.h>
#import <DYDesktop/DYLabel.h>
#import <DesktopUIUtils/NSImage+Color.h>
#import <OrigamiStyles/NSColor+DEColors.h>

#import "DESystemPublishingWizardConstants.h"

static const CGFloat kDETitleHeight = 16.;
static const CGFloat kDECompletedIconSize = 10.;
static const CGVector kDECompletedIconMargin = {1., 2.};
static const CGFloat kDESubtitleHeight = 15;

@implementation DESystemPublishingStepTitleCellView {
  DYLabel *_titleLabel;
  DYLabel *_subtitleLabel;
  DYImageView *_stepStatusIcon;
  DYNode *_stepStatusIconNode;
  DYView *_hoverView;
}

- (instancetype)init
{
  self = [super init];
  if (!self) {
    return nil;
  }

  self.wantsMouseMovedEvents = YES;

  // Root View
  self.root.size = [DYSize Same:DYDimension.Grow];
  self.root.direction = DYContainerDirectionVertical;

  // Hover background view
  _hoverView = [DYView new];
  _hoverView.backgroundColor = [NSColor deWashLight];
  DYNode *const hoverNode = [DYNode newWithView:_hoverView];
  hoverNode.origin = [DYPosition Zero];
  hoverNode.size = [DYSize Same:DYDimension.Grow];
  _hoverView.alpha = 0.;
  [self.root addChild:hoverNode];

  // Title Container View
  DYView *const titleContainerView = [DYView new];
  titleContainerView.backgroundColor = NSColor.clearColor;
  DYContainer *const titleContainerNode = [DYContainer newWithView:titleContainerView];
  titleContainerNode.direction = DYContainerDirectionHorizontal;
  titleContainerNode.size = [DYSize W:DYDimension.Auto H:[DYDimension Fixed:kDETitleHeight]];
  titleContainerNode.margins = [DYEdgeInsets Top:4.0f];
  [self.root addChild:titleContainerNode];

  {
    // Title Container Content
    // [Step Title | Step status Icon.....]

    _titleLabel = [[DYLabel alloc] initWithAttributedString:titleAttributedString(@"")];
    DYNode *const titleLabelNode = [DYNode newWithView:_titleLabel];
    titleLabelNode.size = [DYSize W:DYDimension.Auto H:[DYDimension Fixed:kDETitleHeight]];
    [titleContainerNode addChild:titleLabelNode];

    _stepStatusIcon = [DYImageView new];
    _stepStatusIcon.hidden = YES;
    _stepStatusIconNode = [DYNode newWithView:_stepStatusIcon];
    _stepStatusIconNode.size = [DYSize Same:[DYDimension Fixed:kDECompletedIconSize]];
    _stepStatusIconNode.margins = [DYEdgeInsets T:kDECompletedIconMargin.dy R:0 B:0 L:kDECompletedIconMargin.dx];
    [titleContainerNode addChild:_stepStatusIconNode];
  }

  // Subtitle

  _subtitleLabel = [[DYLabel alloc] initWithAttributedString:subtitleAttributedString(@"")];
  DYNode *const subtitleLabelNode = [DYNode newWithView:_subtitleLabel];
  subtitleLabelNode.size = [DYSize W:DYDimension.Grow H:[DYDimension Fixed:kDESubtitleHeight]];
  [self.root addChild:subtitleLabelNode];

  return self;
}

- (void)configureWithModel:(DESystemPublishingWizardHeaderStepModel *)model
{
  [_titleLabel setAttributedString:titleAttributedString(model.title)];
  [_subtitleLabel setAttributedString:subtitleAttributedString(model.subtitle)];

  NSImage *statusImage = nil;
  BOOL showStatus = YES;
  switch (model.stepStatus) {
    case DEPublishingStepStatusComplete:
      statusImage =
        [[NSImage imageNamed:@"icon_export_step_completed"] tintWithColor:[NSColor deSystemMakerCompletedGreen]];
      break;
    case DEPublishingStepStatusIncomplete:
      statusImage = [[NSImage imageNamed:@"icon_warning"] tintWithColor:[NSColor redColor]];
      break;
    case DEPublishingStepStatusDefault:
      showStatus = NO;
      break;
    default:
      DE_SWITCH_UNEXPECTED_VALUE_REPORT(DEPublishingStepStatus, model.stepStatus);
      break;
  }

  if (statusImage) {
    // Only change image if it not nil, otherwise causes jumping when selecting the step
    _stepStatusIcon.image = statusImage;
  }

  _stepStatusIconNode.enable = showStatus;
}

static NSAttributedString *titleAttributedString(NSString *string)
{
  return [[NSAttributedString alloc] initWithString:string
                                         attributes:@ {
                                           NSFontAttributeName : [NSFont systemFontOfSize:11.
                                                                                   weight:NSFontWeightSemibold],
                                           NSForegroundColorAttributeName : [NSColor deUIBlack100],
                                         }];
}

static NSAttributedString *subtitleAttributedString(NSString *string)
{
  return [[NSAttributedString alloc] initWithString:string
                                         attributes:@ {
                                           NSFontAttributeName : [NSFont systemFontOfSize:11.
                                                                                   weight:NSFontWeightRegular],
                                           NSForegroundColorAttributeName : [NSColor deUIBlack60],
                                         }];
}

#pragma mark - Events

- (void)mouseEntered:(NSEvent *)event
{
  [super mouseEntered:event];

  [[DRCursor pointingHandCursor] push];
  _hoverView.alpha = 1.;
}

- (void)mouseExited:(NSEvent *)event
{
  [super mouseExited:event];
  [DRCursor pop];
  _hoverView.alpha = 0.;
}

@end
