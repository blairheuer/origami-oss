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

#if __APPLE__

#pragma once

#include <memory>

#include "IQueue.h"

namespace diamond::dispatch {

class MainQueueAppleI {
 public:
  virtual ~MainQueueAppleI() = default;
  virtual void async(std::function<void(void)>) = 0;
  virtual void sync(std::function<void(void)>) = 0;
  virtual bool isRunningOnThisQueue() const = 0;
  virtual void cancelAllPendingWork() = 0;
};

/// Class to access the "Main Queue" on Apple
class MainQueueApple final : public IQueue {
 public:
  /// If you want to dispatch your work immediately use RunLoop Mode.
  /// The default is always Queue
  enum class Mode {
    Queue,
    RunLoop,
  };

  // Please avoid using this constructor and use get.
  explicit MainQueueApple(Mode mode);

  static std::shared_ptr<MainQueueApple> get(Mode mode = Mode::Queue);

  void async(std::function<void(void)>) const override;

  void sync(std::function<void(void)>) const override;

  bool isRunningOnThisQueue() const override;

  void cancelAllPendingWork() override;

 private:
  std::unique_ptr<MainQueueAppleI> pImpl_;
};
} // namespace diamond::dispatch

#endif
