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

#import "DEComponentPopoverLottiePreviewViewController.h"

#import <DEView/DEView.h>
#import <EditorLib/DEResourceManager.h>
#import <LottieInteropObjcSwift/LottieInteropObjcSwift-Swift.h>
#import <Model/DEValue.h>

@interface DEComponentPopoverLottiePreviewViewController () {
  DEValue *_value;
  DEResourceManager *_resourceManager;
  CGSize _viewSize;
}
@property (nonatomic, strong) DEView *view;
@end

@implementation DEComponentPopoverLottiePreviewViewController
@dynamic view;
@synthesize mediaCoordinator = _mediaCoordinator;
@synthesize editorInterface = _editorInterface;
@synthesize editor = _editor;

- (instancetype)initWithLottieValue:(DEValue *)value resourceManager:(DEResourceManager *)resourceManager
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
  _viewSize = [_resourceManager aspectRatioPreviewSizeForOpaque:_value.opaqueValue];
  self.view = [[DEView alloc] initWithFrame:{.size = _viewSize}];
}

- (void)_finishCreatingLottieLayer:(DotLottieOrigami *)dotLottie
{
  auto lottieLayer = [[LottieOrigamiLayer alloc] initWithLottieFile:dotLottie animationId:nil];
  [self.view.layer addSublayer:(CALayer *)lottieLayer.mainLayer];
  lottieLayer.viewFrame = {CGPointZero, _viewSize};
  [lottieLayer playWithCompletion:^(BOOL) {
  }];
  lottieLayer.loop = YES;
}

- (void)viewDidLoad
{
  [super viewDidLoad];
  auto __weak weakSelf = self;
  NSURL *fileURL = [_resourceManager previewURLForMedia:_value.opaqueValue];
  [DotLottieOrigami loadDottieFileAsyncWithFilepath:fileURL.path
                                      dispatchQueue:dispatch_get_global_queue(DISPATCH_QUEUE_PRIORITY_DEFAULT, 0)
                                         completion:^(DotLottieOrigami *_Nullable dotLottie, NSError *_Nullable error) {
                                           if (dotLottie && !error) {
                                             dispatch_async(dispatch_get_main_queue(), ^{
                                               [weakSelf _finishCreatingLottieLayer:dotLottie];
                                             });
                                           }
                                         }];
}

@end
