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

#import "DEFramesPerSecondView.h"

#import <queue>

#import <Renderer/DRDisplayLink.h>
#import <Utils/DRunLoopObserver.h>
#import <Utils/DSetterDefines.h>

@interface DEFramesPerSecondView () <DRDisplayLinkObserver>

@end

@implementation DEFramesPerSecondView {
  std::deque<DRDebugFrameSample> _renderedFrames;
  NSUInteger _numberOfFramesToSample;
}

- (instancetype)initWithFrame:(NSRect)frameRect
{
  self = [super initWithFrame:frameRect];
  if (self) {
    [self setNeedsDisplay:YES];
  }
  return self;
}

- (void)viewDidMoveToSuperview
{
  [super viewDidMoveToSuperview];
  if (self.superview) {
    [[DRDisplayLink sharedDisplayLink] addObserver:self];
  } else {
    [[DRDisplayLink sharedDisplayLink] removeObserver:self];
  }
}

- (void)displayLinkFiredPreStepFrame
{
  auto __weak weakSelf = self;
  [DRunLoopObserver performOnNextRunloop:^{
    [weakSelf setNeedsDisplay:YES];
  }];
}

- (void)drawRect:(NSRect)dirtyRect
{
  if (_numberOfFramesToSample > 0) {
    NSTimeInterval time = CACurrentMediaTime();

    // Drop the old samples
    while (_renderedFrames.size() + 1 > _numberOfFramesToSample) {
      _renderedFrames.pop_front();
    }

    // We just pass the time between frames as the frame time.
    CGFloat frameTime = 0;
    if (!_renderedFrames.empty()) {
      frameTime = time - _renderedFrames.back().frameTimestamp;
    }

    _renderedFrames.push_back({
      .frameTime = frameTime,
      .frameTimestamp = time,
    });
  }
}

- (std::deque<DRDebugFrameSample>)debugFrameSamples
{
  return _renderedFrames;
}

- (void)setDebugSampleLastXFrames:(NSUInteger)numberOfFramesToSample
{
  DSetterReturnIfSameValue(_numberOfFramesToSample, numberOfFramesToSample);
  _numberOfFramesToSample = numberOfFramesToSample;
  if (_numberOfFramesToSample <= 0) {
    // Clear the samples
    _renderedFrames.clear();
  }
}

@end
