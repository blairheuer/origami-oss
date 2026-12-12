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

#import <XCTest/XCTest.h>

#include <chrono>
#include <future>
#include <memory>
#include <thread>

#include <EngineConfig/observable.h>

using diamond::engine::Observable;

namespace {
struct TestObservable : public Observable<TestObservable, int> {
  void go() {
    notify(0);
  }
};

struct BlockingDestruction {
  BlockingDestruction(
      std::promise<void>& started,
      std::shared_future<void> allowedToFinish)
      : started(started), allowedToFinish(std::move(allowedToFinish)) {}

  std::promise<void>& started;
  std::shared_future<void> allowedToFinish;

  ~BlockingDestruction() {
    started.set_value();
    allowedToFinish.wait();
  }
};
} // namespace

@interface ObservableTest : XCTestCase

@end

@implementation ObservableTest

- (void)testSelfRemovingObserverShouldNotCrash {
  TestObservable obs;
  int handle = obs.addObserver(
      0, [&handle](TestObservable* o) { o->removeObserver(0, handle); });
  obs.go();
}

- (void)testObserverCanRemoveNextObserver {
  TestObservable obs;
  bool secondObserverCalled = false;
  int secondHandle = 0;
  obs.addObserver(
      0, [&](TestObservable* o) { o->removeObserver(0, secondHandle); });
  secondHandle =
      obs.addObserver(0, [&](TestObservable*) { secondObserverCalled = true; });

  obs.go();

  XCTAssertFalse(secondObserverCalled);
}

- (void)testConcurrentObserverRemovalsAreSerialized {
  TestObservable obs;
  std::promise<void> firstRemovalInProgress;
  std::promise<void> allowFirstRemovalToFinish;
  auto blockingDestruction = std::make_shared<BlockingDestruction>(
      firstRemovalInProgress, allowFirstRemovalToFinish.get_future());
  const int firstHandle = obs.addObserver(
      0, [blockingDestruction](TestObservable*) { (void)blockingDestruction; });
  blockingDestruction.reset();
  const int secondHandle = obs.addObserver(0, [](TestObservable*) {});

  std::thread firstRemovalThread([&] { obs.removeObserver(0, firstHandle); });
  firstRemovalInProgress.get_future().wait();

  std::promise<void> secondRemovalStarted;
  std::promise<void> secondRemovalFinished;
  std::future<void> secondRemovalFinishedFuture =
      secondRemovalFinished.get_future();
  std::thread secondRemovalThread([&] {
    secondRemovalStarted.set_value();
    obs.removeObserver(0, secondHandle);
    secondRemovalFinished.set_value();
  });
  secondRemovalStarted.get_future().wait();

  XCTAssertEqual(
      secondRemovalFinishedFuture.wait_for(std::chrono::milliseconds(100)),
      std::future_status::timeout);
  allowFirstRemovalToFinish.set_value();
  firstRemovalThread.join();
  XCTAssertEqual(
      secondRemovalFinishedFuture.wait_for(std::chrono::seconds(1)),
      std::future_status::ready);
  secondRemovalThread.join();
}

- (void)testObserverRemovalWaitsForNotificationToFinish {
  TestObservable obs;
  std::promise<void> callbackStarted;
  std::promise<void> allowCallbackToFinish;
  std::shared_future<void> allowCallbackToFinishFuture =
      allowCallbackToFinish.get_future();
  const int handle = obs.addObserver(0, [&](TestObservable*) {
    callbackStarted.set_value();
    allowCallbackToFinishFuture.wait();
  });

  std::thread notificationThread([&] { obs.go(); });
  callbackStarted.get_future().wait();

  std::promise<void> removalStarted;
  std::promise<void> removalFinished;
  std::future<void> removalFinishedFuture = removalFinished.get_future();
  std::thread removalThread([&] {
    removalStarted.set_value();
    obs.removeObserver(0, handle);
    removalFinished.set_value();
  });
  removalStarted.get_future().wait();

  XCTAssertEqual(
      removalFinishedFuture.wait_for(std::chrono::milliseconds(100)),
      std::future_status::timeout);
  allowCallbackToFinish.set_value();
  notificationThread.join();
  XCTAssertEqual(
      removalFinishedFuture.wait_for(std::chrono::seconds(1)),
      std::future_status::ready);
  removalThread.join();
}

@end
