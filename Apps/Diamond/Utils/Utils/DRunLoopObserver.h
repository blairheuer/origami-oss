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

#import <Foundation/Foundation.h>

NS_ASSUME_NONNULL_BEGIN

/**
 Defines the various run loop events we can observe.

 - DRunLoopEventAll: Simple way to subscribe to all supported run loop events
 - DRunLoopEventEntered: This means a callback will be called at the start of a run loop tick
 - DRunLoopEventExited: This means a callback will be called right before the run loop finishes its latest tick
 */
typedef NS_ENUM(NSUInteger, DRunLoopEvent) {
  DRunLoopEventAll,
  DRunLoopEventEntered,
  DRunLoopEventExited,
};

/**
 The block syntax for block based callbacks, simple void Fn
 */
typedef void (^DRunLoopCallback)(void);

/**
 This class wraps the run loop and makes it easy to add observers for run loop callbacks
 */
@interface DRunLoopObserver : NSObject

#pragma mark - Adding Observers

/**
 Adds an observer to get a callback for the specified run loop event.
 Callback will be called on the main thread

 @param observer The observer. This will be held weakly
 @param event The run loop event to subscribe to
 @param callback The callback selector to be called when the run loop event is triggered. This takes no args (e.g. - (void)handleRunLoopEvent {})
 */
- (void)addObserver:(id)observer runLoopEvent:(DRunLoopEvent)event callback:(SEL)callback;

/**
 Adds an observer to get a block based callback for the specified run loop event.
 The callback block will be called on the main thread

 @param observer The observer. This will be held weakly
 @param event The run loop event to subscribe to
 @param callbackBlock The block to be called whenever the run loop event is triggered
 */
- (void)addObserverWithBlock:(id)observer runLoopEvent:(DRunLoopEvent)event callback:(DRunLoopCallback)callbackBlock;

#pragma mark - Removing Observers

/**
 Removes an observer from receiving run loop events. This will remove the observer from all run loop events

 @param observer The observer to remove
 */
- (void)removeObserver:(id)observer;

/**
 Removes the observer from a particular run loop event. Passing DRunLoopEventAll here is the same as just calling -removeObserver:

 @param observer The observer to remove
 @param event The run loop event to remove the observer from
 */
- (void)removeObserver:(id)observer runLoopEvent:(DRunLoopEvent)event;

/**
 Schedules a block to run on the main thread on the next runloop.

 This is more reliably than using dispatch_async on the main queue because that queue won't get serviced during an interactive drag
 that is running slower than 60fps.
 */
+ (void)performOnNextRunloop:(void (^)(void))block;

@end

NS_ASSUME_NONNULL_END
