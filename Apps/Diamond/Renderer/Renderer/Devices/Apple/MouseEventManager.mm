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

#import "MouseEventManager.h"

#import <EngineTypeAdapter/objc_interop.h>
#import <diamond/core/didentifier.h>

#if TARGET_OS_OSX

namespace diamond::client::apple {
std::optional<std::vector<diamond::engine::Touch>> MouseEventManager::dequeueNextTouches()
{
  if (!touchEventInputBuffer_.empty()) {
    auto touches = folly::copy(touchEventInputBuffer_.front());
    touchEventInputBuffer_.pop();
    return touches;
  }

  return std::nullopt;
}

static constexpr DIdentifier kMouseTouchIdentifier = 100;

engine::Point MouseEventManager::translateMousePoint_(const diamond::engine::FloatVec2 &position)
{
  engine::Point point = position;
  point = (point / scaleFactor_) - offset_;
  return point;
}

void MouseEventManager::mouseDown(const diamond::engine::FloatVec2 &mousePosition,
                                  const diamond::engine::Float force,
                                  const diamond::engine::MouseButton mouseButton)
{
  engine::Point translatedMousePoint = this->translateMousePoint_(mousePosition);
  currentTouchesHitLayers_[kMouseTouchIdentifier] =
    renderStateInspector_->hitLayerAndInteractiveAncestorsAtPoint(translatedMousePoint);
  updateMouseDownPosition_(translatedMousePoint, force, mouseButton);
}

void MouseEventManager::updateMouseDownPosition_(const diamond::engine::FloatVec2 &position,
                                                 const diamond::engine::Float force,
                                                 const diamond::engine::MouseButton mouseButton)
{
  std::vector<diamond::engine::Touch> touches = {touchForHitLayers_(
    currentTouchesHitLayers_[kMouseTouchIdentifier], kMouseTouchIdentifier, position, force, mouseButton)};
  touchEventInputBuffer_.push(std::move(touches));
}

void MouseEventManager::mouseDragged(const diamond::engine::FloatVec2 &position,
                                     const diamond::engine::Float force,
                                     const diamond::engine::MouseButton mouseButton)
{
  updateMouseDownPosition_(position, force, mouseButton);
}

void MouseEventManager::mouseUp(const diamond::engine::FloatVec2 &position,
                                const diamond::engine::Float force,
                                const diamond::engine::MouseButton mouseButton)
{
  currentTouchesHitLayers_.erase(kMouseTouchIdentifier);

  std::vector<diamond::engine::Touch> touches;
  if (currentTouchesHitLayers_.size() > 1) {
    // If we have more than 1 touch layer, then we don't want to clear the
    // touch We want to send the touch without the hit layer instead
    touches = {touchForHitLayers_({}, kMouseTouchIdentifier, position, force, mouseButton)};
  }

  touchEventInputBuffer_.push(std::move(touches));
}

void MouseEventManager::setOffset(const diamond::engine::Point &offset)
{
  offset_ = offset;
}

void MouseEventManager::setZoomScale(const diamond::engine::Float zoomScale)
{
  scaleFactor_ = zoomScale;
}
} // namespace diamond::client::apple

#endif
