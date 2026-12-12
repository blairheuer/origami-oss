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

#import "DEProgressController.h"

#import <DEReportObjC/DEReportObjC.h>

#import "DEProgressView.h"

NS_ASSUME_NONNULL_BEGIN

@interface DEProgressController () <DEProgressViewDelegate>
@end

@implementation DEProgressController {
  NSWindow *_progressWindow;
  DEProgressView *_progressView;

  CGFloat _progress;
  NSString *_progressMessage;

  NSUInteger _seenProgressCount;
  BOOL _active;
}

- (instancetype)init
{
  self = [super init];
  if (!self) {
    return nil;
  }

  [self _reset];

  return self;
}

- (void)_reset
{
  _expectedProgressCount = 1;
  _seenProgressCount = 0;
  _active = NO;
}

- (void)updateProgress:(CGFloat)progress withMessage:(nullable NSString *)message
{
  DEReportMustFixIfNotMainThread();

  if (progress == 0 && !_active) {
    // Progress should always start with 0, so activate when the first of these is seen.
    _active = YES;
  } else if (progress > 0 && !_active) {
    // If non-zero progress and not active, we want to ignore this update, since we were likely deactivated.
    return;
  }

  if (_progress != progress) {
    _progress = progress;
    // Displayed progress in the view is based on how many expected progresses we have.
    CGFloat seenProgress = (CGFloat)_seenProgressCount; // Need to cast to CGFloat
    CGFloat expectedProgress = (CGFloat)_expectedProgressCount; // Need to cast to CGFloat
    _progressView.progress = (seenProgress + _progress) / expectedProgress;
  }

  if (_progressMessage != message || ![_progressMessage isEqualToString:message]) {
    _progressMessage = [message copy];
    _progressView.message = _progressMessage ?: @"";
  }

  if (message == nil) {
    // A nil message means that the progress is done and should only be received once per progress.
    _seenProgressCount++;
    if (_expectedProgressCount == _seenProgressCount) {
      [self hideProgress];
      [self _reset];
    }
  } else {
    [self _showProgress];
  }
}

- (void)_showProgress
{
  DEReportMustFixIfNotMainThread();

  if (_progressWindow) {
    return;
  }

  _progressWindow = [[NSWindow alloc] initWithContentRect:[DEProgressView preferredFrame]
                                                styleMask:NSWindowStyleMaskTitled
                                                  backing:NSBackingStoreBuffered
                                                    defer:NO];
  _progressWindow.releasedWhenClosed = NO; // We will nil out when done

  _progressView = [DEProgressView new];
  _progressView.delegate = self;
  _progressView.message = _progressMessage ?: @"";
  _progressView.progress = _progress;
  _progressWindow.contentView = _progressView;

  if (self.parentWindow) {
    [self.parentWindow beginSheet:_progressWindow completionHandler:NULL];
  } else {
    [_progressWindow makeKeyAndOrderFront:nil];
    [_progressWindow center];
  }
}

- (void)hideProgress
{
  DEReportMustFixIfNotMainThread();

  if (!_progressWindow) {
    return;
  }

  if (_parentWindow) {
    [_parentWindow endSheet:_progressWindow];
  } else {
    [_progressWindow orderOut:nil];
  }

  _progressView = nil;
  _progressWindow = nil;
}

- (void)setExpectedProgressCount:(NSUInteger)expectedProgressCount
{
  _expectedProgressCount = expectedProgressCount;
  _seenProgressCount = 0;
}

#pragma mark - DEProgressViewDelegate

- (void)progressViewShouldCancel:(DEProgressView *)progressView
{
  DEReportMustFixIfNotMainThread();

  [self hideProgress];
  [self _reset];
  [self.delegate progressControllerShouldCancel:self];
}

@end

NS_ASSUME_NONNULL_END
