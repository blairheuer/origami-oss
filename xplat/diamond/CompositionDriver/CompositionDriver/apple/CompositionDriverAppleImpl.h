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

#pragma once

#include <diamond/CompositionDriver/CompositionDriver.h>
#include <diamond/foundation/types.h>
#include <folly/container/F14Map.h>
#include <chrono>
#include <memory>

namespace diamond::client {

class AppleDisplayLinkObs {
 public:
  virtual void step() = 0;
  virtual ~AppleDisplayLinkObs() = default;
};

struct CompositionDriver::CompositionDriverImpl final
    : public AppleDisplayLinkObs,
      public std::enable_shared_from_this<
          CompositionDriver::CompositionDriverImpl> {
  CompositionDriverImpl();
  ~CompositionDriverImpl();

  void configure();

  void setFrameRate(const diamond::engine::Integer frameRate);

  diamond::engine::Integer frameRate() const;

  void addObserver(std::weak_ptr<CompositionDriverObserver> observer);

  void removeObserver(std::weak_ptr<CompositionDriverObserver> observer);

  void step() override;

 private:
  diamond::engine::Integer frameRate_;
  folly::F14FastMap<DIdentifier, std::weak_ptr<CompositionDriverObserver>>
      observers_;
  engine::Integer frameNumber_{0};
  std::mutex obsMutex_;
  std::optional<diamond::engine::Integer> stepEveryNthFrame_{std::nullopt};
  std::chrono::time_point<std::chrono::high_resolution_clock> lastTime_;

  void updateFrameRate_(const diamond::engine::Integer frameRate);
  void updateNewFrame_();

  struct DisplayLinkImpl;
  std::unique_ptr<DisplayLinkImpl> pImpl_;
};
} // namespace diamond::client
