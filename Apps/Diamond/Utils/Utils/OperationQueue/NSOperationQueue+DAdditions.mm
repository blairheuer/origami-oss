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

#import "NSOperationQueue+DAdditions.h"

#import <DEReportObjC/DEReportObjC.h>
#import <Utils/DAdapterOperation.h>
#import <Utils/DAdapterOperation+Private.h>
#import <Utils/DESafeAccess.h>

NS_ASSUME_NONNULL_BEGIN

void DScheduleOperations(const DOperationConfig &operationConfig)
{
  DScheduleOperations(operationConfig, DScheduleConfig());
}

void DScheduleOperations(const DOperationConfig &operationConfig, const DScheduleConfig &scheduleConfig)
{
  if (operationConfig.operation_ != nil) {
    // If this has an eachFn defined, then call it on each operation.
    if (scheduleConfig.eachFn) {
      scheduleConfig.eachFn(operationConfig.operation_);
    }
    // This is an actual operation, so schedule it on the desired queue.
    NSOperationQueue *queue = operationConfig.queue_ ?: scheduleConfig.queue;
    if (queue == nil) {
      // If no queue specified on the operation itself or default provided for
      // scheduling, the fallback to the global default queue.
      queue = DOperationDefaultQueue();
    }
    [queue addOperation:operationConfig.operation_];
  } else if (!operationConfig.recursiveOperationConfigs_.empty()) {
    // This is just a recursive operation config, so recurse on configs.
    for (const auto &recursiveOperationConfig : operationConfig.recursiveOperationConfigs_) {
      DScheduleOperations(recursiveOperationConfig, scheduleConfig);
    }
  }
}

DOperationConfig DSerialOperations(std::vector<DOperationConfig> &&configs)
{
  return DSerialOperations(std::move(configs), DScheduleConfig());
}

DOperationConfig DSerialOperations(std::vector<DOperationConfig> &&configs, const DScheduleConfig &scheduleConfig)
{
  return DOperationConfig::configureOperations(YES, std::move(configs), scheduleConfig);
}

DOperationConfig DConcurrentOperations(std::vector<DOperationConfig> &&configs)
{
  return DConcurrentOperations(std::move(configs), DScheduleConfig());
}

DOperationConfig DConcurrentOperations(std::vector<DOperationConfig> &&configs, const DScheduleConfig &scheduleConfig)
{
  return DOperationConfig::configureOperations(NO, // concurrent
                                               std::move(configs),
                                               scheduleConfig);
}

std::vector<DOperationConfig> DOperationsFromArray(NSArray<NSOperation *> *const operations)
{
  std::vector<DOperationConfig> result;
  result.reserve(operations.count);
  for (NSOperation *operation in operations) {
    result.emplace_back(operation);
  }
  return result;
}

NSOperationQueue *DOperationDefaultQueue(void)
{
  static NSOperationQueue *queue;
  static dispatch_once_t onceToken;
  dispatch_once(&onceToken, ^{
    queue = [NSOperationQueue new];
    queue.name = @"Utils.NSOperationQueue+DAdditions.DefaultQueue";
    queue.maxConcurrentOperationCount = NSOperationQueueDefaultMaxConcurrentOperationCount;
  });
  return queue;
}

#pragma mark - DOperationConfig

DOperationConfig::DOperationConfig(NSOperation *_Nullable operation, NSOperationQueue *_Nullable queue)
  : operation_(operation)
  , queue_(queue) { };

DOperationConfig DOperationConfig::configureOperations(const BOOL serial,
                                                       std::vector<DOperationConfig> &&configs,
                                                       const DScheduleConfig &scheduleConfig)
{
  const NSUInteger configCount = configs.size();
  const NSUInteger lastIdx = configCount - 1;

  // We have to build up the first/last operations for this set of operations as we process each
  // config in order to return it with this logical set of operations.
  NSMutableArray<NSOperation *> *const firstOperations = [NSMutableArray new];
  NSMutableArray<NSOperation *> *const lastOperations = [NSMutableArray new];

  // Each previous operation could be an array of operations or an array of one operation.
  NSArray<NSOperation *> *previousOperations = nil;
  NSMutableArray<NSOperation *> *const allPreviousOperations = [NSMutableArray new];

  for (NSUInteger idx = 0; idx < configCount; ++idx) {
    DOperationConfig &config = configs.at(idx);

    // We allow nil operations to be inserted so that the user can conditionally add inline,
    // so skip a config if there is nothing in it.
    if (config.empty()) {
      continue;
    }

    // Not all configs have a direct operation, some may be the result of a sub-schedule and
    // just have first/last operations defined, so there is no operation to directly configure
    // or schedule in that case, which is not a problem.
    if (NSOperation *const operation = config.operation_) {
      // If this has an eachFn defined, then call it on each operation.
      if (scheduleConfig.eachFn) {
        scheduleConfig.eachFn(operation);
      }
      // If an adapter operation, then provide it with the previous and next operation.
      if (auto *const adapterOperation = DESafeCastToClass(operation, DBaseAdapterOperation)) {
        if (serial) {
          const NSUInteger expectedPrevOpCount = adapterOperation.expectedPreviousOperationCount;
          if (expectedPrevOpCount != NSUIntegerMax && allPreviousOperations.count < expectedPrevOpCount) {
            DECReportMustFix(@"DAdapterOperation does not have enough previous operations.");
          } else {
            NSArray<NSOperation *> *const nextOperations = idx < lastIdx ? configs.at(idx + 1).firstOperations() : @[];
            const NSUInteger expectedNextOpCount = adapterOperation.expectedNextOperationCount;
            if (expectedNextOpCount != NSUIntegerMax && nextOperations.count < expectedNextOpCount) {
              DECReportMustFix(@"DAdapterOperation does not have enough next operations.");
            } else {
              // Assign previous operations
              if (expectedPrevOpCount == NSUIntegerMax) {
                // Adapter wants all of the directly previous operations.
                adapterOperation.previousOperations = previousOperations;
              } else if (expectedPrevOpCount) {
                // Set the last N previous operations as the previous operations on the adapter.
                adapterOperation.previousOperations = [allPreviousOperations
                  subarrayWithRange:NSMakeRange(allPreviousOperations.count - expectedPrevOpCount,
                                                expectedPrevOpCount)];
              } else {
                // No previous operations
                adapterOperation.previousOperations = @[];
              }
              // Assign next operations
              if (expectedNextOpCount == NSUIntegerMax) {
                // Adapter wants all of the directly next operations.
                adapterOperation.nextOperations = nextOperations;
              } else if (expectedNextOpCount) {
                // Set the first N next operations as the next operations on the adapter.
                adapterOperation.nextOperations =
                  [nextOperations subarrayWithRange:NSMakeRange(0, expectedNextOpCount)];
              } else {
                // No next operations
                adapterOperation.nextOperations = @[];
              }
            }
          }
        } else {
          DECReportMustFix(@"DAdapterOperation cannot be used with concurrent operations.");
        }
      }

      // If queue not already set on operation config, but set on the schedule config,
      // then set the one from the schedule on the operation.
      if (config.queue_ == nil && scheduleConfig.queue != nil) {
        config.queue_ = scheduleConfig.queue;
      }
    }

    // Make dependent on any previous operation(s) if serial.
    if (serial) {
      for (NSOperation *const previousOperation in previousOperations) {
        for (NSOperation *const operation in config.firstOperations()) {
          [operation addDependency:previousOperation];
        }
      }
    }

    // If this is concurrent, then all operations are first in this whole set.
    // If this is serial, then only the first operation is first in this whole set.
    if (!serial || idx == 0) {
      [firstOperations addObjectsFromArray:config.firstOperations()];
    }

    // If this is concurrent, then all operations are last in this whole set.
    // If this is serial, then only the last operation is last in this whole set.
    if (!serial || idx == lastIdx) {
      [lastOperations addObjectsFromArray:config.lastOperations()];
    }

    // Store the previous operations for this so we can use to setup dependencies for the next, if needed.
    // Also track all previous so that we can pass them to adapters, if needed.
    previousOperations = config.lastOperations();
    [allPreviousOperations addObjectsFromArray:previousOperations];
  }

  return {std::move(configs), [firstOperations copy], [lastOperations copy]};
}

bool DOperationConfig::empty(void) const
{
  return operation_ == nullptr && recursiveOperationConfigs_.empty();
}

NSArray<NSOperation *> *DOperationConfig::firstOperations(void) const
{
  return recursiveFirstOperations_ ?: (operation_ ? @[ operation_ ] : @[]);
}

NSArray<NSOperation *> *DOperationConfig::lastOperations(void) const
{
  return recursiveLastOperations_ ?: (operation_ ? @[ operation_ ] : @[]);
}

NS_ASSUME_NONNULL_END
