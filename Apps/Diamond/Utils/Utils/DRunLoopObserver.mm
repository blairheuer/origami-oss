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

#import "DRunLoopObserver.h"

#import <vector>

#import <folly/container/F14Map.h>

#import "NSArray+DAdditions.h"

using DRunLoopEventMap = folly::F14FastMap<DRunLoopEvent, CFRunLoopActivity>;

namespace runloop {
class Events {
public:
  /**
     We map to CFRunLoopActivity, simply add a new mapping here to support other activities.
     We don't need to map DRunLoopEventAll, it just asks as a proxy for all OTHER events.

     @return An Events helper class to get information about run loop events
     */
  Events()
    : eventMap_({
        {DRunLoopEventEntered, kCFRunLoopEntry},
        {DRunLoopEventExited, kCFRunLoopExit},
      })
  {
    // Build up a cache of all keys
    allEvents_.reserve(eventMap_.size());
    for (const auto &p : eventMap_) {
      allEvents_.push_back(p.first);
    }
  }

  const std::vector<DRunLoopEvent> allEventsToProcessForEvent(const DRunLoopEvent event) const
  {
    if (event == DRunLoopEventAll) {
      return allEvents_;
    }
    return {event};
  }

  const CFRunLoopActivity activityForEvent(const DRunLoopEvent event) const
  {
    const auto &it = eventMap_.find(event);
    if (it == eventMap_.end()) {
      NSCAssert(false, @"Failed to find a mapping for DRunLoopEvent %lu", (unsigned long)event);
    }
    return it->second;
  }

private:
  DRunLoopEventMap eventMap_;
  std::vector<DRunLoopEvent> allEvents_;
};
}

#pragma mark - Helper Class For Observer Entries

@interface DRunLoopObserverEntry : NSObject
@property (nonatomic, copy) DRunLoopCallback blockCallback;
@property (nonatomic, assign) SEL callback;
@property (nonatomic, weak) id target;

- (void)invoke;

@end

@implementation DRunLoopObserverEntry

- (void)invoke
{
  if (_blockCallback) {
    _blockCallback();
    return;
  }

  NSInvocation *inv = [NSInvocation invocationWithMethodSignature:[_target methodSignatureForSelector:_callback]];
  inv.selector = _callback;
  [inv invokeWithTarget:_target];
}

@end

#pragma mark - DRunLoopObserver

@implementation DRunLoopObserver {
  // This won't include DRunLoopEventAll, and instead will add for all other events
  folly::F14FastMap<DRunLoopEvent, NSMutableArray<DRunLoopObserverEntry *> *> _observers;
  folly::F14FastMap<DRunLoopEvent, CFRunLoopObserverRef> _observerHandlersByEvent;
  runloop::Events _events;
}

- (instancetype)init
{
  self = [super init];
  if (!self) {
    return nil;
  }

  _events = runloop::Events();

  // Prepare for observers
  auto __weak weakSelf = self;
  for (const auto event : _events.allEventsToProcessForEvent(DRunLoopEventAll)) {
    _observers[event] = [NSMutableArray array];

    const auto callback = ^(CFRunLoopObserverRef observer, CFRunLoopActivity activity) {
      // Capture event in the block here but use weakSelf
      [weakSelf _handleRunLoopEvent:event];
    };

    // Create a CFObserver handler so we can add/remove observers later on,
    CFRunLoopObserverRef observerHandler =
      CFRunLoopObserverCreateWithHandler(kCFAllocatorDefault, _events.activityForEvent(event), true, 0, callback);
    _observerHandlersByEvent[event] = observerHandler;
  }

  return self;
}

- (void)dealloc
{
  // Be sure to clean up our observers
  _observers.clear();

  // Call this so we can stop observing
  for (const auto &e : _events.allEventsToProcessForEvent(DRunLoopEventAll)) {
    [self _observersUpdatedForRunLoopEvent:e];

    // Invalidate the observer handler here too
    const auto &observer = _observerHandlersByEvent[e];
    if (CFRunLoopObserverIsValid(observer)) {
      CFRunLoopObserverInvalidate(observer);
    }
  }
}

- (void)addObserver:(id)observer runLoopEvent:(DRunLoopEvent)event callback:(SEL)callback
{
  DRunLoopObserverEntry *entry = [DRunLoopObserverEntry new];
  entry.target = observer;
  entry.callback = callback;

  for (const auto e : _events.allEventsToProcessForEvent(event)) {
    [_observers[e] addObject:entry];
    [self _observersUpdatedForRunLoopEvent:e];
  }
}

- (void)addObserverWithBlock:(id)observer runLoopEvent:(DRunLoopEvent)event callback:(DRunLoopCallback)callbackBlock
{
  DRunLoopObserverEntry *entry = [DRunLoopObserverEntry new];
  entry.target = observer;
  entry.blockCallback = callbackBlock;

  for (const auto e : _events.allEventsToProcessForEvent(event)) {
    [_observers[e] addObject:entry];
    [self _observersUpdatedForRunLoopEvent:e];
  }
}

- (void)removeObserver:(id)observer
{
  [self removeObserver:observer runLoopEvent:DRunLoopEventAll];
}

- (void)removeObserver:(id)observer runLoopEvent:(DRunLoopEvent)event
{
  for (const auto e : _events.allEventsToProcessForEvent(event)) {
    _observers[e] = [[_observers[e] map:^id(DRunLoopObserverEntry *obj) {
      return (obj.target == observer) ? nil : obj; // Filter this out if target == obj
    }] mutableCopy];
    [self _observersUpdatedForRunLoopEvent:e];
  }
}

#pragma mark - Helpers

- (void)_observersUpdatedForRunLoopEvent:(DRunLoopEvent)event
{
  const auto mainRunLoop = CFRunLoopGetMain();
  const auto &observerHandler = _observerHandlersByEvent[event];
  BOOL isObserving = CFRunLoopContainsObserver(mainRunLoop, observerHandler, kCFRunLoopCommonModes);
  BOOL hasObservers = _observers[event].count > 0;

  // Here we need to work out if we should or should not be observing a specific run loop event (based on observer count)
  if (!isObserving && hasObservers) {
    // Start observing
    CFRunLoopAddObserver(mainRunLoop, observerHandler, kCFRunLoopCommonModes);
  } else if (isObserving && !hasObservers) {
    CFRunLoopRemoveObserver(mainRunLoop, observerHandler, kCFRunLoopCommonModes);
  }
}

#pragma mark - Run Loop Events

- (void)_handleRunLoopEvent:(DRunLoopEvent)event
{
  // Notify observers
  for (DRunLoopObserverEntry *observer : _observers[event]) {
    [observer invoke];
  }
}

+ (void)performOnNextRunloop:(void (^)(void))block
{
  auto main = CFRunLoopGetMain();
  CFRunLoopPerformBlock(main, (CFStringRef)NSRunLoopCommonModes, block);
  CFRunLoopWakeUp(main);
}

@end
