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

#import <AppKit/AppKit.h>

NS_ASSUME_NONNULL_BEGIN

@protocol DEProgressControllerDelegate;

@interface DEProgressController : NSObject

@property (nullable, nonatomic, readwrite, weak) id<DEProgressControllerDelegate> delegate;
@property (nullable, nonatomic, readwrite, weak) NSWindow *parentWindow;

// Hacky way to tell the progress controller that we expect multiple progresses to 100%, so it
// will scale them down and leave the window up until it has received the expected number.
@property (nonatomic, readwrite, assign) NSUInteger expectedProgressCount;

/**
 * @abstract Updates the progress bar.
 *
 * @discussion Presents a modal view with a progress bar, message text and a cancel button.
 * Every time @c updateProgress:withMessage is called, the progress bar animates from the previous
 * value to the new value, and the message is updated.
 *
 * @param progress The float value that must be between 0.0 and 1.0, and is used to set the UI for the progress bar.
 * @param message The message that will be displayed below the progress bar in the view.
 * Pass nil to mark one expected progress as done; the view hides once all expected progresses are done.
 *
 * @note This MUST be called on the main thread, as it performs UI changes.
 * @note This is expected to be called multiple times with different @c progress values, but this MUST be called with an initial value of @c 0.0 to get the view started.
 */
- (void)updateProgress:(CGFloat)progress withMessage:(nullable NSString *)message;

/**
 * @abstract Hides the modal progress view.
 *
 * @discussion When your task(s) are completed, you probably want to dismiss the
 * progress view. This does that and resets the progress view to an initial state.
 *
 * @note This MUST be called on the main thread, as it performs UI changes.
 */
- (void)hideProgress;

@end

@protocol DEProgressControllerDelegate <NSObject>

/**
 * @abstract Notifies when cancel button is pressed.
 *
 * @discussion The progress view has a cancel button below the progress bar.
 * When it is pressed, this delegate is called, and the progress view is automatically dismissed.
 * The progress view is also reset to an initial state.
 * Use this to cancel all of your currently-running tasks, if applicable or desired.
 */
- (void)progressControllerShouldCancel:(DEProgressController *)controller;

@end

NS_ASSUME_NONNULL_END
