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

#include <set>
#include <thread>

#include <folly/Range.h>
#include <folly/executors/thread_factory/NamedThreadFactory.h>

namespace diamond::dispatch {

class IdentifiableThreadFactory : public folly::NamedThreadFactory {
 public:
  explicit IdentifiableThreadFactory(folly::StringPiece prefix)
      : folly::NamedThreadFactory(std::move(prefix)) {}

  std::thread newThread(folly::Func&& func) override {
    auto thread = folly::NamedThreadFactory::newThread(std::move(func));
    threadIds_.insert(thread.get_id());
    return thread;
  }

  bool isThreadMember(std::thread::id identifier) const {
    return threadIds_.contains(identifier);
  }

 private:
  std::set<std::thread::id> threadIds_;
};

} // namespace diamond::dispatch
