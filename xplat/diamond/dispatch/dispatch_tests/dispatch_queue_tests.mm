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

#include <diamond/dispatch/Queue.h>

using namespace diamond;

@interface DispatchTests : XCTestCase

@end

@implementation DispatchTests

- (void)testSerialQueue {
  XCTestExpectation* exp1 = [self expectationWithDescription:@"Operation 1"];
  XCTestExpectation* exp2 = [self expectationWithDescription:@"Operation 2"];
  XCTestExpectation* exp3 = [self expectationWithDescription:@"Operation 3"];
  XCTestExpectation* exp4 = [self expectationWithDescription:@"Operation 4"];

  auto serial = diamond::dispatch::Queue::create(
      "com.test.simple-serial", diamond::dispatch::IQueue::Type::Serial);

  NSMutableArray<NSNumber*>* completionOrder = [NSMutableArray array];

  serial->async([exp1, completionOrder] {
    std::this_thread::sleep_for(std::chrono::milliseconds(100));
    @synchronized(completionOrder) {
      [completionOrder addObject:@1];
    }
    [exp1 fulfill];
  });

  serial->async([exp2, completionOrder] {
    std::this_thread::sleep_for(std::chrono::milliseconds(50));
    @synchronized(completionOrder) {
      [completionOrder addObject:@2];
    }
    [exp2 fulfill];
  });

  serial->async([exp3, completionOrder] {
    std::this_thread::sleep_for(std::chrono::milliseconds(10));
    @synchronized(completionOrder) {
      [completionOrder addObject:@3];
    }
    [exp3 fulfill];
  });

  serial->async([exp4, completionOrder] {
    std::this_thread::sleep_for(std::chrono::milliseconds(100));
    @synchronized(completionOrder) {
      [completionOrder addObject:@4];
    }
    [exp4 fulfill];
  });

  [self waitForExpectations:@[ exp1, exp2, exp3, exp4 ] timeout:1.0];
  NSArray<NSNumber*>* expectedOrder = @[ @1, @2, @3, @4 ];
  XCTAssertEqualObjects(
      completionOrder,
      expectedOrder,
      @"Operations did not complete in expected order");
}

- (void)testSerialQueueMarkingAndRunningOnQueue {
  XCTestExpectation* exp1 = [self expectationWithDescription:@"Serial1 task"];
  XCTestExpectation* exp2 = [self expectationWithDescription:@"Serial2 task"];

  auto serial1 = diamond::dispatch::Queue::create(
      "com.test.default-serial",
      diamond::dispatch::IQueue::Type::Serial,
      {
          .marked = true,
      });

  auto serial2 = diamond::dispatch::Queue::create(
      "com.test-background-serial",
      diamond::dispatch::IQueue::Type::Serial,
      {
          .marked = true,
          .qos = diamond::dispatch::Queue::QoS::Background,
      });

  serial1->async([serial1, &exp1] {
    bool isRunningOnSerial1 = serial1->isRunningOnThisQueue();
    XCTAssertTrue(isRunningOnSerial1, @"Task should be running on serial1");
    [exp1 fulfill];
  });

  serial2->async([serial1, serial2, &exp2] {
    bool isRunningOnSerial1 = serial1->isRunningOnThisQueue();
    bool isRunningOnSerial2 = serial2->isRunningOnThisQueue();

    XCTAssertFalse(
        isRunningOnSerial1, @"Task should not be running on serial1");
    XCTAssertTrue(isRunningOnSerial2, @"Task should be running on serial2");
    [exp2 fulfill];
  });

  [self waitForExpectations:@[ exp1, exp2 ] timeout:2.0];
}

- (void)testConcurrentQueue {
  XCTestExpectation* exp1 = [self expectationWithDescription:@"Operation 1"];
  XCTestExpectation* exp2 = [self expectationWithDescription:@"Operation 2"];
  XCTestExpectation* exp3 = [self expectationWithDescription:@"Operation 3"];
  XCTestExpectation* exp4 = [self expectationWithDescription:@"Operation 4"];

  auto concurrent = diamond::dispatch::Queue::create(
      "com.test.concurrent", diamond::dispatch::IQueue::Type::Concurrent);

  NSMutableArray<NSNumber*>* completedOperations = [NSMutableArray array];

  concurrent->async([exp1, completedOperations] {
    @synchronized(completedOperations) {
      [completedOperations addObject:@1];
    }
    [exp1 fulfill];
  });

  concurrent->async([exp2, completedOperations] {
    @synchronized(completedOperations) {
      [completedOperations addObject:@2];
    }
    [exp2 fulfill];
  });

  concurrent->async([exp3, completedOperations] {
    @synchronized(completedOperations) {
      [completedOperations addObject:@3];
    }
    [exp3 fulfill];
  });

  concurrent->async([exp4, completedOperations] {
    @synchronized(completedOperations) {
      [completedOperations addObject:@4];
    }
    [exp4 fulfill];
  });

  [self waitForExpectations:@[ exp1, exp2, exp3, exp4 ] timeout:1.0];

  NSArray<NSNumber*>* sortedOperations =
      [completedOperations sortedArrayUsingSelector:@selector(compare:)];
  XCTAssertEqualObjects(sortedOperations, (@[ @1, @2, @3, @4 ]));
}

- (void)testConcurrentQueueMarkingAndRunningOnQueue {
  XCTestExpectation* exp1 = [self expectationWithDescription:@"Queue1 task 1"];
  XCTestExpectation* exp2 = [self expectationWithDescription:@"Queue1 task 2"];
  XCTestExpectation* exp3 = [self expectationWithDescription:@"Queue1 task 3"];
  XCTestExpectation* exp4 = [self expectationWithDescription:@"Queue1 task 4"];
  XCTestExpectation* exp5 = [self expectationWithDescription:@"Queue2 task 1"];
  XCTestExpectation* exp6 = [self expectationWithDescription:@"Queue2 task 2"];

  auto queue = diamond::dispatch::Queue::create(
      "com.simple-concurrent",
      diamond::dispatch::IQueue::Type::Concurrent,
      {
          .marked = true,
      });

  auto queue2 = diamond::dispatch::Queue::create(
      "com.simple-concurrent2",
      diamond::dispatch::IQueue::Type::Concurrent,
      {
          .marked = true,
      });

  auto simpleTask = [](int taskId, int sleepMs) {
    std::this_thread::sleep_for(std::chrono::milliseconds(sleepMs));
  };

  // Task 1: queue - 100ms
  queue->async([=, &exp1] {
    simpleTask(100, 100);
    [exp1 fulfill];
  });

  // Task 2: queue - 300ms with queue check
  queue->async([queue, simpleTask, &exp2] {
    simpleTask(101, 300);

    bool isRunningOnQueue1 = queue->isRunningOnThisQueue();
    XCTAssertTrue(isRunningOnQueue1, @"Task 101 should be running on queue1");
    [exp2 fulfill];
  });

  // Task 3: queue - 10ms
  queue->async([=, &exp3] {
    simpleTask(102, 10);
    [exp3 fulfill];
  });

  // Task 4: queue - 300ms
  queue->async([=, &exp4] {
    simpleTask(103, 300);
    [exp4 fulfill];
  });

  // Task 5: queue2 - 10ms with queue check
  queue2->async([queue, queue2, simpleTask, &exp5] {
    simpleTask(200, 10);

    bool isRunningOnQueue1 = queue->isRunningOnThisQueue();
    bool isRunningOnQueue2 = queue2->isRunningOnThisQueue();

    XCTAssertFalse(
        isRunningOnQueue1, @"Task 200 should not be running on queue1");
    XCTAssertTrue(isRunningOnQueue2, @"Task 200 should be running on queue2");
    [exp5 fulfill];
  });

  // Task 6: queue2 - 70ms
  queue2->async([=, &exp6] {
    simpleTask(201, 70);
    [exp6 fulfill];
  });

  [self waitForExpectations:@[ exp1, exp2, exp3, exp4, exp5, exp6 ]
                    timeout:1.0];
}

@end
