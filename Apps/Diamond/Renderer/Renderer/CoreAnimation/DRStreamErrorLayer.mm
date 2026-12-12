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

#import "DRStreamErrorLayer.h"

#import <Foundation/Foundation.h>

#if TARGET_OS_IPHONE
#import <UIKit/UIKit.h>
#endif

#import <Common/DPlatformDefines.h>
#import <DEReportObjC/DEReportObjC.h>
#import <diamond/foundation/media_capture.h>

@implementation DRStreamErrorLayer {
  CALayer *_icon;
  CGSize _iconSize;
  CATextLayer *_title;
  CATextLayer *_subtitle;
}

- (instancetype)init
{
  self = [super init];
  if (!self) {
    return nil;
  }

  self.delegate = (id<CALayerDelegate>)self.class;
  self.backgroundColor = [DRColor blackColor].CGColor;

  _title = [CATextLayer layer];
  _title.delegate = (id<CALayerDelegate>)self.class;
  _title.foregroundColor = [DRColor whiteColor].CGColor;
  _title.alignmentMode = kCAAlignmentCenter;
  _title.wrapped = YES;
  [self addSublayer:_title];

  _subtitle = [CATextLayer layer];
  _subtitle.delegate = (id<CALayerDelegate>)self.class;
  _subtitle.foregroundColor = [[DRColor whiteColor] colorWithAlphaComponent:0.5].CGColor;
  _subtitle.alignmentMode = kCAAlignmentCenter;
  _subtitle.wrapped = YES;
  [self addSublayer:_subtitle];

  _icon = [CALayer layer];
  _icon.delegate = (id<CALayerDelegate>)self.class;
  [self addSublayer:_icon];

  return self;
}

- (void)setContentsScale:(CGFloat)contentsScale
{
  [super setContentsScale:contentsScale];

  _title.contentsScale = contentsScale;
  _subtitle.contentsScale = contentsScale;
  _icon.contentsScale = contentsScale;
}

- (void)setStreamIdentifier:(DRIdentifier)streamIdentifier
{
  if (_streamIdentifier == streamIdentifier) {
    return;
  }

  _streamIdentifier = streamIdentifier;

  [self config];

  [self setNeedsLayout];
}

// Prevent actions on our sublayers
+ (id<CAAction>)actionForLayer:(CALayer *)layer forKey:(NSString *)event
{
  return (id)[NSNull null];
}

- (void)config
{
  NSString *titleString;
  switch (_streamIdentifier) {
    case diamond::engine::cameraVideoStreamDisabledID:
    case diamond::engine::worldTrackingCameraStreamDisabledID:
      titleString = NSLocalizedString(@"Camera stream for this layer is disabled", @"");
      break;

    case diamond::engine::cameraVideoStreamRemoteID:
      titleString = NSLocalizedString(@"Camera stream is running on connected device", @"");
      break;

    case diamond::engine::cameraVideoStreamUnavailableFrontID:
      titleString = NSLocalizedString(@"Front-facing camera is unavailable", @"");
      break;

    case diamond::engine::cameraVideoStreamUnavailableRearID:
      titleString = NSLocalizedString(@"Rear-facing camera is unavailable", @"");
      break;

    case diamond::engine::cameraVideoStreamUnavailableDirectionID:
      titleString = NSLocalizedString(@"Invalid camera direction", @"");
      break;

    case diamond::engine::cameraVideoStreamRuntimeErrorID:
      titleString = NSLocalizedString(@"Camera failed to load", @"");
      break;

    case diamond::engine::cameraVideoStreamInUseByOtherClientID:
      titleString = NSLocalizedString(@"Camera is being used by other Apps", @"");
      break;

    case diamond::engine::cameraVideoStreamUnavailableMultipleAppsID:
      titleString = NSLocalizedString(@"Camera is unavailable in the background", @"");
      break;

    case diamond::engine::worldTrackingCameraStreamUnavailableID:
      titleString = NSLocalizedString(@"Camera is unavailable", @"");
      break;

    default:
      break;
  }
  if (titleString) {
    self.opacity = 1.0;
    _title.string = titleString;
  } else {
    self.opacity = 0.0;
    return; // No title, then not a valid error, so hide everything!
  }

  NSString *subtitleString;
  switch (_streamIdentifier) {
    case diamond::engine::cameraVideoStreamDisabledID:
      subtitleString = NSLocalizedString(@"Enable the Camera patch connected to this layer", @"");
      break;

    case diamond::engine::cameraVideoStreamRemoteID:
      subtitleString = NSLocalizedString(@"Only one layer can render the camera stream", @"");
      break;

    case diamond::engine::cameraVideoStreamUnavailableFrontID:
      subtitleString = NSLocalizedString(
        @"Currently streaming rear-facing camera - only one direction can be displayed at a time", @"");
      break;

    case diamond::engine::cameraVideoStreamUnavailableRearID:
      subtitleString = NSLocalizedString(
        @"Currently streaming front-facing camera - only one direction can be displayed at a time", @"");
      break;

    case diamond::engine::cameraVideoStreamUnavailableDirectionID:
      subtitleString = NSLocalizedString(@"Invalid camera direction specified for streaming", @"");
      break;

    case diamond::engine::cameraVideoStreamRuntimeErrorID:
      subtitleString = NSLocalizedString(@"Camera is unavailable with an unspecified error.", @"");
      break;

    case diamond::engine::cameraVideoStreamInUseByOtherClientID:
      subtitleString = NSLocalizedString(@"Close other apps that are using the camera.", @"");
      break;

    case diamond::engine::cameraVideoStreamUnavailableMultipleAppsID:
      subtitleString = NSLocalizedString(@"Move this app to the foreground and avoid split view with other apps.", @"");
      break;

    case diamond::engine::worldTrackingCameraStreamDisabledID:
      subtitleString = NSLocalizedString(@"Enable the World Tracking patch connected to this layer", @"");
      break;

    case diamond::engine::worldTrackingCameraStreamUnavailableID:
      subtitleString =
        NSLocalizedString(@"Camera stream from the World Tracking patch is only available on iPhone.", @"");
      break;

    default:
      break;
  }
  if (subtitleString) {
    _subtitle.opacity = 1.0;
    _subtitle.string = subtitleString;
  } else {
    _subtitle.opacity = 0.0;
  }

  NSString *iconImageName;
  switch (_streamIdentifier) {
    case diamond::engine::cameraVideoStreamDisabledID:
    case diamond::engine::cameraVideoStreamUnavailableFrontID:
    case diamond::engine::cameraVideoStreamUnavailableRearID:
    case diamond::engine::cameraVideoStreamUnavailableDirectionID:
    case diamond::engine::cameraVideoStreamRuntimeErrorID:
    case diamond::engine::cameraVideoStreamInUseByOtherClientID:
    case diamond::engine::cameraVideoStreamUnavailableMultipleAppsID:
    case diamond::engine::worldTrackingCameraStreamDisabledID:
    case diamond::engine::worldTrackingCameraStreamUnavailableID: {
      iconImageName = @"StreamError";
      break;
    }

    case diamond::engine::cameraVideoStreamRemoteID: {
      iconImageName = @"StreamOnDevice";
      break;
    }

    default:
      DE_SWITCH_UNEXPECTED_VALUE_REPORT(DRIdentifier, _streamIdentifier);
      break;
  }
  if (iconImageName) {
#if TARGET_OS_IPHONE
    UIImage *iconImage = [UIImage imageNamed:iconImageName];
    _icon.contents = (id)iconImage.CGImage;
#else
    NSImage *iconImage = [[NSBundle bundleForClass:self.class] imageForResource:iconImageName];
    NSRect rect = NSMakeRect(0, 0, [iconImage size].width, [iconImage size].height);
    NSGraphicsContext *context = [NSGraphicsContext currentContext];
    CGImageRef iconImageRef = [iconImage CGImageForProposedRect:&rect context:context hints:NULL];
    _icon.contents = (__bridge id)iconImageRef;
#endif
    _iconSize = iconImage.size;
    _icon.opacity = 1.0;
  } else {
    _icon.opacity = 0.0;
  }
}

- (void)layoutSublayers
{
  [super layoutSublayers];

  const CGFloat verticalSpacing = 2;
  const CGFloat extraSpacingBetweenIconAndTitle = 12;

  const BOOL smallWidth = self.bounds.size.width < 120;

  // Computations

  const CGFloat minTextWidth = 56.0;
  const CGFloat textPadding = 16.0;
  CGSize textBoundingSize =
    CGSizeMake(MAX(minTextWidth, self.bounds.size.width - textPadding * 2), self.bounds.size.height);

  // Title Setup
  CGFloat titleFontSize = smallWidth ? 12 : 14;
  DRFont *titleFont = [DRFont systemFontOfSize:titleFontSize];
  _title.font = (__bridge CFTypeRef)titleFont;
  _title.fontSize = titleFontSize;
  CGRect titleRect = [_title.string boundingRectWithSize:textBoundingSize
                                                 options:NSStringDrawingUsesLineFragmentOrigin
                                              attributes:@{NSFontAttributeName : titleFont}
                                                 context:nil];

  // Subtitle Setup
  CGFloat subtitleFontSize = 12;
  DRFont *subtitleFont = [DRFont systemFontOfSize:subtitleFontSize];
  _subtitle.font = (__bridge CFTypeRef)subtitleFont;
  _subtitle.fontSize = subtitleFontSize;
  CGRect subtitleRect = [_subtitle.string boundingRectWithSize:textBoundingSize
                                                       options:NSStringDrawingUsesLineFragmentOrigin
                                                    attributes:@{NSFontAttributeName : subtitleFont}
                                                       context:nil];

  // Layout

  CGFloat y = self.bounds.size.height / 2; // Start from the center.

  // Show icon if we can fit it and the title within the bounds.
  CGFloat iconScale = (smallWidth ? 0.5 : 1.0);
  CGSize scaledIconSize = CGSizeMake(_iconSize.width * iconScale, _iconSize.height * iconScale);
  CGFloat heightNeededForIcon = scaledIconSize.height + 2 * verticalSpacing + extraSpacingBetweenIconAndTitle;
  BOOL showIcon = heightNeededForIcon + titleRect.size.height + verticalSpacing <= self.bounds.size.height;
  if (showIcon) {
    // Position above center, if it fits, otherwise at top.
    CGFloat iconY = MAX(y - scaledIconSize.height - verticalSpacing, verticalSpacing);
    _icon.opacity = 1.0;
    _icon.frame = {
      .origin =
        {
          (self.bounds.size.width - scaledIconSize.width) / 2,
          iconY,
        },
      .size = scaledIconSize,
    };
    // Shift start of title to be based on where we positioned this.
    y = iconY + heightNeededForIcon;
  } else {
    _icon.opacity = 0.0;
    // If no icon, then adjust y so that title will be centered vertically.
    y -= titleRect.size.height / 2;
  }

  // Always show the title.
  _title.frame = {
    .origin = {(self.bounds.size.width - titleRect.size.width) / 2, y},
    .size = titleRect.size,
  };
  y += titleRect.size.height + verticalSpacing;

  // Show subtitle if enough room left and we also showed the icon.
  BOOL showSubtitle = showIcon && y + subtitleRect.size.height + verticalSpacing <= self.bounds.size.height;
  if (showSubtitle) {
    _subtitle.opacity = 1.0;
    _subtitle.frame = {
      .origin = {(self.bounds.size.width - subtitleRect.size.width) / 2, y},
      .size = subtitleRect.size,
    };
  } else {
    _subtitle.opacity = 0.0;
  }
}

@end
