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

#import "DEComponentPopoverViewAudioPreviewViewController.h"

#import <AVKit/AVPlayerView.h>

#import <EditorLib/DEResourceManager.h>
#import <EditorUtils/NSBundle+ImageLoading.h>
#import <Model/DEValue.h>
#import <ViewUtils/DEImageView.h>

static const CGFloat kDEAudioPreviewHeight = 160.0;
static const CGFloat kDEAudioPreviewWidth = 300.0;

@interface DEComponentPopoverViewAudioPreviewViewController () {
  DEValue *_value;
  DEResourceManager *_resourceManager;
}
@property (nonatomic, strong) AVPlayerView *view;
@end

@implementation DEComponentPopoverViewAudioPreviewViewController
@dynamic view;
@synthesize mediaCoordinator = _mediaCoordinator;
@synthesize editorInterface = _editorInterface;
@synthesize editor = _editor;

- (instancetype)initWithVideoValue:(DEValue *)value resourceManager:(DEResourceManager *)resourceManager
{
  self = [super initWithNibName:nil bundle:nil];
  if (!self) {
    return nil;
  }

  _value = value;
  _resourceManager = resourceManager;

  return self;
}

- (void)loadView
{
  self.view = [[AVPlayerView alloc] initWithFrame:{.size = CGSizeMake(kDEAudioPreviewWidth, kDEAudioPreviewHeight)}];

  // Use the customized music note image to replace the default thumbnail for audio preview.
  NSImage *const image = [self.class bundleImageNamed:@"music_note_large"];
  DEImageView *const imagePreview = [[DEImageView alloc] initWithFrame:NSZeroRect];
  imagePreview.image = image;
  imagePreview.imageAlignment = NSImageAlignCenter;
  imagePreview.frame = CGRectMake(0, 0, kDEAudioPreviewWidth, kDEAudioPreviewHeight);
  imagePreview.backgroundColor = [NSColor darkGrayColor];
  [self.view.contentOverlayView addSubview:imagePreview];
}

- (void)viewDidLoad
{
  [super viewDidLoad];

  if (const auto url = [_resourceManager previewURLForMedia:_value.opaqueValue]) {
    self.view.player = [AVPlayer playerWithURL:url];
    [self.view.player play];
  }
}

@end
