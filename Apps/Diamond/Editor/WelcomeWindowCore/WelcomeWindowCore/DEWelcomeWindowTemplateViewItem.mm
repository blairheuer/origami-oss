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

#import "DEWelcomeWindowTemplateViewItem.h"

#import <AVFoundation/AVFoundation.h>

#import <DEView/DEView.h>
#import <EditorRemodel/DEWelcomeWindowItem.h>
#import <OrigamiStyles/NSColor+DEColors.h>
#import <OrigamiStyles/NSFont+DEFonts.h>
#import <Utils/DESafeAccess.h>

NS_ASSUME_NONNULL_BEGIN

/*
 The overall approach for the displaying video cells for the Welcome Window is the following:

 If a cell has a video to display, it should also have a preview image of the first frame of the video.
 in the "bin" folder there should be a program (videoPreviewGenerator) to help you generate those previews in case they haven't been generated.

 Initially we only display the images to achieve a 60fps scrolling performance. Once the mouse enter one of the cells we start loading the video player
 We schedule this process with a timer, that can be cancelled once the mouse exits the cell.
 The main reason for the timer is that we don't want to create videos while scrolling, so we want to make sure the mouse has been over the cell for X amount of time.

 Once we have a better signal we start creating the Video Player, then we need to observe the property "readyForDisplay" otherwise we would show an empty layer creating a "flickering" effect.
 Finally we start the playback and fade out the image to make a smooth unnoticeable transition.
 */

@implementation DEWelcomeWindowTemplateViewItem {
  NSTextField *_Nullable _titleField;
  NSTextField *_Nullable _descField;
  NSImageView *_Nullable _imgView;

  AVAsset *_Nullable _videoAsset;
  AVPlayerLayer *_Nullable _videoLayer;
  AVPlayerItem *_Nullable _playerItem;
  AVQueuePlayer *_Nullable _player;
  AVPlayerLooper *_Nullable _playerLooper;

  NSTimer *_Nullable _playbackTimer;
  BOOL _needsToClearObservation;
}

#pragma mark - Creation

- (void)loadView
{
  DEView *view = [[DEView alloc] initWithFrame:NSZeroRect];
  view.wantsMouseMovedEvents = YES;
  _needsToClearObservation = NO;
  self.view = view;
}

- (void)viewDidLoad
{
  const auto mediaFrame = NSMakeRect(0, 0, 156, 279);

  NSImageView *const imgView = [[NSImageView alloc] initWithFrame:mediaFrame];
  imgView.wantsLayer = YES;

  AVPlayerLayer *const videoLayer = [AVPlayerLayer new];
  videoLayer.frame = mediaFrame;
  videoLayer.borderColor = [NSColor fbeWelcomeWindowTemplateCellBorderColor].CGColor;
  videoLayer.borderWidth = 1;
  videoLayer.cornerRadius = 4;
  videoLayer.masksToBounds = YES;

  imgView.layer.borderColor = [NSColor fbeWelcomeWindowTemplateCellBorderColor].CGColor;
  imgView.layer.borderWidth = 1;
  imgView.layer.cornerRadius = 4;
  imgView.layer.masksToBounds = YES;
  imgView.imageScaling = NSImageScaleProportionallyUpOrDown;

  NSTextField *const titleField = [NSTextField labelWithString:@""];
  titleField.drawsBackground = NO;
  titleField.font = [NSFont fbeWelcomeWindowTemplatesTitleFont];
  titleField.frame = NSMakeRect(0, 289, 156, 14);

  NSTextField *const descField = [NSTextField labelWithString:@""];
  descField.drawsBackground = NO;
  descField.maximumNumberOfLines = 2;
  descField.cell.wraps = YES;
  descField.frame = NSMakeRect(0, 307, 156, 28);

  [self.view addSubview:imgView];
  [self.view addSubview:titleField];
  [self.view addSubview:descField];
  [self.view.layer addSublayer:videoLayer];

  _imgView = imgView;
  _videoLayer = videoLayer;
  _titleField = titleField;
  _descField = descField;
}

#pragma mark - Mouse Events

- (void)_updateViewStateWithMousePosition:(CGPoint)point
{
  NSCollectionView *collectionView = DESafeCastToClass(self.view.superview, NSCollectionView);
  if (!collectionView) {
    [self _switchToVideoPlayer];
    return;
  }

  NSScrollView *scrollView = collectionView.enclosingScrollView;

  const CGPoint viewLocation = [self.view convertPoint:point fromView:nil];
  const CGPoint scrollLocation = [scrollView convertPoint:point fromView:nil];

  if (CGRectContainsPoint(self.view.bounds, viewLocation) && CGRectContainsPoint(scrollView.bounds, scrollLocation)) {
    [self _switchToVideoPlayer];
  } else {
    [self _switchBackStateToImagePreview];
  }
}

- (void)mouseEntered:(NSEvent *)event
{
  [self _updateViewStateWithMousePosition:event.locationInWindow];
}

- (void)mouseExited:(NSEvent *)event
{
  [self _switchBackStateToImagePreview];
}

- (void)mouseMoved:(NSEvent *)event
{
  [self _updateViewStateWithMousePosition:event.locationInWindow];
}

#pragma mark - Configuration

- (void)prepareForReuse
{
  [super prepareForReuse];

  [self _clearVideoObservation];

  [_playbackTimer invalidate];
  _playbackTimer = nil;
  [_player pause];

  _playerItem = nil;
  _player = nil;
  _playerLooper = nil;
  _videoLayer.player = nil;
  _imgView.hidden = NO;
}

- (void)setImageSize:(CGSize)imageSize
{
  _imageSize = imageSize;
  const auto mediaFrame = NSMakeRect(0, 0, imageSize.width, imageSize.height);
  _imgView.frame = mediaFrame;
  _videoLayer.frame = mediaFrame;
  _titleField.frame = NSMakeRect(0, imageSize.height + 8, imageSize.width, 17);
  _descField.frame = NSMakeRect(0, imageSize.height + 28, imageSize.width, 28);
}

- (void)setItem:(nullable DEWelcomeWindowItem *)item
{
  _item = item;

  [item
    matchTemplate:^(DEWelcomeWindowTemplateModel *_Nonnull model) {
      _titleField.stringValue = model.title;

      NSString *detailsText = model.details;
      NSFont *font = [NSFont fbeWelcomeWindowTemplatesDetailsFont];
      NSColor *textColor = [NSColor fbeWelcomeWindowTemplateCellDetailsTextColor];
      NSMutableParagraphStyle *textParagraph = [NSMutableParagraphStyle new];
      [textParagraph setMaximumLineHeight:14.0];

      NSDictionary *attrDic = @ {
        NSFontAttributeName : font,
        NSForegroundColorAttributeName : textColor,
        NSParagraphStyleAttributeName : textParagraph
      };
      NSAttributedString *attrString = [[NSAttributedString alloc] initWithString:detailsText attributes:attrDic];

      self->_descField.attributedStringValue = attrString;

      self->_videoAsset = model.video;
      if (model.image.isValid) {
        self->_imgView.image = model.image;
        self->_imgView.hidden = NO;
      } else {
        self->_imgView.image = [NSImage imageNamed:@"welcome_window_template_placeholder"];
        self->_imgView.hidden = NO;
      }
    }
        component:nil];
}

#pragma mark - Playback Handling

- (void)_scheduleVideoPlayback
{
  AVAsset *const videoAsset = _videoAsset;
  if (!_player && videoAsset) {
    AVPlayerItem *const playerItem = [AVPlayerItem playerItemWithAsset:videoAsset];
    AVQueuePlayer *const player = [AVQueuePlayer queuePlayerWithItems:@[ playerItem ]];
    _playerItem = playerItem;
    _player = player;
    _playerLooper = [AVPlayerLooper playerLooperWithPlayer:player templateItem:playerItem];
    _videoLayer.player = player;
    [_videoLayer addObserver:self forKeyPath:@"readyForDisplay" options:0 context:nil];
    _needsToClearObservation = YES;
  } else if (_player) {
    [self _startVideoPlayback];
  }
}

- (void)_switchToVideoPlayer
{
  [_playbackTimer invalidate];
  auto __weak weakSelf = self;
  _playbackTimer = [NSTimer scheduledTimerWithTimeInterval:0.1
                                                   repeats:NO
                                                     block:^(NSTimer *_Nonnull timer) {
                                                       [weakSelf _scheduleVideoPlayback];
                                                     }];
}

- (void)_switchBackStateToImagePreview
{
  [_playbackTimer invalidate];
  _playbackTimer = nil;
  [_player pause];
  [_player seekToTime:kCMTimeZero];

  _imgView.hidden = NO;
}

- (void)_startVideoPlayback
{
  [self _clearVideoObservation];
  [_player play];
  _imgView.animator.hidden = YES;
}

- (void)observeValueForKeyPath:(nullable NSString *)keyPath
                      ofObject:(nullable id)object
                        change:(nullable NSDictionary<NSKeyValueChangeKey, id> *)change
                       context:(nullable void *)context
{
  if (object == _videoLayer && [keyPath isEqualToString:@"readyForDisplay"]) {
    auto __weak weakSelf = self;
    dispatch_async(dispatch_get_main_queue(), ^{
      [weakSelf _startVideoPlayback];
    });
  }
}

- (void)dealloc
{
  [self _clearVideoObservation];
}

- (void)_clearVideoObservation
{
  if (_needsToClearObservation) {
    [_videoLayer removeObserver:self forKeyPath:@"readyForDisplay"];
    _needsToClearObservation = NO;
  }
}

@end

NS_ASSUME_NONNULL_END
