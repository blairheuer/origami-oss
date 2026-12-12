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

#include <functional>
#include <string>
#include <utility>

namespace diamond::dispatch {
/// Interface for Dispatch Queues similar to GCD's model.
class IQueue {
 public:
  enum class Type {
    Serial,
    Concurrent,
  };

  enum class QoS {
    UserInteraction,
    Default,
    IO,
    Background,
  };

  struct Configuration {
    QoS qos = QoS::Default;
    /// Marked Queues can use the method `isRunningOnThisQueue`
    bool marked = false;
  };

  IQueue(std::string name, const Type t, Configuration config)
      : name_(std::move(name)), type_(t), config_(std::move(config)) {}

  virtual ~IQueue() = default;

  Type type() const {
    return type_;
  }

  /// Executes a task (lambda) asynchronously. Meaning that it doesn't block the
  /// calling thread and moves immediately to the next instruction.
  virtual void async(std::function<void(void)>) const = 0;

  /// Executes a task (lambda) synchronously. Meaning that this blocks the
  /// calling thread until the task is completed.
  virtual void sync(std::function<void(void)>) const = 0;

  virtual void cancelAllPendingWork() = 0;

  /// Checks whether currently executing thread is on this queue.

  virtual bool isRunningOnThisQueue() const = 0;

 protected:
  const std::string name_;
  const Type type_;
  const Configuration config_;
};
} // namespace diamond::dispatch
