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

#import <utility>
#import <vector>

#import <Foundation/Foundation.h>

NS_ASSUME_NONNULL_BEGIN

/*
 DSheduleOperations() allows you to easily schedule operations that are serial or concurrent
 on the desired queue(s). This sets up all the dependencies based on how you configure them,
 schedules them on the queues, and starts the operations.

 Additionally, this can use the DAdapterOperations to easily pass information between one (or
 more operations) and the next operation.

 Examples:

 Run 2 block operations in order.

   DScheduleOperations(
     DSerialOperations({
       [NSBlockOperation blockOperationWithBlock:^{ NSLog(@"First!"); }],
       [NSBlockOperation blockOperationWithBlock:^{ NSLog(@"Last!"); }],
     }),
   );

 Run 2 block operations in parallel.

   DScheduleOperations(
     DConcurrentOperations({
       [NSBlockOperation blockOperationWithBlock:^{ NSLog(@"First or Last!"); }],
       [NSBlockOperation blockOperationWithBlock:^{ NSLog(@"First or Last!"); }],
     }),
   );

 Run 4 block operations, 2 in parallel after the first and before the last.

   DScheduleOperations(
     DSerialOperations({
       [NSBlockOperation blockOperationWithBlock:^{ NSLog(@"First!"); }],
       DConcurrentOperations({
         [NSBlockOperation blockOperationWithBlock:^{ NSLog(@"Second or Third!"); }],
         [NSBlockOperation blockOperationWithBlock:^{ NSLog(@"Second or Third!"); }],
       }),
       [NSBlockOperation blockOperationWithBlock:^{ NSLog(@"Last!"); }],
     }),
   );

 Run 3 operations, passing information between the first and last with an adapter.

   DScheduleOperations(
     DSerialOperations({
       [MyOperation new],
       [DAdapterOperation<MyOperation *, MyOtherOperation *>
        newWithBlock:^(MyOperation *_Nonnull prevOp, MyOtherOperation *_Nonnull nextOp) {
         nextOp.input = prevOp.output;
       }],
       [MyOtherOperation new],
     }),
   );

 You can also pass in config about the scheduling to DScheduleOperations(), DSerialOperations(),
 or DConcurrentOperations() as a second parameter. By default you can pass in a queue to use to
 schedule for anything that does not have the queue defined within its context (otherwise these
 default to DOperationDefaultQueue() which will run them on a background thread).

 You can also specify a block to be called on each block when it is processed in order to easily
 set a delegate or do other work on each operation. If this exists at multiple levels in the
 schedule, it will be called for each block within its context.

 Examples:

 Run operations on specified queue.

   DScheduleOperations(
     DSerialOperations({
       [MyOperation1 new],
       [MyOperation2 new],
     }),
     { .queue = [NSOperationQueue mainQueue] }
   });

 Run operations with block called for each.

   DScheduleOperations(
     DSerialOperations({
       [MyOperation1 new],
       [MyOperation2 new],
     }),
     {
       .eachFn = ^(NSOperation *const operation) {
         ...
       }
     }
   );

 Run operations on specified queue with block called for each.

   DScheduleOperations(
     DSerialOperations({
       [MyOperation1 new],
       [MyOperation2 new],
     }),
     {
       .queue = [NSOperationQueue mainQueue],
       .eachFn = ^(NSOperation *const operation) {
         ...
       }
     }
   );

 */

struct DOperationConfig;
struct DScheduleConfig;

/**
 * Schedules operations that have been created with DSerialOperations() and/or DConcurrentOperations().
 * You must call this to actually schedule the operations.
 *
 * @param config Config for operations to schedule. Pass in DSerialOperations() or DConcurrentOperations().
 * @param scheduleConfig Config for scheduling. You can just pass in the default queue to schedule on, as a convenience.
 */
void DScheduleOperations(const DOperationConfig &operationConfig);
void DScheduleOperations(const DOperationConfig &operationConfig, const DScheduleConfig &scheduleConfig);

/**
 * Configures operations to run serially (that is each depends on the previous).
 *
 * @param configs Configs for operations to schedule.
 * @param defaultQueue The queue to schedule the operations on, if they do not specify a queue.
 * If neither the config nor this specifies a queue, the queue passed to DScheduleOperations() will be used.
 * @return Config for the configured operations. Can pass recursively to DSerialOperations() or
 * DConcurrentOperations() and must eventually be passed to DScheduleOperations() to actually schedule.
 */
DOperationConfig DSerialOperations(std::vector<DOperationConfig> &&configs);
DOperationConfig DSerialOperations(std::vector<DOperationConfig> &&configs, const DScheduleConfig &scheduleConfig);

/**
 * Configures operations to run concurrently (that is they do not depend on each other).
 *
 * @param configs Configs for operations to schedule.
 * @param defaultQueue The queue to schedule the operations on, if they do not specify a queue.
 * If neither the config nor this specifies a queue, the queue passed to DScheduleOperations() will be used.
 * @return Config for the configured operations. Can pass recursively to DSerialOperations() or
 * DConcurrentOperations() and must eventually be passed to DScheduleOperations() to actually schedule.
 */
DOperationConfig DConcurrentOperations(std::vector<DOperationConfig> &&configs);
DOperationConfig DConcurrentOperations(std::vector<DOperationConfig> &&configs, const DScheduleConfig &scheduleConfig);

/**
 * Takes in an array of NSOperations and returns a vector of DOperationConfigs that can be passed
 * to DSerialOperations() or DConcurrentOperations(). Useful when creating a dynamic set of
 * operations from an existing array.
 *
 * @param operations Array of operations.
 * @return Vector of configs.
 */
std::vector<DOperationConfig> DOperationsFromArray(NSArray<NSOperation *> *const operations);

/**
 * Default queue to use for operations that do not specify a queue. Note that this queue
 * allows concurrent operations, but the *scheduling* should dictate whether the operations
 * themselves can be run serially or concurrently.
 */
NSOperationQueue *DOperationDefaultQueue(void);

#pragma mark - DOperationConfig

/**
 * Defines the config for scheduling an operation.
 *
 * See documentation at the top of this file for examples on how to use.
 */
struct DOperationConfig {
  /**
   * NOTE: You can construct a DOperationConfig by just passing an NSOperation. See examples.
   */
  DOperationConfig(NSOperation *_Nullable operation, NSOperationQueue *_Nullable queue = nil);

private:
  /// Configures the operations to be scheduled. Called by friend functions listed below.
  static DOperationConfig configureOperations(const BOOL serial,
                                              std::vector<DOperationConfig> &&configs,
                                              const DScheduleConfig &scheduleConfig);

  /// Allow these functions to access the private members to configure/perform scheduling.
  friend void DScheduleOperations(const DOperationConfig &operationConfig, const DScheduleConfig &scheduleConfig);
  friend DOperationConfig DSerialOperations(std::vector<DOperationConfig> &&configs,
                                            const DScheduleConfig &scheduleConfig);
  friend DOperationConfig DConcurrentOperations(std::vector<DOperationConfig> &&configs,
                                                const DScheduleConfig &scheduleConfig);

  /// Used internally when returning from scheduling to add extra metadata to use recursively.
  DOperationConfig(std::vector<DOperationConfig> recursiveOperationConfigs,
                   NSArray<NSOperation *> *recursiveFirstOperations,
                   NSArray<NSOperation *> *recursiveLastOperations)
    : recursiveOperationConfigs_(std::move(recursiveOperationConfigs))
    , recursiveFirstOperations_(recursiveFirstOperations)
    , recursiveLastOperations_(recursiveLastOperations) { };

  /// Whether this config is empty, which means it was created by a null operation and
  /// does not have any recursive operations.
  bool empty(void) const;

  /// Returns the first operations for this config. Used to know what operations should
  /// be dependent on the previous, if needed. By default this is the operation, but some
  /// are a collection of concurrent operations, so they must be returned.
  NSArray<NSOperation *> *firstOperations(void) const;

  /// Returns the last operations for this config. Used to know what operations the next
  /// operations should depend on, if needed By default this is the operation, but some
  /// are a collection of concurrent operations, so they must be returned.
  NSArray<NSOperation *> *lastOperations(void) const;

  /// The operation to schedule. Can just pass this and avoid struct.
  NSOperation *_Nullable const operation_ = nil;

  /// The queue to schedule this on. Only needed if different from default.
  NSOperationQueue *_Nullable queue_ = nil;

  /// DOperationConfigs from a recursive call to DSerialOperations() or DConcurrentOperations()
  /// that define operations that need to be scheduled with DScheduleOperations().
  const std::vector<DOperationConfig> recursiveOperationConfigs_ = {};

  /// Used internally when returning from scheduling so that we can recursively
  /// connect things to the first of a subset of operations.
  NSArray<NSOperation *> *_Nullable const recursiveFirstOperations_ = nil;

  /// Used internally when returning from scheduling so that we can recursively
  /// connect things to the last of a subset of operations.
  NSArray<NSOperation *> *_Nullable const recursiveLastOperations_ = nil;
};

#pragma mark - DScheduleConfig

/**
 * Defines the config for scheduling.
 *
 * See documentation at the top of this file for examples on how to use.
 */
struct DScheduleConfig {
  /// The default queue to schedule. Only needed if different from default.
  NSOperationQueue *const _Nullable queue = nil;

  /// Define a block that will be called on each operation.
  void (^eachFn)(NSOperation *const operation) = nil;
};

NS_ASSUME_NONNULL_END
