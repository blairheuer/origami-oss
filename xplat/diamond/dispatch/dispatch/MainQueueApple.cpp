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

#include "MainQueueApple.h"

#include <folly/Singleton.h>

#include "apple/MainQueueAppleImpl.h"

namespace diamond::dispatch {

#pragma mark - Singleton

namespace {
struct PrivateRegularMainQueue {};
folly::Singleton<std::shared_ptr<MainQueueApple>, PrivateRegularMainQueue>
    normalMainQueue([] {
      return new std::shared_ptr<MainQueueApple>(
          new MainQueueApple(MainQueueApple::Mode::Queue));
    });

struct PrivateLoopMainQueue {};
folly::Singleton<std::shared_ptr<MainQueueApple>, PrivateLoopMainQueue>
    loopMainQueue([] {
      return new std::shared_ptr<MainQueueApple>(
          new MainQueueApple(MainQueueApple::Mode::RunLoop));
    });
} // namespace

#pragma mark - Main Queue Apple

MainQueueApple::MainQueueApple(MainQueueApple::Mode mode)
    : IQueue("main", diamond::dispatch::IQueue::Type::Serial, {}),
      pImpl_(
          (mode == MainQueueApple::Mode::Queue)
              ? (std::unique_ptr<MainQueueAppleI>)
                    std::make_unique<AppleMainQueue>()
              : (std::unique_ptr<MainQueueAppleI>)
                    std::make_unique<RunLoopQueue>()) {}

std::shared_ptr<MainQueueApple> MainQueueApple::get(MainQueueApple::Mode mode) {
  switch (mode) {
    case MainQueueApple::Mode::Queue: {
      if (auto executorPtrPtr = normalMainQueue.try_get()) {
        return *executorPtrPtr;
      }
      return nullptr;
    }
    case MainQueueApple::Mode::RunLoop: {
      if (auto executorPtrPtr = loopMainQueue.try_get()) {
        return *executorPtrPtr;
      }
      return nullptr;
    }
  }
}

void MainQueueApple::async(std::function<void(void)> lambda) const {
  pImpl_->async(std::move(lambda));
}

void MainQueueApple::sync(std::function<void(void)> lambda) const {
  pImpl_->sync(std::move(lambda));
}

bool MainQueueApple::isRunningOnThisQueue() const {
  return pImpl_->isRunningOnThisQueue();
}

void MainQueueApple::cancelAllPendingWork() {
  return pImpl_->cancelAllPendingWork();
}

} // namespace diamond::dispatch

#endif
