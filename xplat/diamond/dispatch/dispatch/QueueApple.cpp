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

#include "QueueApple.h"

#include <diamond/DEReport/DEReport.h>
#include <folly/Singleton.h>

namespace diamond::dispatch {
static dispatch_qos_class_t qosMap(const IQueue::QoS qos) {
  switch (qos) {
    case IQueue::QoS::UserInteraction:
      return QOS_CLASS_USER_INITIATED;
    case IQueue::QoS::Default:
      return QOS_CLASS_DEFAULT;
    case IQueue::QoS::IO:
      return QOS_CLASS_UTILITY;
    case IQueue::QoS::Background:
      return QOS_CLASS_BACKGROUND;
  }
}

QueueApple::QueueApple(
    std::string name,
    const IQueue::Type t,
    IQueue::Configuration config)
    : IQueue(std::move(name), t, std::move(config)) {
  dispatch_queue_attr_t attr;

  switch (t) {
    case IQueue::Type::Serial:
      attr = dispatch_queue_attr_make_with_qos_class(
          DISPATCH_QUEUE_SERIAL, qosMap(config_.qos), -0);
      break;

    case IQueue::Type::Concurrent:
      attr = dispatch_queue_attr_make_with_qos_class(
          DISPATCH_QUEUE_CONCURRENT, qosMap(config_.qos), -0);
      break;
  }

  queue_ = dispatch_queue_create(name_.c_str(), attr);

  if (config_.qos == IQueue::QoS::UserInteraction) {
    dispatch_set_target_queue(
        queue_, dispatch_get_global_queue(DISPATCH_QUEUE_PRIORITY_HIGH, 0));
  }

  if (config_.marked) {
    dispatch_queue_set_specific(queue_, (void*)queue_, (void*)queue_, NULL);
  }
}

QueueApple::QueueApple(const IQueue::QoS qos)
    : IQueue("", IQueue::Type::Concurrent, {.qos = qos, .marked = true}) {
  queue_ = dispatch_get_global_queue(qosMap(qos), 0);
  dispatch_queue_set_specific(queue_, (void*)queue_, (void*)queue_, NULL);
}

std::shared_ptr<QueueApple> QueueApple::create(
    std::string name,
    const IQueue::Type t,
    IQueue::Configuration config) {
  return std::make_shared<QueueApple>(std::move(name), t, std::move(config));
}

#pragma mark - Global Queues

namespace {

struct PrivateGlobalUserInteractionAppl {};
struct PrivateGlobalDefaultAppl {};
struct PrivateGlobalIOAppl {};
struct PrivateGlobalBackgroundAppl {};

folly::Singleton<std::shared_ptr<QueueApple>, PrivateGlobalUserInteractionAppl>
    globalUserInteraction([] {
      return new std::shared_ptr<QueueApple>(
          new QueueApple(IQueue::QoS::UserInteraction));
    });

folly::Singleton<std::shared_ptr<QueueApple>, PrivateGlobalDefaultAppl>
    globalDefault([] {
      return new std::shared_ptr<QueueApple>(
          new QueueApple(IQueue::QoS::Default));
    });

folly::Singleton<std::shared_ptr<QueueApple>, PrivateGlobalIOAppl> globalIO([] {
  return new std::shared_ptr<QueueApple>(new QueueApple(IQueue::QoS::IO));
});

folly::Singleton<std::shared_ptr<QueueApple>, PrivateGlobalBackgroundAppl>
    globalBackground([] {
      return new std::shared_ptr<QueueApple>(
          new QueueApple(IQueue::QoS::Background));
    });

} // namespace

std::shared_ptr<QueueApple> QueueApple::global(const IQueue::QoS qos) {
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

void QueueApple::async(std::function<void(void)> lambda) const {
  dispatch_async(queue_, ^{
    lambda();
  });
}

void QueueApple::sync(std::function<void(void)> lambda) const {
  dispatch_sync(queue_, ^{
    lambda();
  });
}

bool QueueApple::isRunningOnThisQueue() const {
  if (config_.marked) {
    return (
        queue_ != nullptr &&
        dispatch_get_specific((void*)queue_) == (void*)queue_);
  } else {
    DEReportMustFix(
        "You must initialize this queue with the Configuration param marked as true to use this method.");
    return false;
  }
}

void QueueApple::cancelAllPendingWork() {
  // TODO:
}

} // namespace diamond::dispatch

#endif
