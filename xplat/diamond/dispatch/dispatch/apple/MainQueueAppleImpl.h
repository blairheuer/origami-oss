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

#include <diamond/dispatch/MainQueueApple.h>

#include <memory>

namespace diamond::dispatch {

class RunLoopQueue final : public MainQueueAppleI {
 public:
  RunLoopQueue() = default;
  void async(std::function<void(void)> lambda) override;
  void sync(std::function<void(void)> lambda) override;
  bool isRunningOnThisQueue() const override;
  void cancelAllPendingWork() override;
};

class AppleMainQueue final : public MainQueueAppleI {
 public:
  AppleMainQueue() = default;
  void async(std::function<void(void)> lambda) override;
  void sync(std::function<void(void)> lambda) override;
  bool isRunningOnThisQueue() const override;
  void cancelAllPendingWork() override;
};

} // namespace diamond::dispatch

#endif
