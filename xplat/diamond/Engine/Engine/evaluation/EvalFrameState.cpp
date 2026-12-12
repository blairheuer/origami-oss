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

#include "EvalFrameState.h"

#include <diamond/utils/xlog.h>
#include <algorithm>

#define LOG_TAG "EvalFrameState"
#define ENABLE_DLOG 0

namespace diamond::engine {

EvalFrameState::EvalFrameState(std::shared_ptr<ITimeProvider> timeProvider)
    : timeProvider_(
          timeProvider ? std::move(timeProvider) : makeDefaultTimeProvider()) {}

#pragma mark - Getters

FrameNumber EvalFrameState::frameNumber(void) const {
  return frameNumber_;
}

Float EvalFrameState::frameRate(void) const {
  return frameRate_;
}

void EvalFrameState::setIsPaused(bool paused) {
  if (paused != isPaused_) {
    if (!paused) {
      wasPaused_ = true;
    }
    isPaused_ = paused;

    DLOGD("changed pause to state to %d", paused);
  }
}
Float EvalFrameState::frameTime(void) const {
  return frameTime_;
}

Float EvalFrameState::frameDeltaTime(void) const {
  return frameDeltaTime_;
}

#pragma mark - Setters

void EvalFrameState::step(void) {
  frameNumber_++;

  DLOGD("frame number %d", frameNumber_);
  const auto now = timeProvider_->now();
  if (isPaused_) {
    // if it's paused, we just stall animation
    frameDeltaTime_ = 0;
  } else if (wasPaused_ || frameNumber_ == 1) {
    // If we are resuming or it's the first frame, use frame rate based delta
    // to avoid a large time jump
    frameDeltaTime_ = 1. / frameRate_;
  } else {
    // Calculate elapsed wall-clock time since last step
    const auto elapsed = std::chrono::duration<Float>(now - lastStepTime_);
    frameDeltaTime_ = elapsed.count();
  }
  lastStepTime_ = now;

  wasPaused_ = false;

  frameTime_ += frameDeltaTime_;

  DLOGD(
      "frame delta time %f, total frame time %f", frameDeltaTime_, frameTime_);
}

void EvalFrameState::reset(void) {
  frameNumber_ = 0;
  frameTime_ = 0.;
  lastStepTime_ = ITimeProvider::TimePoint{};
  wasPaused_ = false;
  isPaused_ = false;
}

void EvalFrameState::setTimeProvider(
    std::shared_ptr<ITimeProvider> timeProvider) {
  if (timeProvider) {
    timeProvider_ = std::move(timeProvider);
  }
}

void EvalFrameState::setFrameRate(Float frameRate) {
  if (frameRate == frameRate_) {
    return;
  }

  DLOGD("frameRate %f", frameRate);
  frameRate_ = frameRate;

  // Notify time provider of frame rate change
  timeProvider_->setFrameRate(static_cast<float>(frameRate));
}

} // namespace diamond::engine
