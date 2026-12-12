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

#include "CompositionDriver.h"

#if __APPLE__
#include "apple/CompositionDriverAppleImpl.h"
#else
#include "android/CompositionDriverAndroidImpl.h"
#endif

namespace diamond::client {

CompositionDriver::CompositionDriver()
    : pImpl_(std::make_shared<CompositionDriverImpl>()) {
  pImpl_->configure();
}

void CompositionDriver::setFrameRate(const engine::Integer frameRate) {
  pImpl_->setFrameRate(frameRate);
}

engine::Integer CompositionDriver::frameRate() const {
  return pImpl_->frameRate();
}

void CompositionDriver::addObserver(
    std::weak_ptr<CompositionDriverObserver> observer) {
  pImpl_->addObserver(std::move(observer));
}

void CompositionDriver::removeObserver(
    std::weak_ptr<CompositionDriverObserver> observer) {
  pImpl_->removeObserver(std::move(observer));
}

} // namespace diamond::client
