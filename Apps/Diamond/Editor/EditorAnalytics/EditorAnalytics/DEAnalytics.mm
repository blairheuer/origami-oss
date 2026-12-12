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

#import "DEAnalytics.h"

#import <QuartzCore/QuartzCore.h>

#import <DEReportObjC/DEReportObjC.h>
#import <Utils/NSDictionary+DAdditions.h>

#import "DEAnalyticsDestination.h"
#import "DEAnalyticsLogger.h"
#import "DEAnalyticsUser.h"


static NSString *const kDEAnalyticsEventOrigamiPackage = @"Origami External";

#define DEAnalyticsLoggingEnabled 0

#if DEAnalyticsLoggingEnabled
#define DEAnalyticsLog(...) NSLog(__VA_ARGS__)
#else
#define DEAnalyticsLog(...)
#endif

@interface DEAnalytics () <DEAnalyticsLogger>
@end

@implementation DEAnalytics {
  NSMutableSet<id<DEAnalyticsDestination>> *_destinations;
  dispatch_queue_t _queue;
}

+ (instancetype)sharedAnalytics
{
  static DEAnalytics *sharedAnalytics = nil;
  static dispatch_once_t onceToken;
  dispatch_once(&onceToken, ^{
    sharedAnalytics = [[self alloc] init];
    if (!sharedAnalytics) {
      return;
    }

    sharedAnalytics->_destinations = [NSMutableSet new];
    sharedAnalytics->_queue = dispatch_queue_create("com.facebook.Diamond.Analytics", DISPATCH_QUEUE_SERIAL);
    DEMarkQueue(sharedAnalytics->_queue);
  });
  return sharedAnalytics;
}

- (void)withDestinations:(void (^)(id<DEAnalyticsDestination> destination))block
{
  DEReportMustFixIfNotOnMarkedQueue(_queue);

  NSParameterAssert(block);

  for (id<DEAnalyticsDestination> destination in _destinations) {
    block(destination);
  }
}

- (void)registerDestination:(id<DEAnalyticsDestination>)destination
{
  DECReportMustFixIfNil(destination, @"Destination can't be nil!");
  if (!destination) {
    return;
  }

  auto __weak weakSelf = self;
  dispatch_async(_queue, ^{
    if (auto strongSelf = weakSelf) {
      DECReportMustFixIfNotOnMarkedQueue(strongSelf->_queue);

      DEAnalyticsLog(@"Added analytics destination %@", destination.name);
      // If logging is enabled then set ourselves as the logger on the destination
#if DEAnalyticsLoggingEnabled
      if ([destination respondsToSelector:@selector(setLogger:)]) {
        [destination setLogger:strongSelf];
      }
#endif
      [strongSelf->_destinations addObject:destination];
    }
  });
}

- (void)unregisterDestination:(id<DEAnalyticsDestination>)destination
{
  DECReportMustFixIfNil(destination, @"Destination can't be nil!");
  if (!destination) {
    return;
  }

  auto __weak weakSelf = self;
  dispatch_async(_queue, ^{
    if (auto strongSelf = weakSelf) {
      DECReportMustFixIfNotOnMarkedQueue(strongSelf->_queue);
      DEAnalyticsLog(@"Removed analytics destination %@", destination.name);
      [strongSelf->_destinations removeObject:destination];
    }
  });
}

- (void)trackEventWithName:(NSString *)event
{
  [self trackEventWithName:event module:nil userInfo:@{}];
}

- (void)trackEventWithName:(NSString *)event userInfo:(NSDictionary *)userInfo
{
  [self trackEventWithName:event module:nil userInfo:userInfo];
}

- (void)trackEventWithName:(NSString *)event module:(NSString *)module userInfo:(NSDictionary *)userInfo
{

  DECReportMustFixIfNot(event.length > 0, @"Can't send analytics event without a valid name");
  DECReportMustFixIfNil(userInfo, @"Our logging always requires a data object, even if it's empty");

  module = module ?: kDEAnalyticsEventOrigamiPackage;

  // Do the tracking on a low priority queue.
  dispatch_async(_queue, ^{
    if (![DEAnalyticsUser userIsValidForTrackingAnalytics]) {
      DEAnalyticsLog(@"Failed to get a valid identifier for tracking analytics");
      return;
    }

    NSDictionary *eventInfo = @ {
      @"userName" : [DEAnalyticsUser userName],
    };

    // Merge in user info if we have some
    if (userInfo.count > 0) {
      eventInfo = [eventInfo dictionaryByAddingDictionary:userInfo];
    }

    // Send through to the destinations
    [self withDestinations:^(id<DEAnalyticsDestination> destination) {
      DEAnalyticsLog(@"Logging event %@ to %@ with module %@ userInfo: %@", event, destination.name, module, eventInfo);
      [destination trackEventWithName:event module:module info:eventInfo];
    }];
  });
}

#pragma mark - DEAnalyticsLogger

- (void)destination:(id<DEAnalyticsDestination>)destination log:(NSString *)format, ...
{
  NSString *message = [NSString stringWithFormat:@"%@: %@", [destination name], format];
  va_list args;
  va_start(args, format);
  NSLogv(message, args);
  va_end(args);
}

@end
