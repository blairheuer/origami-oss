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

#include "CompositionDriverAppleImpl.h"

#import <QuartzCore/QuartzCore.h>

#include <cmath>

#if TARGET_OS_IPHONE
#import <UIKit/UIKit.h>
#endif

constexpr diamond::engine::Integer kDefaultFrameRate = 60;

@interface AppleDisplayLink : NSObject

@property(nonatomic, readwrite, assign) diamond::engine::Integer frameRate;

@property(nonatomic, readonly, assign)
    diamond::engine::Integer naturalFrameRate;

- (void)addDisplayLinkObs:
    (std::weak_ptr<diamond::client::AppleDisplayLinkObs>)obs;

- (void)startDisplayLink;

- (void)stopDisplayLink;

@end

@implementation AppleDisplayLink {
  std::weak_ptr<diamond::client::AppleDisplayLinkObs> _obs;
#if TARGET_OS_IPHONE
  NSThread* _displayLinkThread;
  CADisplayLink* _displayLink;
#else
  CVDisplayLinkRef _displayLink;
  dispatch_source_t _displayTimer;
  dispatch_queue_t _displayTimerQueue;
#endif
}

- (instancetype)init {
#if TARGET_OS_IPHONE
  _naturalFrameRate = static_cast<diamond::engine::Integer>(
      // This driver has no view or window from which to obtain a display.
      // ast-grep-ignore: common/objcpp/no-uiscreen-mainscreen
      [UIScreen mainScreen].maximumFramesPerSecond);
#else
  CVReturn ret = CVDisplayLinkCreateWithActiveCGDisplays(&_displayLink);
  if (kCVReturnSuccess != ret) {
    ret = CVDisplayLinkCreateWithCGDisplay(CGMainDisplayID(), &_displayLink);
  }
  if (kCVReturnSuccess == ret) {
    // Get the actual frame rate
    const auto time =
        CVDisplayLinkGetNominalOutputVideoRefreshPeriod(_displayLink);
    _naturalFrameRate = static_cast<diamond::engine::Integer>(
        std::round(1. / ((double)time.timeValue / (double)time.timeScale)));
  } else {
    // Assuming default frame rate if we are unable to get it.
    _naturalFrameRate = kDefaultFrameRate;
  }
#endif

  // Default to 60fps or the display frame rate if that is slower.
  _frameRate = std::min(_naturalFrameRate, kDefaultFrameRate);
  return self;
}

- (void)setFrameRate:(diamond::engine::Integer)frameRate {
  if (_frameRate == frameRate) {
    return;
  }

  _frameRate = frameRate;

  [self stopDisplayLink];
  [self startDisplayLink];
}

- (void)addDisplayLinkObs:
    (std::weak_ptr<diamond::client::AppleDisplayLinkObs>)obs {
  _obs = std::move(obs);
}

- (void)startDisplayLink {
#if TARGET_OS_IPHONE
  if (_displayLinkThread == nil) {
    _displayLinkThread =
        [[NSThread alloc] initWithTarget:self
                                selector:@selector(_displayLinkThreadEntry:)
                                  object:@(self.frameRate)];
    [_displayLinkThread start];
  }
#else
  auto __weak weakSelf = self;
  CVDisplayLinkSetOutputHandler(
      _displayLink,
      ^CVReturn(
          CVDisplayLinkRef CV_NONNULL displayLink,
          const CVTimeStamp* CV_NONNULL inNow,
          const CVTimeStamp* CV_NONNULL inOutputTime,
          CVOptionFlags flagsIn,
          CVOptionFlags* CV_NONNULL flagsOut) {
        [weakSelf _step];
        return kCVReturnSuccess;
      });
  CVDisplayLinkStart(_displayLink);
#endif
}

- (void)stopDisplayLink {
#if TARGET_OS_IPHONE
  if (_displayLinkThread != nil) {
    [_displayLinkThread cancel];
    _displayLinkThread = nil;
  }
#else
  if (_displayLink != nullptr) {
    CVDisplayLinkStop(_displayLink);
  }
#endif
}

- (void)_step {
  if (auto obs = _obs.lock()) {
    obs->step();
  }
}

- (void)dealloc {
  [self stopDisplayLink];

#if !TARGET_OS_IPHONE
  if (_displayLink != nullptr) {
    CVDisplayLinkRelease(_displayLink);
    _displayLink = nullptr;
  }
#endif
}

#if TARGET_OS_IPHONE

- (void)_displayLinkFired:(CADisplayLink*)sender {
  [self _step];
}

- (void)_displayLinkThreadEntry:(NSNumber*)frameRate {
  NSThread* currentThread = [NSThread currentThread];
  NSRunLoop* backgroundRunLoop = [NSRunLoop currentRunLoop];

  CADisplayLink* displaylink =
      [CADisplayLink displayLinkWithTarget:self
                                  selector:@selector(_displayLinkFired:)];
  displaylink.preferredFramesPerSecond = frameRate.unsignedIntegerValue;
  [displaylink addToRunLoop:backgroundRunLoop forMode:NSDefaultRunLoopMode];

  while (!currentThread.cancelled) {
    [backgroundRunLoop runMode:NSDefaultRunLoopMode
                    beforeDate:[NSDate distantFuture]];
  }

  [displaylink removeFromRunLoop:backgroundRunLoop
                         forMode:NSDefaultRunLoopMode];
}

#endif
@end

namespace diamond::client {

struct CompositionDriver::CompositionDriverImpl::DisplayLinkImpl {
  AppleDisplayLink* displayLink;
  DisplayLinkImpl() {
    displayLink = [AppleDisplayLink new];
  }
  ~DisplayLinkImpl() {
    displayLink = nil;
  }
  DisplayLinkImpl(const DisplayLinkImpl&) = delete;
  DisplayLinkImpl& operator=(const DisplayLinkImpl&) = delete;
  DisplayLinkImpl(DisplayLinkImpl&&) = delete;
  DisplayLinkImpl& operator=(DisplayLinkImpl&&) = delete;
};

CompositionDriver::CompositionDriverImpl::CompositionDriverImpl()
    : pImpl_(
          std::make_unique<
              CompositionDriver::CompositionDriverImpl::DisplayLinkImpl>()) {}

CompositionDriver::CompositionDriverImpl::~CompositionDriverImpl() = default;

void CompositionDriver::CompositionDriverImpl::configure() {
  [pImpl_->displayLink addDisplayLinkObs:weak_from_this()];
  [pImpl_->displayLink startDisplayLink];
  frameRate_ = pImpl_->displayLink.frameRate;
}

void CompositionDriver::CompositionDriverImpl::setFrameRate(
    const diamond::engine::Integer frameRate) {
  if (frameRate == frameRate_) {
    return;
  }
  // If frame rate is slower we have to skip some frames.
  if (frameRate < pImpl_->displayLink.naturalFrameRate) {
    stepEveryNthFrame_ = static_cast<diamond::engine::Integer>(std::round(
        static_cast<double>(pImpl_->displayLink.naturalFrameRate) /
        static_cast<double>(frameRate)));
    frameRate_ = static_cast<diamond::engine::Integer>(std::floor(
        pImpl_->displayLink.naturalFrameRate / stepEveryNthFrame_.value()));
  } else if (frameRate == pImpl_->displayLink.naturalFrameRate) {
    frameRate_ = frameRate;
  } else {
    // We cannot accept a frame rate faster of what the display can do.
    frameRate_ = pImpl_->displayLink.naturalFrameRate;
  }

  pImpl_->displayLink.frameRate = frameRate_;
  updateFrameRate_(frameRate_);
}

diamond::engine::Integer CompositionDriver::CompositionDriverImpl::frameRate()
    const {
  return frameRate_;
}

void CompositionDriver::CompositionDriverImpl::addObserver(
    std::weak_ptr<CompositionDriverObserver> observer) {
  std::lock_guard<std::mutex> l(obsMutex_);
  if (auto obs = observer.lock()) {
    if (observers_.find(obs->identifier()) == observers_.end()) {
      // Add observer only if it doesn't exist
      observers_[obs->identifier()] = observer;
      obs->onFrameRateChange(frameRate_);
    }
  }
}

void CompositionDriver::CompositionDriverImpl::removeObserver(
    std::weak_ptr<CompositionDriverObserver> observer) {
  std::lock_guard<std::mutex> l(obsMutex_);
  if (auto obs = observer.lock()) {
    observers_.erase(obs->identifier());
  }
}

void CompositionDriver::CompositionDriverImpl::step() {
  frameNumber_++;
  if (stepEveryNthFrame_.has_value()) {
    if ((frameNumber_ % stepEveryNthFrame_.value()) == 1) {
      updateNewFrame_();
    }
  } else {
    updateNewFrame_();
  }
}

void CompositionDriver::CompositionDriverImpl::updateFrameRate_(
    const diamond::engine::Integer frameRate) {
  std::lock_guard<std::mutex> l(obsMutex_);

  for (auto& item : observers_) {
    if (auto obs = item.second.lock()) {
      obs->onFrameRateChange(frameRate);
    }
  }
}

void CompositionDriver::CompositionDriverImpl::updateNewFrame_() {
  std::lock_guard<std::mutex> l(obsMutex_);
  auto now = std::chrono::high_resolution_clock::now();
  std::chrono::duration<double, std::milli> elapsed = now - lastTime_;
  lastTime_ = now;
  for (auto& item : observers_) {
    if (auto obs = item.second.lock()) {
      obs->onNewFrame(elapsed.count());
    }
  }
}

} // namespace diamond::client
