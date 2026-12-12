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

#import "DERecordReviewView.h"

#import <AVFoundation/AVFoundation.h>
#import <AVKit/AVKit.h>

#import <EditorAnalytics/DEAnalytics.h>
#import <EditorAnalytics/DEFalcoAnalytics.h>
#import <OrigamiStyles/NSFont+DEFonts.h>

#import "DERecordController.h"

const CGFloat kRecordReviewVideoSpacing = 100;
const CGFloat kRecordReviewButtonGap = 12;
const CGFloat kRecordReviewButtonHeight = 32;
const CGFloat kRecordReviewCancelButtonWidth = 79;
const CGFloat kRecordReviewSecondaryButtonWidth = 96;
const CGFloat kRecordReviewPreviewCheckboxWidth = 180;
const CGFloat kRecordReviewControlsMinimumMiddleGap = 80;

@implementation DERecordReviewView {
  NSURL *_videoURL;
  AVPlayerView *_playerView;

  CGSize _videoNaturalSize;
  CGFloat _videoDuration;

  NSButton *_cancelButton;
  NSButton *_trimButton;
  NSButton *_saveButton;
  NSButton *_useAsPreviewButton;
}

- (instancetype)initWithVideoURL:(NSURL *)videoURL
{
  self = [super init];
  if (!self) {
    return nil;
  }

  self.appearance = [NSAppearance appearanceNamed:NSAppearanceNameVibrantDark];
  self.blendingMode = NSVisualEffectBlendingModeWithinWindow;
  self.wantsLayer = YES;
  self.layer.backgroundColor = [NSColor colorWithWhite:76.0 / 255. alpha:1].CGColor;

  _cancelButton =
    [self _buttonWithTitle:NSLocalizedString(@"Discard", @"Button title for discarding recording of composition.")
                    action:@selector(cancelButtonClicked:)];
  unichar deleteKey = NSBackspaceCharacter;
  [_cancelButton setKeyEquivalent:[NSString stringWithCharacters:&deleteKey length:1]];
  [_cancelButton setKeyEquivalentModifierMask:NSEventModifierFlagCommand];

  _trimButton =
    [self _buttonWithTitle:NSLocalizedString(@"Trim", @"Button title for trimming recording of composition.")
                    action:@selector(trimButtonClicked:)];
  [_trimButton setKeyEquivalent:@"t"];
  [_trimButton setKeyEquivalentModifierMask:NSEventModifierFlagCommand];

  _saveButton = [self
    _buttonWithTitle:NSLocalizedString(@"Save\u2026", @"Button title for saving recording of composition locally.")
              action:@selector(saveButtonClicked:)];
  _useAsPreviewButton = [NSButton new];
  _useAsPreviewButton.buttonType = NSButtonTypeSwitch;
  _useAsPreviewButton.title =
    NSLocalizedString(@"Use as Preview", @"Checkbox title for using a recording as the document preview.");
  _useAsPreviewButton.font = [NSFont fbeRecordingReviewButtonFont];
  _useAsPreviewButton.accessibilityIdentifier = @"record-review-use-as-preview-checkbox";
  [self addSubview:_useAsPreviewButton];
  [_saveButton setKeyEquivalent:@"\r"]; // return

  _videoURL = videoURL;

  // NOTE: AVPlayerView uses autolayout, so putting it as a subview in this window causes all views to do
  // implicit autolayout and leads us to clowntown. To work around this, we put it in a borderless child
  // window above us so that it looks like it is in our window.
  _playerView = [AVPlayerView new];

  auto __weak weakSelf = self;
  AVURLAsset *asset = [AVURLAsset URLAssetWithURL:_videoURL options:nil];
  [asset loadValuesAsynchronouslyForKeys:@[ @"tracks", @"duration" ]
                       completionHandler:^{
                         auto strongSelf = weakSelf;
                         if (!strongSelf) {
                           return;
                         }

                         strongSelf->_videoDuration = CMTimeGetSeconds(asset.duration);

                         AVAssetTrack *track = [[asset tracksWithMediaType:AVMediaTypeVideo] firstObject];
                         CGSize videoSize = CGSizeApplyAffineTransform(track.naturalSize, track.preferredTransform);
                         strongSelf->_videoNaturalSize = CGSizeMake(fabs(videoSize.width), fabs(videoSize.height));

                         AVPlayerItem *playerItem = [AVPlayerItem playerItemWithAsset:asset];
                         dispatch_async(dispatch_get_main_queue(), ^{
                           [weakSelf setupVideoPlayerWithPlayerItem:playerItem];
                         });
                       }];

  _trimming = NO;

  return self;
}

- (BOOL)useAsPreview
{
  return _useAsPreviewButton.state == NSControlStateValueOn;
}

- (void)viewWillMoveToWindow:(NSWindow *)newWindow
{
  if (newWindow) { // being added to the window
    NSWindow *window = [[NSWindow alloc] initWithContentRect:NSZeroRect
                                                   styleMask:NSWindowStyleMaskBorderless
                                                     backing:NSBackingStoreBuffered
                                                       defer:NO];
    window.collectionBehavior = NSWindowCollectionBehaviorFullScreenAuxiliary;
    window.level = NSStatusWindowLevel;
    window.contentView = _playerView;
    [newWindow addChildWindow:window ordered:NSWindowAbove];
  } else { // being removed from the window
    [_playerView.window orderOut:self];
    [_playerView.window.parentWindow removeChildWindow:_playerView.window];
  }

  [super viewWillMoveToWindow:newWindow];
}

- (void)setupVideoPlayerWithPlayerItem:(AVPlayerItem *)playerItem
{
  CGRect playerFrame = [_playerView.window.parentWindow convertRectToScreen:[self videoFrame]];
  [_playerView.window setFrame:playerFrame display:YES];

  AVPlayer *player = [AVPlayer playerWithPlayerItem:playerItem];
  _playerView.player = player;
  [player play];

  [self setNeedsLayout:YES];
}

- (BOOL)isFlipped
{
  return YES;
}

- (NSButton *)_buttonWithTitle:(NSString *)title action:(SEL)action
{
  NSButton *button = [NSButton new];
  button.bezelStyle = NSBezelStyleRounded;
  button.title = title;
  button.font = [NSFont fbeRecordingReviewButtonFont];
  button.target = self;
  button.action = action;
  [self addSubview:button];
  return button;
}

- (void)layout
{
  [super layout];

  NSRect videoFrame = [self videoFrame];

  const CGFloat y =
    floor(videoFrame.origin.y + videoFrame.size.height + (kRecordReviewVideoSpacing - kRecordReviewButtonHeight) / 4);

  // Make sure that controls do not get too small under small videos.
  CGRect controlsFrame = videoFrame;
  CGFloat rightControlsWidth =
    kRecordReviewSecondaryButtonWidth + kRecordReviewButtonGap + kRecordReviewSecondaryButtonWidth;
  CGFloat minimumControlWidth = kRecordReviewCancelButtonWidth + kRecordReviewButtonGap +
    kRecordReviewPreviewCheckboxWidth + kRecordReviewControlsMinimumMiddleGap + rightControlsWidth;
  if (controlsFrame.size.width < minimumControlWidth) {
    controlsFrame.origin.x -= floor((minimumControlWidth - controlsFrame.size.width) / 2.0);
    controlsFrame.size.width = minimumControlWidth;
  }

  const CGFloat left = floor(NSMinX(controlsFrame) - 6);
  _cancelButton.frame = NSMakeRect(left, y, kRecordReviewCancelButtonWidth, kRecordReviewButtonHeight);
  _useAsPreviewButton.frame =
    NSMakeRect(NSMaxX(_cancelButton.frame) + kRecordReviewButtonGap, y + 6, kRecordReviewPreviewCheckboxWidth, 20);

  CGFloat right = floor(NSMaxX(controlsFrame) + 6);
  _saveButton.frame = NSMakeRect(
    right - kRecordReviewSecondaryButtonWidth, y, kRecordReviewSecondaryButtonWidth, kRecordReviewButtonHeight);
  right = NSMinX(_saveButton.frame) - kRecordReviewButtonGap;
  _trimButton.frame = NSMakeRect(
    right - kRecordReviewSecondaryButtonWidth, y, kRecordReviewSecondaryButtonWidth, kRecordReviewButtonHeight);
}

- (NSRect)videoFrame
{
  // NOTE: We need to position the controls at the edges of the video, so we cannot just use
  // resize aspect on the video layer, but rather need to figure it out.
  NSRect bounds = self.bounds;

  CGSize maxVideoSize = (CGSize) {
    .width = bounds.size.width - 2 * kRecordReviewVideoSpacing,
    .height = bounds.size.height - 2 * kRecordReviewVideoSpacing,
  };

  CGSize videoSize = _videoNaturalSize;

  // Scale down to fit vertically if too tall.
  if (videoSize.height > maxVideoSize.height) {
    CGFloat scale = maxVideoSize.height / videoSize.height;
    videoSize = (CGSize) {floor(videoSize.width * scale), floor(videoSize.height * scale)};
  }

  // Then scale down to fit horizontally if too wide.
  if (videoSize.width > maxVideoSize.width) {
    CGFloat scale = maxVideoSize.width / videoSize.width;
    videoSize = (CGSize) {floor(videoSize.width * scale), floor(videoSize.height * scale)};
  }

  return (NSRect) {
    .origin =
      (CGPoint) {
        // Center on the screen
        floor(bounds.origin.x + (bounds.size.width - videoSize.width) / 2),
        floor(bounds.origin.y + (bounds.size.height - videoSize.height) / 2),
      },
    .size = videoSize,
  };
}

- (void)trimVideo
{
  AVAssetExportSession *assetExportSession =
    [[AVAssetExportSession alloc] initWithAsset:_playerView.player.currentItem.asset
                                     presetName:AVAssetExportPresetPassthrough];

  CMTime start = [_playerView.player.currentItem reversePlaybackEndTime];
  CMTime end = [_playerView.player.currentItem forwardPlaybackEndTime];
  CMTimeRange timeRange = CMTimeRangeFromTimeToTime(start, end);
  [assetExportSession setTimeRange:timeRange];

  assetExportSession.outputURL = [DERecordController temporaryVideoURL];
  assetExportSession.outputFileType = AVFileTypeQuickTimeMovie;

  auto __weak weakSelf = self;
  [assetExportSession exportAsynchronouslyWithCompletionHandler:^{
    if (assetExportSession.status == AVAssetExportSessionStatusCompleted) {
      auto strongSelf = weakSelf;
      if (!strongSelf) {
        return;
      }

      strongSelf->_videoURL = assetExportSession.outputURL;
      [[DEAnalytics sharedAnalytics] trackEventWithName:DEAnalyticsEvent.RecordingTrimSucceeded];
      [[DEFalcoAnalytics sharedAnalytics] logRecordingTrimSucceeded];
    } else if (assetExportSession.status == AVAssetExportSessionStatusFailed) {
      dispatch_async(dispatch_get_main_queue(), ^{
        NSAlert *alert = [NSAlert new];
        alert.messageText =
          NSLocalizedString(@"Trimming Failed", @"Message text in alert indicating that trimming video failed.");
        alert.informativeText =
          NSLocalizedString(@"Please try again.", @"Informative text in alert indicating that trimming video failed.");
        [alert runModal];
      });
      [[DEAnalytics sharedAnalytics] trackEventWithName:DEAnalyticsEvent.RecordingTrimFailed];
      [[DEFalcoAnalytics sharedAnalytics] logRecordingTrimFailed];
    }
  }];
}

#pragma mark - Selectors

- (void)cancelButtonClicked:(NSButton *)sender
{
  [self.delegate recordReviewViewShouldCancel:self];
}

- (void)trimButtonClicked:(NSButton *)sender
{
  [self buttonsEnabled:NO];
  _trimming = YES;

  auto __weak weakSelf = self;
  [_playerView beginTrimmingWithCompletionHandler:^(AVPlayerViewTrimResult result) {
    auto strongSelf = weakSelf;
    if (!strongSelf) {
      return;
    }

    if (result == AVPlayerViewTrimOKButton) {
      [strongSelf trimVideo];
    } else {
      [[DEAnalytics sharedAnalytics] trackEventWithName:DEAnalyticsEvent.RecordingTrimCancelled];
      [[DEFalcoAnalytics sharedAnalytics] logRecordingTrimCancelled];
    }

    [strongSelf buttonsEnabled:YES];
    strongSelf->_trimming = NO;
  }];
}

- (void)saveButtonClicked:(NSButton *)sender
{
  [self.delegate recordReviewView:self shouldSaveVideoURL:_videoURL useAsPreview:self.useAsPreview];
}

- (void)buttonsEnabled:(BOOL)enabled
{
  _cancelButton.enabled = enabled;
  _trimButton.enabled = enabled;
  _saveButton.enabled = enabled;
  _useAsPreviewButton.enabled = enabled;
}

@end
