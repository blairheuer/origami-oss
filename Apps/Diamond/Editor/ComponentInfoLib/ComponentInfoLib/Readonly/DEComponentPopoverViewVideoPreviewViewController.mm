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

#import "DEComponentPopoverViewVideoPreviewViewController.h"

#import <AVKit/AVPlayerView.h>

#import <EditorLib/DEResourceManager.h>
#import <Model/DEValue.h>

@interface DEComponentPopoverViewVideoPreviewViewController () {
  DEValue *_value;
  DEResourceManager *_resourceManager;
}
@property (nonatomic, strong) AVPlayerView *view;
@end

@implementation DEComponentPopoverViewVideoPreviewViewController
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
  self.view = [[AVPlayerView alloc]
    initWithFrame:{.size = [_resourceManager aspectRatioPreviewSizeForOpaque:_value.opaqueValue]}];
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
