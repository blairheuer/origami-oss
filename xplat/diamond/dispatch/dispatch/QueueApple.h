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

#include <diamond/core/loggable.h>
#include <dispatch/dispatch.h>

#include "IQueue.h"

namespace diamond::dispatch {
/// Implementation of the IQueue Interface using Apple's GCD
class QueueApple final : public IQueue {
 public:
  QueueApple(
      std::string name,
      const IQueue::Type t,
      IQueue::Configuration config);

  // Used only for the global queue, please use the static method global
  // instead.
  QueueApple(const IQueue::QoS qos);

  static std::shared_ptr<QueueApple> create(
      std::string name,
      const IQueue::Type t,
      IQueue::Configuration config = {});

  static std::shared_ptr<QueueApple> global(const IQueue::QoS qos);

  void async(std::function<void(void)>) const override;

  void sync(std::function<void(void)>) const override;

  bool isRunningOnThisQueue() const override;
  void cancelAllPendingWork() override;

 private:
  dispatch_queue_t queue_;
};
} // namespace diamond::dispatch

#endif
