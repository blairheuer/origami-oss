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

#include "Queue.h"

#include <diamond/DEReport/DEReport.h>
#include <folly/Singleton.h>
#include <folly/coro/BlockingWait.h>
#include <folly/executors/CPUThreadPoolExecutor.h>
#include <folly/executors/IOExecutor.h>
#include <folly/executors/IOThreadPoolExecutor.h>
#include <folly/executors/SerialExecutor.h>
#include <folly/executors/thread_factory/PriorityThreadFactory.h>
#include <folly/synchronization/NativeSemaphore.h>
#include <folly/system/HardwareConcurrency.h>
#include <folly/system/ThreadId.h>
#include <folly/system/ThreadName.h>

#include "IdentifiableThreadFactory.h"

namespace diamond::dispatch {

static constexpr int qosToNicePriority(const IQueue::QoS qos) {
  // Where does this numbers come from?
  // excerpt:
  // The nice value is a number between -20 (highest priority) and 19 (lowest
  // priority). By default threads have a nice value of 0.
  switch (qos) {
    case IQueue::QoS::UserInteraction:
      return -20;
    case IQueue::QoS::Default:
      return 0;
    case IQueue::QoS::IO:
      return 10;
    case IQueue::QoS::Background:
      return 19;
  }
}

static size_t numThreads() {
  constexpr size_t minThreadPoolSize = 4;
  // Currently we ask for the number of "cores" on the system to determine the
  // number of threads for the concurrent queue.
  return std::max(
      static_cast<size_t>(folly::available_concurrency()), minThreadPoolSize);
}

#pragma mark - Global Queues

namespace {

struct PrivateGlobalUserInteraction {};
struct PrivateGlobalDefault {};
struct PrivateGlobalIO {};
struct PrivateGlobalBackground {};

folly::Singleton<std::shared_ptr<Queue>, PrivateGlobalUserInteraction>
    globalUserInteraction([] {
      return new std::shared_ptr<Queue>(new Queue(
          "global.ui",
          diamond::dispatch::IQueue::Type::Concurrent,
          {
              .qos = IQueue::QoS::UserInteraction,
              .marked = true,
          }));
    });

folly::Singleton<std::shared_ptr<Queue>, PrivateGlobalDefault> globalDefault(
    [] {
      return new std::shared_ptr<Queue>(new Queue(
          "global.default",
          diamond::dispatch::IQueue::Type::Concurrent,
          {
              .qos = IQueue::QoS::Default,
              .marked = true,
          }));
    });

folly::Singleton<std::shared_ptr<Queue>, PrivateGlobalIO> globalIO([] {
  return new std::shared_ptr<Queue>(new Queue(
      "global.io",
      diamond::dispatch::IQueue::Type::Concurrent,
      {
          .qos = IQueue::QoS::IO,
          .marked = true,
      }));
});

folly::Singleton<std::shared_ptr<Queue>, PrivateGlobalBackground>
    globalBackground([] {
      return new std::shared_ptr<Queue>(new Queue(
          "global.bg",
          diamond::dispatch::IQueue::Type::Concurrent,
          {
              .qos = IQueue::QoS::Background,
              .marked = true,
          }));
    });

} // namespace

std::shared_ptr<Queue> Queue::global(const IQueue::QoS qos) {
  switch (qos) {
    case IQueue::QoS::UserInteraction: {
      if (auto executorPtrPtr = globalUserInteraction.try_get()) {
        return *executorPtrPtr;
      }
      return nullptr;
    }
    case IQueue::QoS::Default: {
      if (auto executorPtrPtr = globalDefault.try_get()) {
        return *executorPtrPtr;
      }
      return nullptr;
    }
    case IQueue::QoS::IO: {
      if (auto executorPtrPtr = globalIO.try_get()) {
        return *executorPtrPtr;
      }
      return nullptr;
    }
    case IQueue::QoS::Background: {
      if (auto executorPtrPtr = globalBackground.try_get()) {
        return *executorPtrPtr;
      }
      return nullptr;
    }
  }
}

Queue::Queue(
    std::string name,
    const IQueue::Type t,
    IQueue::Configuration config)
    : IQueue(std::move(name), t, std::move(config)) {
  switch (t) {
    case IQueue::Type::Serial: {
      auto globalQueue = Queue::global(config_.qos);
      folly::Executor::KeepAlive<folly::SerialExecutor> serialExecutor;
      if (globalQueue) {
        serialExecutor = folly::SerialExecutor::create(
            folly::Executor::getKeepAliveToken(globalQueue->executor_.get()));
      } else {
        serialExecutor = folly::SerialExecutor::create();
      }
      auto& x = dynamic_cast<folly::SerialExecutor&>(*serialExecutor);
      executor_ = std::shared_ptr<folly::SerialExecutor>(
          &x, [e = serialExecutor](folly::SerialExecutor*) {});
    } break;

    case IQueue::Type::Concurrent: {
      threadFactory_ = std::make_shared<IdentifiableThreadFactory>(name_);
      executor_ = std::make_shared<folly::CPUThreadPoolExecutor>(
          numThreads(),
          std::make_shared<folly::PriorityThreadFactory>(
              threadFactory_, qosToNicePriority(config_.qos)));
    } break;
  }
}

std::shared_ptr<Queue> Queue::create(
    std::string name,
    const IQueue::Type t,
    IQueue::Configuration config) {
  return std::make_shared<Queue>(std::move(name), t, std::move(config));
}

folly::coro::TaskWithExecutor<void> Queue::createTaskForLambda_(
    std::function<void(void)> lambda) const {
  return co_withExecutor(
      executor_.get(),
      folly::coro::co_withCancellation(
          cancelSource_.getToken(),
          folly::coro::co_invoke(
              [lambda2 = std::move(lambda)]() -> folly::coro::Task<void> {
                lambda2();
                co_return;
              })));
}

void Queue::async(std::function<void(void)> lambda) const {
  createTaskForLambda_(std::move(lambda)).start();
}

void Queue::sync(std::function<void(void)> lambda) const {
  // Wait for the lambda to finish by blocking on the coroutine.
  // Note: This will block the current thread until the task completes.
  folly::coro::blockingWait(createTaskForLambda_(std::move(lambda)));
}

bool Queue::isRunningOnThisQueue() const {
  if (config_.marked) {
    std::lock_guard<std::mutex> lock(runningCheckMutex_);
    if (type_ == IQueue::Type::Serial) {
      // Check within its global queue.
      auto globalQueue = Queue::global(config_.qos);
      return globalQueue->isRunningOnThisQueue();
    } else if (threadFactory_) {
      return threadFactory_->isThreadMember(std::this_thread::get_id());
    } else {
      DEReportMustFix(
          "Thread factory is null but should be initialized for concurrent queues");
      return false;
    }
  } else {
    DEReportMustFix(
        "You must initialize this queue with the Configuration param marked as true to use this method.");
    return false;
  }
}

void Queue::cancelAllPendingWork() {
  if (executor_) {
    cancelSource_.requestCancellation();
    cancelSource_ = folly::CancellationSource();
  }
}

} // namespace diamond::dispatch
