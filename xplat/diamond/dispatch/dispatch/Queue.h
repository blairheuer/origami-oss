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

#include <folly/CancellationToken.h>
#include <folly/Executor.h>
#include <folly/coro/Task.h>
#include <memory>
#include <mutex>

#include "IQueue.h"

namespace diamond::dispatch {

// Forward declarations
class IdentifiableThreadFactory;

/// Implementation of the IQueue Interface using Executors
class Queue final : public IQueue {
 public:
  Queue(std::string name, const IQueue::Type t, IQueue::Configuration config);

  static std::shared_ptr<Queue> create(
      std::string name,
      const IQueue::Type t,
      IQueue::Configuration config = {});

  static std::shared_ptr<Queue> global(const IQueue::QoS qos);

  void async(std::function<void(void)>) const override;

  void sync(std::function<void(void)>) const override;

  bool isRunningOnThisQueue() const override;

  void cancelAllPendingWork() override;

 private:
  std::shared_ptr<folly::Executor> executor_{nullptr};
  std::shared_ptr<IdentifiableThreadFactory> threadFactory_{nullptr};
  mutable std::mutex runningCheckMutex_;
  folly::CancellationSource cancelSource_{};
  folly::coro::TaskWithExecutor<void> createTaskForLambda_(
      std::function<void(void)> lambda) const;
};
} // namespace diamond::dispatch
