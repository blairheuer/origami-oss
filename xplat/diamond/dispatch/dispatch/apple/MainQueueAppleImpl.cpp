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

#include "MainQueueAppleImpl.h"

#include <CoreFoundation/CFRunLoop.h>
#include <dispatch/dispatch.h>

namespace diamond::dispatch {

#pragma mark - RunLoopQueue

void RunLoopQueue::async(std::function<void(void)> lambda) {
  // Using CFRunloop to get to the main thread is more reliable than using
  // dispatch_get_main_queue. When dragging, for example, there can be many
  // event loops executed without any processing of the main queue.
  auto main = CFRunLoopGetMain();
  CFRunLoopPerformBlock(main, kCFRunLoopCommonModes, ^{
    lambda();
  });
  CFRunLoopWakeUp(main);
}

void RunLoopQueue::sync(std::function<void(void)> lambda) {
  // This can't be done with the runloop, so just use the regular GCD.
  // This is anyway not a good idea, blocking the main thread is bad.
  dispatch_sync(dispatch_get_main_queue(), ^{
    lambda();
  });
}

bool RunLoopQueue::isRunningOnThisQueue() const {
  return (CFRunLoopGetMain() == CFRunLoopGetCurrent());
}

void RunLoopQueue::cancelAllPendingWork() {
  // TODO:
}

#pragma mark - AppleMainQueue

void AppleMainQueue::async(std::function<void(void)> lambda) {
  dispatch_async(dispatch_get_main_queue(), ^{
    lambda();
  });
}

void AppleMainQueue::sync(std::function<void(void)> lambda) {
  dispatch_sync(dispatch_get_main_queue(), ^{
    lambda();
  });
}

bool AppleMainQueue::isRunningOnThisQueue() const {
  return (CFRunLoopGetMain() == CFRunLoopGetCurrent());
}

void AppleMainQueue::cancelAllPendingWork() {
  // TODO:
}

} // namespace diamond::dispatch

#endif
