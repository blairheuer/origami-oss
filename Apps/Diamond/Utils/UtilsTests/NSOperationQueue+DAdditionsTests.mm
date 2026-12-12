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

#import <atomic>

#import <XCTest/XCTest.h>

#import <Utils/DAdapterOperation.h>
#import <Utils/NSOperationQueue+DAdditions.h>

#pragma mark - Test Operation

// Get an auto-increment value so we can test order of operations.
namespace {
std::atomic<int64_t> _counterOperationIndex = 0;
};

// Helper class that just increments a counter when run so you can test order.
@interface _CounterOperation : NSOperation
@property (nonatomic, readonly, assign) NSUInteger index;
@end

@implementation _CounterOperation

- (void)main
{
  std::atomic_fetch_add_explicit(&_counterOperationIndex, 1, std::memory_order_relaxed);
  _index = _counterOperationIndex.load();
}

@end

#pragma mark - Tests

@interface NSOperationQueueDAdditionsTests : XCTestCase
@end

@implementation NSOperationQueueDAdditionsTests

- (void)setUp
{
  _counterOperationIndex = 0;
}

#pragma mark - DScheduleSerial

- (void)test_DScheduleSerialOperations_basic
{
  _CounterOperation *const op1 = [_CounterOperation new];
  _CounterOperation *const op2 = [_CounterOperation new];
  _CounterOperation *const op3 = [_CounterOperation new];
  _CounterOperation *const op4 = [_CounterOperation new];
  _CounterOperation *const op5 = [_CounterOperation new];

  NSOperationQueue *queue = [NSOperationQueue new];
  queue.name = @"UtilsTests.DAdditionsTests.serialBasic";
  DScheduleOperations(DSerialOperations({
                        op1,
                        op2,
                        op3,
                        op4,
                        op5,
                      }),
                      {.queue = queue});
  [queue waitUntilAllOperationsAreFinished];

  XCTAssertEqual(op1.index, 1, @"Operation did not run or ran in wrong order.");
  XCTAssertEqual(op2.index, 2, @"Operation did not run or ran in wrong order.");
  XCTAssertEqual(op3.index, 3, @"Operation did not run or ran in wrong order.");
  XCTAssertEqual(op4.index, 4, @"Operation did not run or ran in wrong order.");
  XCTAssertEqual(op5.index, 5, @"Operation did not run or ran in wrong order.");
}

- (void)test_DScheduleSerialOperations_nested
{
  _CounterOperation *const op1 = [_CounterOperation new];
  _CounterOperation *const op2 = [_CounterOperation new];
  _CounterOperation *const op3 = [_CounterOperation new];
  _CounterOperation *const op4 = [_CounterOperation new];
  _CounterOperation *const op5 = [_CounterOperation new];

  NSOperationQueue *queue = [NSOperationQueue new];
  queue.name = @"UtilsTests.DAdditionsTests.serialNested";
  DScheduleOperations(DSerialOperations({
                        op1,
                        DSerialOperations({
                          op2,
                          op3,
                          op4,
                        }),
                        op5,
                      }),
                      {.queue = queue});
  [queue waitUntilAllOperationsAreFinished];

  XCTAssertEqual(op1.index, 1, @"Operation did not run or ran in wrong order.");
  XCTAssertEqual(op2.index, 2, @"Operation did not run or ran in wrong order.");
  XCTAssertEqual(op3.index, 3, @"Operation did not run or ran in wrong order.");
  XCTAssertEqual(op4.index, 4, @"Operation did not run or ran in wrong order.");
  XCTAssertEqual(op5.index, 5, @"Operation did not run or ran in wrong order.");
}

- (void)test_DScheduleSerialOperations_withNilOperation
{
  _CounterOperation *const op1 = [_CounterOperation new];
  _CounterOperation *const op2 = [_CounterOperation new];
  _CounterOperation *const op3 = [_CounterOperation new];
  _CounterOperation *const op4 = [_CounterOperation new];

  NSOperationQueue *queue = [NSOperationQueue new];
  queue.name = @"UtilsTests.DAdditionsTests.serialWithNil";
  DScheduleOperations(DSerialOperations({
                        op1,
                        op2,
                        nil,
                        op3,
                        op4,
                      }),
                      {.queue = queue});
  [queue waitUntilAllOperationsAreFinished];

  XCTAssertEqual(op1.index, 1, @"Operation did not run or ran in wrong order.");
  XCTAssertEqual(op2.index, 2, @"Operation did not run or ran in wrong order.");
  XCTAssertEqual(op3.index, 3, @"Operation did not run or ran in wrong order.");
  XCTAssertEqual(op4.index, 4, @"Operation did not run or ran in wrong order.");
}

- (void)test_DScheduleSerialOperations_fromArray
{
  _CounterOperation *const op1 = [_CounterOperation new];
  _CounterOperation *const op2 = [_CounterOperation new];
  _CounterOperation *const op3 = [_CounterOperation new];
  _CounterOperation *const op4 = [_CounterOperation new];
  _CounterOperation *const op5 = [_CounterOperation new];

  NSArray<NSOperation *> *const operations = @[ op1, op2, op3, op4, op5 ];

  NSOperationQueue *queue = [NSOperationQueue new];
  queue.name = @"UtilsTests.DAdditionsTests.serialFromArray";
  DScheduleOperations(DSerialOperations(DOperationsFromArray(operations)), {.queue = queue});
  [queue waitUntilAllOperationsAreFinished];

  XCTAssertEqual(op1.index, 1, @"Operation did not run or ran in wrong order.");
  XCTAssertEqual(op2.index, 2, @"Operation did not run or ran in wrong order.");
  XCTAssertEqual(op3.index, 3, @"Operation did not run or ran in wrong order.");
  XCTAssertEqual(op4.index, 4, @"Operation did not run or ran in wrong order.");
  XCTAssertEqual(op5.index, 5, @"Operation did not run or ran in wrong order.");
}

#pragma mark - DScheduleConcurrent

- (void)test_DScheduleConcurrentOperations_basic
{
  _CounterOperation *const op1 = [_CounterOperation new];
  _CounterOperation *const op2 = [_CounterOperation new];
  _CounterOperation *const op3 = [_CounterOperation new];
  _CounterOperation *const op4 = [_CounterOperation new];
  _CounterOperation *const op5 = [_CounterOperation new];

  NSOperationQueue *queue = [NSOperationQueue new];
  queue.name = @"UtilsTests.DAdditionsTests.concurrentBasic";
  DScheduleOperations(DConcurrentOperations({
                        op1,
                        op2,
                        op3,
                        op4,
                        op5,
                      }),
                      {.queue = queue});
  [queue waitUntilAllOperationsAreFinished];

  XCTAssertNotEqual(op1.index, 0, @"Operation did not run.");
  XCTAssertNotEqual(op2.index, 0, @"Operation did not run.");
  XCTAssertNotEqual(op3.index, 0, @"Operation did not run.");
  XCTAssertNotEqual(op4.index, 0, @"Operation did not run.");
  XCTAssertNotEqual(op5.index, 0, @"Operation did not run.");
}

- (void)test_DScheduleConcurrentOperations_nested
{
  _CounterOperation *const op1 = [_CounterOperation new];
  _CounterOperation *const op2 = [_CounterOperation new];
  _CounterOperation *const op3 = [_CounterOperation new];
  _CounterOperation *const op4 = [_CounterOperation new];
  _CounterOperation *const op5 = [_CounterOperation new];

  NSOperationQueue *queue = [NSOperationQueue new];
  queue.name = @"UtilsTests.DAdditionsTests.concurrentNested";
  DScheduleOperations(DConcurrentOperations({
                        op1,
                        DConcurrentOperations({
                          op2,
                          op3,
                          op4,
                        }),
                        op5,
                      }),
                      {.queue = queue});
  [queue waitUntilAllOperationsAreFinished];

  XCTAssertNotEqual(op1.index, 0, @"Operation did not run.");
  XCTAssertNotEqual(op2.index, 0, @"Operation did not run.");
  XCTAssertNotEqual(op3.index, 0, @"Operation did not run.");
  XCTAssertNotEqual(op4.index, 0, @"Operation did not run.");
  XCTAssertNotEqual(op5.index, 0, @"Operation did not run.");
}

- (void)test_DScheduleConcurrentOperations_withNilOperation
{
  _CounterOperation *const op1 = [_CounterOperation new];
  _CounterOperation *const op2 = [_CounterOperation new];
  _CounterOperation *const op3 = [_CounterOperation new];
  _CounterOperation *const op4 = [_CounterOperation new];
  NSOperationQueue *queue = [NSOperationQueue new];
  queue.name = @"UtilsTests.DAdditionsTests.concurrentWithNil";
  DScheduleOperations(DConcurrentOperations({
                        op1,
                        op2,
                        nil,
                        op3,
                        op4,
                      }),
                      {.queue = queue});
  [queue waitUntilAllOperationsAreFinished];

  XCTAssertNotEqual(op1.index, 0, @"Operation did not run.");
  XCTAssertNotEqual(op2.index, 0, @"Operation did not run.");
  XCTAssertNotEqual(op3.index, 0, @"Operation did not run.");
  XCTAssertNotEqual(op4.index, 0, @"Operation did not run.");
}

- (void)test_DScheduleConcurrentOperations_fromArray
{
  _CounterOperation *const op1 = [_CounterOperation new];
  _CounterOperation *const op2 = [_CounterOperation new];
  _CounterOperation *const op3 = [_CounterOperation new];
  _CounterOperation *const op4 = [_CounterOperation new];
  _CounterOperation *const op5 = [_CounterOperation new];

  NSArray<NSOperation *> *const operations = @[ op1, op2, op3, op4, op5 ];

  NSOperationQueue *queue = [NSOperationQueue new];
  queue.name = @"UtilsTests.DAdditionsTests.concurrentFromArray";
  DScheduleOperations(DConcurrentOperations(DOperationsFromArray(operations)), {.queue = queue});
  [queue waitUntilAllOperationsAreFinished];

  XCTAssertNotEqual(op1.index, 0, @"Operation did not run.");
  XCTAssertNotEqual(op2.index, 0, @"Operation did not run.");
  XCTAssertNotEqual(op3.index, 0, @"Operation did not run.");
  XCTAssertNotEqual(op4.index, 0, @"Operation did not run.");
  XCTAssertNotEqual(op5.index, 0, @"Operation did not run.");
}

#pragma mark - DScheduleOperations

- (void)test_DScheduleOperations_mixed1
{
  _CounterOperation *const op1 = [_CounterOperation new];
  _CounterOperation *const op2 = [_CounterOperation new];
  _CounterOperation *const op3 = [_CounterOperation new];
  _CounterOperation *const op4 = [_CounterOperation new];
  _CounterOperation *const op5 = [_CounterOperation new];

  NSOperationQueue *queue = [NSOperationQueue new];
  queue.name = @"UtilsTests.DAdditionsTests.mixed1";
  DScheduleOperations(DSerialOperations({
                        op1,
                        DConcurrentOperations({
                          op2,
                          op3,
                          op4,
                        }),
                        op5,
                      }),
                      {.queue = queue});
  [queue waitUntilAllOperationsAreFinished];

  XCTAssertEqual(op1.index, 1, @"Operation did not run or ran in wrong order.");
  XCTAssertNotEqual(op2.index, 0, @"Operation did not run.");
  XCTAssertGreaterThan(op2.index, op1.index, @"Operation did not run after previous.");
  XCTAssertLessThan(op2.index, op5.index, @"Operation did not run before next.");
  XCTAssertNotEqual(op3.index, 0, @"Operation did not run.");
  XCTAssertGreaterThan(op3.index, op1.index, @"Operation did not run after previous.");
  XCTAssertLessThan(op3.index, op5.index, @"Operation did not run before next.");
  XCTAssertNotEqual(op4.index, 0, @"Operation did not run.");
  XCTAssertGreaterThan(op4.index, op1.index, @"Operation did not run after previous.");
  XCTAssertLessThan(op4.index, op5.index, @"Operation did not run before next.");
  XCTAssertEqual(op5.index, 5, @"Operation did not run or ran in wrong order.");
}

- (void)test_DScheduleOperations_mixed2
{
  _CounterOperation *const op1 = [_CounterOperation new];
  _CounterOperation *const op2 = [_CounterOperation new];
  _CounterOperation *const op3 = [_CounterOperation new];
  _CounterOperation *const op4 = [_CounterOperation new];
  _CounterOperation *const op5 = [_CounterOperation new];

  NSOperationQueue *queue = [NSOperationQueue new];
  queue.name = @"UtilsTests.DAdditionsTests.mixed2";
  DScheduleOperations(DConcurrentOperations({
                        op1,
                        DSerialOperations({
                          op2,
                          op3,
                          op4,
                        }),
                        op5,
                      }),
                      {.queue = queue});
  [queue waitUntilAllOperationsAreFinished];

  XCTAssertNotEqual(op1.index, 0, @"Operation did not run.");
  XCTAssertNotEqual(op2.index, 0, @"Operation did not run.");
  XCTAssertLessThan(op2.index, op3.index, @"Operation did not run before next.");
  XCTAssertNotEqual(op3.index, 0, @"Operation did not run.");
  XCTAssertLessThan(op3.index, op4.index, @"Operation did not run before next.");
  XCTAssertNotEqual(op4.index, 0, @"Operation did not run.");
  XCTAssertNotEqual(op5.index, 0, @"Operation did not run.");
}

#pragma mark - Queues

- (void)test_DScheduleOperations_serial_defaultQueue
{
  __block BOOL blockCalled = NO;
  DScheduleOperations(DSerialOperations({
    [NSBlockOperation blockOperationWithBlock:^{
      blockCalled = YES;
      XCTAssertEqual(
        [NSOperationQueue currentQueue], DOperationDefaultQueue(), @"Operation did not run on default queue.");
    }],
  }));
  [DOperationDefaultQueue() waitUntilAllOperationsAreFinished];
  XCTAssertTrue(blockCalled, @"Block operation not called at all.");
}

- (void)test_DScheduleOperations_concurrent_defaultQueue
{
  __block BOOL blockCalled = NO;
  DScheduleOperations(DConcurrentOperations({
    [NSBlockOperation blockOperationWithBlock:^{
      blockCalled = YES;
      XCTAssertEqual(
        [NSOperationQueue currentQueue], DOperationDefaultQueue(), @"Operation did not run on default queue.");
    }],
  }));
  [DOperationDefaultQueue() waitUntilAllOperationsAreFinished];
  XCTAssertTrue(blockCalled, @"Block operation not called at all.");
}

#pragma mark - Queues

- (void)test_DScheduleOperations_specifyQueue
{
  NSOperationQueue *const queue1 = [NSOperationQueue new];
  queue1.name = @"UtilsTests.DAdditionsTests.specifyQueue";

  __block BOOL blockCalled = NO;
  DScheduleOperations(DSerialOperations({
                        [NSBlockOperation blockOperationWithBlock:^{
                          blockCalled = YES;
                          XCTAssertEqual(
                            [NSOperationQueue currentQueue], queue1, @"Operation did not run on expected queue.");
                        }],
                      }),
                      {.queue = queue1});
  [queue1 waitUntilAllOperationsAreFinished];
  XCTAssertTrue(blockCalled, @"Block operation not called at all.");
}

- (void)test_DScheduleOperations_specifyQueueOnSerial
{
  NSOperationQueue *const queue1 = [NSOperationQueue new];
  queue1.name = @"UtilsTests.DAdditionsTests.specifyQueueOnSerial";

  __block BOOL blockCalled = NO;
  DScheduleOperations(DSerialOperations(
    {
      [NSBlockOperation blockOperationWithBlock:^{
        blockCalled = YES;
        XCTAssertEqual([NSOperationQueue currentQueue], queue1, @"Operation did not run on expected queue.");
      }],
    },
    {.queue = queue1}));
  [queue1 waitUntilAllOperationsAreFinished];
  XCTAssertTrue(blockCalled, @"Block operation not called at all.");
}

- (void)test_DScheduleOperations_specifyQueueOnConcurrent
{
  NSOperationQueue *const queue1 = [NSOperationQueue new];
  queue1.name = @"UtilsTests.DAdditionsTests.specifyQueueOnConcurrent";

  __block BOOL blockCalled = NO;
  DScheduleOperations(DConcurrentOperations(
    {
      [NSBlockOperation blockOperationWithBlock:^{
        blockCalled = YES;
        XCTAssertEqual([NSOperationQueue currentQueue], queue1, @"Operation did not run on expected queue.");
      }],
    },
    {.queue = queue1}));
  [queue1 waitUntilAllOperationsAreFinished];
  XCTAssertTrue(blockCalled, @"Block operation not called at all.");
}

- (void)test_DScheduleOperations_specifyQueuesOnEach
{
  NSOperationQueue *const queue1 = [NSOperationQueue new];
  queue1.name = @"UtilsTests.DAdditionsTests.specifyQueuesOnEach1";
  NSOperationQueue *const queue2 = [NSOperationQueue new];
  queue2.name = @"UtilsTests.DAdditionsTests.specifyQueuesOnEach2";

  __block BOOL block1Called = NO;
  __block BOOL block2Called = NO;
  DScheduleOperations(DSerialOperations(
    {{[NSBlockOperation blockOperationWithBlock:^{
        block1Called = YES;
        XCTAssertEqual([NSOperationQueue currentQueue], queue1, @"Operation did not run on expected queue.");
      }],
      queue1},
     {[NSBlockOperation blockOperationWithBlock:^{
        block2Called = YES;
        XCTAssertEqual([NSOperationQueue currentQueue], queue2, @"Operation did not run on expected queue.");
      }],
      queue2}}));
  [queue1 waitUntilAllOperationsAreFinished];
  [queue2 waitUntilAllOperationsAreFinished];
  XCTAssertTrue(block1Called, @"Block operation not called at all.");
  XCTAssertTrue(block2Called, @"Block operation not called at all.");
}

- (void)test_DScheduleOperations_specifyQueuesMixed
{
  NSOperationQueue *const queue1 = [NSOperationQueue new];
  queue1.name = @"UtilsTests.DAdditionsTests.specifyQueuesMixed1";
  NSOperationQueue *const queue2 = [NSOperationQueue new];
  queue2.name = @"UtilsTests.DAdditionsTests.specifyQueuesMixed2";

  __block BOOL block1Called = NO;
  __block BOOL block2Called = NO;
  DScheduleOperations(DSerialOperations(
    {
      {[NSBlockOperation blockOperationWithBlock:^{
         block1Called = YES;
         XCTAssertEqual([NSOperationQueue currentQueue], queue1, @"Operation did not run on expected queue.");
       }],
       queue1},
      {[NSBlockOperation blockOperationWithBlock:^{
        block2Called = YES;
        XCTAssertEqual([NSOperationQueue currentQueue], queue2, @"Operation did not run on expected queue.");
      }]},
    },
    {.queue = queue2}));
  [queue1 waitUntilAllOperationsAreFinished];
  [queue2 waitUntilAllOperationsAreFinished];
  XCTAssertTrue(block1Called, @"Block operation not called at all.");
  XCTAssertTrue(block2Called, @"Block operation not called at all.");
}

#pragma mark - Each Fn

- (void)test_DScheduleOperations_serialEachFn
{
  _CounterOperation *const op1 = [_CounterOperation new];
  _CounterOperation *const op2 = [_CounterOperation new];
  _CounterOperation *const op3 = [_CounterOperation new];
  _CounterOperation *const op4 = [_CounterOperation new];
  _CounterOperation *const op5 = [_CounterOperation new];

  __block NSUInteger eachFnCallCount = 0;
  NSOperationQueue *queue = [NSOperationQueue new];
  queue.name = @"UtilsTests.DAdditionsTests.serialEachFn";
  DScheduleOperations(DSerialOperations({
                        op1,
                        op2,
                        op3,
                        op4,
                        op5,
                      }),
                      {.queue = queue, .eachFn = (^(NSOperation *const operation) {
                                         eachFnCallCount++;
                                         if (eachFnCallCount == 1) {
                                           XCTAssertEqual(operation, op1, @"Unexpected operation called for eachFn.");
                                         } else if (eachFnCallCount == 2) {
                                           XCTAssertEqual(operation, op2, @"Unexpected operation called for eachFn.");
                                         } else if (eachFnCallCount == 3) {
                                           XCTAssertEqual(operation, op3, @"Unexpected operation called for eachFn.");
                                         } else if (eachFnCallCount == 4) {
                                           XCTAssertEqual(operation, op4, @"Unexpected operation called for eachFn.");
                                         } else if (eachFnCallCount == 5) {
                                           XCTAssertEqual(operation, op5, @"Unexpected operation called for eachFn.");
                                         } else {
                                           XCTFail(@"eachFn called unexpected number of times.");
                                         }
                                       })});
  [queue waitUntilAllOperationsAreFinished];
  XCTAssertEqual(eachFnCallCount, 5, @"eachFn not called expected number of times.");
}

- (void)test_DScheduleOperations_concurrentEachFn
{
  _CounterOperation *const op1 = [_CounterOperation new];
  _CounterOperation *const op2 = [_CounterOperation new];
  _CounterOperation *const op3 = [_CounterOperation new];
  _CounterOperation *const op4 = [_CounterOperation new];
  _CounterOperation *const op5 = [_CounterOperation new];

  __block NSUInteger eachFnCallCount = 0;
  NSOperationQueue *queue = [NSOperationQueue new];
  queue.name = @"UtilsTests.DAdditionsTests.concurrentEachFn";
  DScheduleOperations(DConcurrentOperations({
                        op1,
                        op2,
                        op3,
                        op4,
                        op5,
                      }),
                      {.queue = queue, .eachFn = (^(NSOperation *const operation) {
                                         eachFnCallCount++;
                                         if (eachFnCallCount == 1) {
                                           XCTAssertEqual(operation, op1, @"Unexpected operation called for eachFn.");
                                         } else if (eachFnCallCount == 2) {
                                           XCTAssertEqual(operation, op2, @"Unexpected operation called for eachFn.");
                                         } else if (eachFnCallCount == 3) {
                                           XCTAssertEqual(operation, op3, @"Unexpected operation called for eachFn.");
                                         } else if (eachFnCallCount == 4) {
                                           XCTAssertEqual(operation, op4, @"Unexpected operation called for eachFn.");
                                         } else if (eachFnCallCount == 5) {
                                           XCTAssertEqual(operation, op5, @"Unexpected operation called for eachFn.");
                                         } else {
                                           XCTFail(@"eachFn called unexpected number of times.");
                                         }
                                       })});
  [queue waitUntilAllOperationsAreFinished];
  XCTAssertEqual(eachFnCallCount, 5, @"eachFn not called expected number of times.");
}

- (void)test_DScheduleOperations_multipleEachFn
{
  _CounterOperation *const op1 = [_CounterOperation new];
  _CounterOperation *const op2 = [_CounterOperation new];
  _CounterOperation *const op3 = [_CounterOperation new];
  _CounterOperation *const op4 = [_CounterOperation new];
  _CounterOperation *const op5 = [_CounterOperation new];

  __block NSUInteger innerEachFnCallCount = 0;
  __block NSUInteger outerEachFnCallCount = 0;
  NSOperationQueue *queue = [NSOperationQueue new];
  queue.name = @"UtilsTests.DAdditionsTests.multipleEachFn";
  DScheduleOperations(
    DSerialOperations(
      {
        op1,
        op2,
        op3,
        op4,
        op5,
      },
      {.eachFn = (^(NSOperation *const operation) {
         innerEachFnCallCount++;
         if (innerEachFnCallCount == 1) {
           XCTAssertEqual(operation, op1, @"Unexpected operation called for inner eachFn.");
         } else if (innerEachFnCallCount == 2) {
           XCTAssertEqual(operation, op2, @"Unexpected operation called for inner eachFn.");
         } else if (innerEachFnCallCount == 3) {
           XCTAssertEqual(operation, op3, @"Unexpected operation called for inner eachFn.");
         } else if (innerEachFnCallCount == 4) {
           XCTAssertEqual(operation, op4, @"Unexpected operation called for inner eachFn.");
         } else if (innerEachFnCallCount == 5) {
           XCTAssertEqual(operation, op5, @"Unexpected operation called for inner eachFn.");
         } else {
           XCTFail(@"Inner eachFn called unexpected number of times.");
         }
       })}),
    {.queue = queue, .eachFn = (^(NSOperation *const operation) {
                       outerEachFnCallCount++;
                       if (outerEachFnCallCount == 1) {
                         XCTAssertEqual(operation, op1, @"Unexpected operation called for outer eachFn.");
                       } else if (outerEachFnCallCount == 2) {
                         XCTAssertEqual(operation, op2, @"Unexpected operation called for outer eachFn.");
                       } else if (outerEachFnCallCount == 3) {
                         XCTAssertEqual(operation, op3, @"Unexpected operation called for outer eachFn.");
                       } else if (outerEachFnCallCount == 4) {
                         XCTAssertEqual(operation, op4, @"Unexpected operation called for outer eachFn.");
                       } else if (outerEachFnCallCount == 5) {
                         XCTAssertEqual(operation, op5, @"Unexpected operation called for outer eachFn.");
                       } else {
                         XCTFail(@"Outer eachFn called unexpected number of times.");
                       }
                     })});
  [queue waitUntilAllOperationsAreFinished];
  XCTAssertEqual(innerEachFnCallCount, 5, @"Inner eachFn not called expected number of times.");
  XCTAssertEqual(outerEachFnCallCount, 5, @"Outer eachFn not called expected number of times.");
}

#pragma mark - DAdapterOperation

- (void)test_DScheduleOperations_Adapter1
{
  NSOperation *const op1 = [NSOperation new];
  NSOperation *const op2 = [NSOperation new];

  __block BOOL adapterBlockCalled = NO;
  NSOperationQueue *queue = [NSOperationQueue new];
  queue.name = @"UtilsTests.DAdditionsTests.adapter1";
  DScheduleOperations(
    DSerialOperations({
      op1,
      [DAdapterOperation<NSOperation *, NSOperation *>
        newWithBlock:^(NSOperation *_Nonnull prevOp, NSOperation *_Nonnull nextOp) {
          adapterBlockCalled = YES;
          XCTAssertEqualObjects(prevOp, op1, @"DAdapterOperation did not provide correct previous operation.");
          XCTAssertEqualObjects(nextOp, op2, @"DAdapterOperation did not provide correct next operation.");
        }],
      op2,
    }),
    {.queue = queue});
  [queue waitUntilAllOperationsAreFinished];
  XCTAssertTrue(adapterBlockCalled, @"DAdapterOperation did not have block called at all.");
}

- (void)test_DScheduleOperations_Adapter2
{
  NSOperation *const op1 = [NSOperation new];
  NSOperation *const op2 = [NSOperation new];
  NSOperation *const op3 = [NSOperation new];

  __block BOOL adapterBlockCalled = NO;
  NSOperationQueue *queue = [NSOperationQueue new];
  queue.name = @"UtilsTests.DAdditionsTests.adapter2";
  DScheduleOperations(
    DSerialOperations({
      op1,
      op2,
      [DAdapter2Operation<NSOperation *, NSOperation *, NSOperation *>
        newWithBlock:^(NSOperation *_Nonnull prevOp1, NSOperation *_Nonnull prevOp2, NSOperation *_Nonnull nextOp) {
          adapterBlockCalled = YES;
          XCTAssertEqualObjects(prevOp1, op1, @"DAdapterOperation did not provide correct previous operation 1.");
          XCTAssertEqualObjects(prevOp2, op2, @"DAdapterOperation did not provide correct previous operation 2.");
          XCTAssertEqualObjects(nextOp, op3, @"DAdapterOperation did not provide correct next operation.");
        }],
      op3,
    }),
    {.queue = queue});
  [queue waitUntilAllOperationsAreFinished];
  XCTAssertTrue(adapterBlockCalled, @"DAdapterOperation did not have block called at all.");
}

- (void)test_DScheduleOperations_Adapter3
{
  NSOperation *const op1 = [NSOperation new];
  NSOperation *const op2 = [NSOperation new];
  NSOperation *const op3 = [NSOperation new];
  NSOperation *const op4 = [NSOperation new];

  __block BOOL adapterBlockCalled = NO;
  NSOperationQueue *queue = [NSOperationQueue new];
  queue.name = @"UtilsTests.DAdditionsTests.adapter3";
  DScheduleOperations(
    DSerialOperations({
      op1,
      op2,
      op3,
      [DAdapter3Operation<NSOperation *, NSOperation *, NSOperation *, NSOperation *>
        newWithBlock:^(NSOperation *_Nonnull prevOp1,
                       NSOperation *_Nonnull prevOp2,
                       NSOperation *_Nonnull prevOp3,
                       NSOperation *_Nonnull nextOp) {
          adapterBlockCalled = YES;
          XCTAssertEqualObjects(prevOp1, op1, @"DAdapterOperation did not provide correct previous operation 1.");
          XCTAssertEqualObjects(prevOp2, op2, @"DAdapterOperation did not provide correct previous operation 2.");
          XCTAssertEqualObjects(prevOp3, op3, @"DAdapterOperation did not provide correct previous operation 3.");
          XCTAssertEqualObjects(nextOp, op4, @"DAdapterOperation did not provide correct next operation.");
        }],
      op4,
    }),
    {.queue = queue});
  [queue waitUntilAllOperationsAreFinished];
  XCTAssertTrue(adapterBlockCalled, @"DAdapterOperation did not have block called at all.");
}

- (void)test_DScheduleOperations_Adapter4
{
  NSOperation *const op1 = [NSOperation new];
  NSOperation *const op2 = [NSOperation new];
  NSOperation *const op3 = [NSOperation new];
  NSOperation *const op4 = [NSOperation new];
  NSOperation *const op5 = [NSOperation new];

  __block BOOL adapterBlockCalled = NO;
  NSOperationQueue *queue = [NSOperationQueue new];
  queue.name = @"UtilsTests.DAdditionsTests.adapter4";
  DScheduleOperations(
    DSerialOperations({
      op1,
      op2,
      op3,
      op4,
      [DAdapter4Operation<NSOperation *, NSOperation *, NSOperation *, NSOperation *, NSOperation *>
        newWithBlock:^(NSOperation *_Nonnull prevOp1,
                       NSOperation *_Nonnull prevOp2,
                       NSOperation *_Nonnull prevOp3,
                       NSOperation *_Nonnull prevOp4,
                       NSOperation *_Nonnull nextOp) {
          adapterBlockCalled = YES;
          XCTAssertEqualObjects(prevOp1, op1, @"DAdapterOperation did not provide correct previous operation 1.");
          XCTAssertEqualObjects(prevOp2, op2, @"DAdapterOperation did not provide correct previous operation 2.");
          XCTAssertEqualObjects(prevOp3, op3, @"DAdapterOperation did not provide correct previous operation 3.");
          XCTAssertEqualObjects(prevOp4, op4, @"DAdapterOperation did not provide correct previous operation 4.");
          XCTAssertEqualObjects(nextOp, op5, @"DAdapterOperation did not provide correct next operation.");
        }],
      op5,
    }),
    {.queue = queue});
  [queue waitUntilAllOperationsAreFinished];
  XCTAssertTrue(adapterBlockCalled, @"DAdapterOperation did not have block called at all.");
}

- (void)test_DScheduleOperations_Adapter5
{
  NSOperation *const op1 = [NSOperation new];
  NSOperation *const op2 = [NSOperation new];
  NSOperation *const op3 = [NSOperation new];
  NSOperation *const op4 = [NSOperation new];
  NSOperation *const op5 = [NSOperation new];
  NSOperation *const op6 = [NSOperation new];

  __block BOOL adapterBlockCalled = NO;
  NSOperationQueue *queue = [NSOperationQueue new];
  queue.name = @"UtilsTests.DAdditionsTests.adapter5";
  DScheduleOperations(
    DSerialOperations({
      op1,
      op2,
      op3,
      op4,
      op5,
      [DAdapter5Operation<NSOperation *, NSOperation *, NSOperation *, NSOperation *, NSOperation *, NSOperation *>
        newWithBlock:^(NSOperation *_Nonnull prevOp1,
                       NSOperation *_Nonnull prevOp2,
                       NSOperation *_Nonnull prevOp3,
                       NSOperation *_Nonnull prevOp4,
                       NSOperation *_Nonnull prevOp5,
                       NSOperation *_Nonnull nextOp) {
          adapterBlockCalled = YES;
          XCTAssertEqualObjects(prevOp1, op1, @"DAdapterOperation did not provide correct previous operation 1.");
          XCTAssertEqualObjects(prevOp2, op2, @"DAdapterOperation did not provide correct previous operation 2.");
          XCTAssertEqualObjects(prevOp3, op3, @"DAdapterOperation did not provide correct previous operation 3.");
          XCTAssertEqualObjects(prevOp4, op4, @"DAdapterOperation did not provide correct previous operation 4.");
          XCTAssertEqualObjects(prevOp5, op5, @"DAdapterOperation did not provide correct previous operation 5.");
          XCTAssertEqualObjects(nextOp, op6, @"DAdapterOperation did not provide correct next operation.");
        }],
      op6,
    }),
    {.queue = queue});
  [queue waitUntilAllOperationsAreFinished];
  XCTAssertTrue(adapterBlockCalled, @"DAdapterOperation did not have block called at all.");
}

- (void)test_DScheduleOperations_AdapterN
{
  NSOperation *const op1 = [NSOperation new];
  NSOperation *const op2 = [NSOperation new];
  NSOperation *const op3 = [NSOperation new];
  NSOperation *const op4 = [NSOperation new];

  __block BOOL adapterBlockCalled = NO;
  NSOperationQueue *queue = [NSOperationQueue new];
  queue.name = @"UtilsTests.DAdditionsTests.adapterN";
  DScheduleOperations(
    DSerialOperations({
      DConcurrentOperations({
        op1,
        op2,
        op3,
      }),
      [DAdapterNOperation<NSOperation *, NSOperation *>
        newWithBlock:^(NSArray<NSOperation *> *_Nonnull prevOps, NSOperation *_Nonnull nextOp) {
          adapterBlockCalled = true;
          XCTAssertEqual(
            prevOps.count, 3, @"DAdapterOperation not provided with the correct number of previous operations.");
          XCTAssertEqualObjects(prevOps[0], op1, @"DAdapterOperation did not provide correct previous operation 1.");
          XCTAssertEqualObjects(prevOps[1], op2, @"DAdapterOperation did not provide correct previous operation 2.");
          XCTAssertEqualObjects(prevOps[2], op3, @"DAdapterOperation did not provide correct previous operation 3.");
          XCTAssertEqualObjects(nextOp, op4, @"DAdapterOperation did not provide correct next operation.");
        }],
      op4,
    }),
    {.queue = queue});
  [queue waitUntilAllOperationsAreFinished];
  XCTAssertTrue(adapterBlockCalled, @"DAdapterOperation did not have block called at all.");
}

- (void)test_DScheduleOperations_Adapter_Concurrent
{
  NSOperation *const op1 = [NSOperation new];
  NSOperation *const op2 = [NSOperation new];
  NSOperation *const op3 = [NSOperation new];
  NSOperation *const op4 = [NSOperation new];

  __block BOOL adapterBlockCalled = NO;
  NSOperationQueue *queue = [NSOperationQueue new];
  queue.name = @"UtilsTests.DAdditionsTests.adapterConcurrent";
  DScheduleOperations(
    DSerialOperations({
      DConcurrentOperations({
        op1,
        op2,
        op3,
      }),
      [DAdapter3Operation<NSOperation *, NSOperation *, NSOperation *, NSOperation *>
        newWithBlock:^(NSOperation *_Nonnull prevOp1,
                       NSOperation *_Nonnull prevOp2,
                       NSOperation *_Nonnull prevOp3,
                       NSOperation *_Nonnull nextOp) {
          adapterBlockCalled = YES;
          XCTAssertEqualObjects(prevOp1, op1, @"DAdapterOperation did not provide correct previous operation 1.");
          XCTAssertEqualObjects(prevOp2, op2, @"DAdapterOperation did not provide correct previous operation 2.");
          XCTAssertEqualObjects(prevOp3, op3, @"DAdapterOperation did not provide correct previous operation 3.");
          XCTAssertEqualObjects(nextOp, op4, @"DAdapterOperation did not provide correct next operation.");
        }],
      op4,
    }),
    {.queue = queue});
  [queue waitUntilAllOperationsAreFinished];
  XCTAssertTrue(adapterBlockCalled, @"DAdapterOperation did not have block called at all.");
}

- (void)test_DScheduleOperations_Adapter_Misc1
{
  NSOperation *const op1a = [NSOperation new];
  NSOperation *const op1b = [NSOperation new];
  NSOperation *const op2a = [NSOperation new];
  NSOperation *const op2b = [NSOperation new];
  NSOperation *const op3 = [NSOperation new];

  __block BOOL adapterBlockCalled = NO;
  NSOperationQueue *queue = [NSOperationQueue new];
  queue.name = @"UtilsTests.DAdditionsTests.adapterMisc1";
  DScheduleOperations(
    DSerialOperations({
      DConcurrentOperations({
        DSerialOperations({
          op1a,
          op1b,
        }),
        DSerialOperations({
          op2a,
          op2b,
        }),
      }),
      [DAdapter2Operation<NSOperation *, NSOperation *, NSOperation *>
        newWithBlock:^(NSOperation *_Nonnull prevOp1, NSOperation *_Nonnull prevOp2, NSOperation *_Nonnull nextOp) {
          adapterBlockCalled = YES;
          XCTAssertEqualObjects(prevOp1, op1b, @"DAdapterOperation did not provide correct previous operation 1.");
          XCTAssertEqualObjects(prevOp2, op2b, @"DAdapterOperation did not provide correct previous operation 2.");
          XCTAssertEqualObjects(nextOp, op3, @"DAdapterOperation did not provide correct next operation.");
        }],
      op3,
    }),
    {.queue = queue});
  [queue waitUntilAllOperationsAreFinished];
  XCTAssertTrue(adapterBlockCalled, @"DAdapterOperation did not have block called at all.");
}

- (void)test_DScheduleOperations_Adapter_Misc2
{
  NSOperation *const op1a = [NSOperation new];
  NSOperation *const op1b = [NSOperation new];
  NSOperation *const op2a = [NSOperation new];
  NSOperation *const op2b = [NSOperation new];
  NSOperation *const op3 = [NSOperation new];

  __block BOOL adapterBlockCalled = NO;
  NSOperationQueue *queue = [NSOperationQueue new];
  queue.name = @"UtilsTests.DAdditionsTests.adapterMisc2";
  DScheduleOperations(
    DSerialOperations({
      DConcurrentOperations({
        DSerialOperations({
          op1a,
          op1b,
        }),
        DConcurrentOperations({
          op2a,
          op2b,
        }),
      }),
      [DAdapter3Operation<NSOperation *, NSOperation *, NSOperation *, NSOperation *>
        newWithBlock:^(NSOperation *_Nonnull prevOp1,
                       NSOperation *_Nonnull prevOp2,
                       NSOperation *_Nonnull prevOp3,
                       NSOperation *_Nonnull nextOp) {
          adapterBlockCalled = YES;
          XCTAssertEqualObjects(prevOp1, op1b, @"DAdapterOperation did not provide correct previous operation 1.");
          XCTAssertEqualObjects(prevOp2, op2a, @"DAdapterOperation did not provide correct previous operation 2.");
          XCTAssertEqualObjects(prevOp3, op2b, @"DAdapterOperation did not provide correct previous operation 3.");
          XCTAssertEqualObjects(nextOp, op3, @"DAdapterOperation did not provide correct next operation.");
        }],
      op3,
    }),
    {.queue = queue});
  [queue waitUntilAllOperationsAreFinished];
  XCTAssertTrue(adapterBlockCalled, @"DAdapterOperation did not have block called at all.");
}

- (void)test_DScheduleOperations_Final1
{
  NSOperation *const op1 = [NSOperation new];

  __block BOOL finalBlockCalled = NO;
  NSOperationQueue *queue = [NSOperationQueue new];
  queue.name = @"UtilsTests.DAdditionsTests.final1";
  DScheduleOperations(DSerialOperations({
                        op1,
                        [DFinalOperation<NSOperation *> newWithBlock:^(NSOperation *_Nonnull prevOp) {
                          finalBlockCalled = YES;
                          XCTAssertEqualObjects(
                            prevOp, op1, @"DFinalOperation did not provide correct previous operation.");
                        }],
                      }),
                      {.queue = queue});
  [queue waitUntilAllOperationsAreFinished];
  XCTAssertTrue(finalBlockCalled, @"DFinalOperation did not have block called at all.");
}

- (void)test_DScheduleOperations_Final2
{
  NSOperation *const op1 = [NSOperation new];
  NSOperation *const op2 = [NSOperation new];

  __block BOOL finalBlockCalled = NO;
  NSOperationQueue *queue = [NSOperationQueue new];
  queue.name = @"UtilsTests.DAdditionsTests.final2";
  DScheduleOperations(
    DSerialOperations({
      op1,
      op2,
      [DFinal2Operation<NSOperation *, NSOperation *>
        newWithBlock:^(NSOperation *_Nonnull prevOp1, NSOperation *_Nonnull prevOp2) {
          finalBlockCalled = YES;
          XCTAssertEqualObjects(prevOp1, op1, @"DFinalOperation did not provide correct previous operation 1.");
          XCTAssertEqualObjects(prevOp2, op2, @"DFinalOperation did not provide correct previous operation 2.");
        }],
    }),
    {.queue = queue});
  [queue waitUntilAllOperationsAreFinished];
  XCTAssertTrue(finalBlockCalled, @"DFinalOperation did not have block called at all.");
}

- (void)test_DScheduleOperations_Final3
{
  NSOperation *const op1 = [NSOperation new];
  NSOperation *const op2 = [NSOperation new];
  NSOperation *const op3 = [NSOperation new];

  __block BOOL finalBlockCalled = NO;
  NSOperationQueue *queue = [NSOperationQueue new];
  queue.name = @"UtilsTests.DAdditionsTests.final3";
  DScheduleOperations(
    DSerialOperations({
      op1,
      op2,
      op3,
      [DFinal3Operation<NSOperation *, NSOperation *, NSOperation *>
        newWithBlock:^(NSOperation *_Nonnull prevOp1, NSOperation *_Nonnull prevOp2, NSOperation *_Nonnull prevOp3) {
          finalBlockCalled = YES;
          XCTAssertEqualObjects(prevOp1, op1, @"DFinalOperation did not provide correct previous operation 1.");
          XCTAssertEqualObjects(prevOp2, op2, @"DFinalOperation did not provide correct previous operation 2.");
          XCTAssertEqualObjects(prevOp3, op3, @"DFinalOperation did not provide correct previous operation 3.");
        }],
    }),
    {.queue = queue});
  [queue waitUntilAllOperationsAreFinished];
  XCTAssertTrue(finalBlockCalled, @"DFinalOperation did not have block called at all.");
}

- (void)test_DScheduleOperations_Final4
{
  NSOperation *const op1 = [NSOperation new];
  NSOperation *const op2 = [NSOperation new];
  NSOperation *const op3 = [NSOperation new];
  NSOperation *const op4 = [NSOperation new];

  __block BOOL finalBlockCalled = NO;
  NSOperationQueue *queue = [NSOperationQueue new];
  queue.name = @"UtilsTests.DAdditionsTests.final4";
  DScheduleOperations(
    DSerialOperations({
      op1,
      op2,
      op3,
      op4,
      [DFinal4Operation<NSOperation *, NSOperation *, NSOperation *, NSOperation *>
        newWithBlock:^(NSOperation *_Nonnull prevOp1,
                       NSOperation *_Nonnull prevOp2,
                       NSOperation *_Nonnull prevOp3,
                       NSOperation *_Nonnull prevOp4) {
          finalBlockCalled = YES;
          XCTAssertEqualObjects(prevOp1, op1, @"DFinalOperation did not provide correct previous operation 1.");
          XCTAssertEqualObjects(prevOp2, op2, @"DFinalOperation did not provide correct previous operation 2.");
          XCTAssertEqualObjects(prevOp3, op3, @"DFinalOperation did not provide correct previous operation 3.");
          XCTAssertEqualObjects(prevOp4, op4, @"DFinalOperation did not provide correct previous operation 4.");
        }],
    }),
    {.queue = queue});
  [queue waitUntilAllOperationsAreFinished];
  XCTAssertTrue(finalBlockCalled, @"DFinalOperation did not have block called at all.");
}

- (void)test_DScheduleOperations_Final5
{
  NSOperation *const op1 = [NSOperation new];
  NSOperation *const op2 = [NSOperation new];
  NSOperation *const op3 = [NSOperation new];
  NSOperation *const op4 = [NSOperation new];
  NSOperation *const op5 = [NSOperation new];

  __block BOOL finalBlockCalled = NO;
  NSOperationQueue *queue = [NSOperationQueue new];
  queue.name = @"UtilsTests.DAdditionsTests.final5";
  DScheduleOperations(
    DSerialOperations({
      op1,
      op2,
      op3,
      op4,
      op5,
      [DFinal5Operation<NSOperation *, NSOperation *, NSOperation *, NSOperation *, NSOperation *>
        newWithBlock:^(NSOperation *_Nonnull prevOp1,
                       NSOperation *_Nonnull prevOp2,
                       NSOperation *_Nonnull prevOp3,
                       NSOperation *_Nonnull prevOp4,
                       NSOperation *_Nonnull prevOp5) {
          finalBlockCalled = YES;
          XCTAssertEqualObjects(prevOp1, op1, @"DFinalOperation did not provide correct previous operation 1.");
          XCTAssertEqualObjects(prevOp2, op2, @"DFinalOperation did not provide correct previous operation 2.");
          XCTAssertEqualObjects(prevOp3, op3, @"DFinalOperation did not provide correct previous operation 3.");
          XCTAssertEqualObjects(prevOp4, op4, @"DFinalOperation did not provide correct previous operation 4.");
          XCTAssertEqualObjects(prevOp5, op5, @"DFinalOperation did not provide correct previous operation 5.");
        }],
    }),
    {.queue = queue});
  [queue waitUntilAllOperationsAreFinished];
  XCTAssertTrue(finalBlockCalled, @"DFinalOperation did not have block called at all.");
}

- (void)test_DScheduleOperations_FinalN
{
  NSOperation *const op1 = [NSOperation new];
  NSOperation *const op2 = [NSOperation new];
  NSOperation *const op3 = [NSOperation new];

  __block BOOL finalBlockCalled = NO;
  NSOperationQueue *queue = [NSOperationQueue new];
  queue.name = @"UtilsTests.DAdditionsTests.finalN";
  DScheduleOperations(
    DSerialOperations({
      DConcurrentOperations({
        op1,
        op2,
        op3,
      }),
      [DFinalNOperation<NSOperation *> newWithBlock:^(NSArray<NSOperation *> *_Nonnull prevOps) {
        finalBlockCalled = true;
        XCTAssertEqual(
          prevOps.count, 3, @"DFinalOperation not provided with the correct number of previous operations.");
        XCTAssertEqualObjects(prevOps[0], op1, @"DFinalOperation did not provide correct previous operation 1.");
        XCTAssertEqualObjects(prevOps[1], op2, @"DFinalOperation did not provide correct previous operation 2.");
        XCTAssertEqualObjects(prevOps[2], op3, @"DFinalOperation did not provide correct previous operation 3.");
      }],
    }),
    {.queue = queue});
  [queue waitUntilAllOperationsAreFinished];
  XCTAssertTrue(finalBlockCalled, @"DFinalOperation did not have block called at all.");
}

@end
