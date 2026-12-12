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

#import <Cocoa/Cocoa.h>
#import <Utils/DDefines.h>

NS_ASSUME_NONNULL_BEGIN

@class DEComponentLibraryPublisherProgressModel;
@class DEDocument;
@class DEModelController;

/**
 * @abstract Publishes the component library
 *
 * @discussion The final action of the Component Library Publishing flow.
 * Publishes the Component Library locally or uploads it the Store depending on
 * the user-entered details from the wizard.
 * Use the @c publishWithProgressOnMainQueue:completionOnMainQueue: to begin the publish.
 */
@interface DEComponentLibraryPublisher : NSObject

D_INIT_AND_NEW_UNAVAILABLE

- (instancetype)initWithDocument:(DEDocument *)document
                 modelController:(DEModelController *)modelController NS_DESIGNATED_INITIALIZER;

/**
 * @abstract Performs the publish
 *
 * @abstract Asynchronously performs the operations to publish the library locally
 * or to the store.
 * Utilizes several pipelines to handle the operations in sequential order. That order is:
 * 1. Create an @c .origami-system file at some location on disk.
 * 2. Perform graphQL mutations and file uploads to send library details. (library name, author, description, icon image, etc.)
 * 3. Perform graphQL mutations and file uploads for version information. This uploads the @c .origami-system file from operation number 1 along with the maker file.
 *
 * @param progressBlock Notifies the caller about the current progress of the publish on the main thread. Use this to present a loading indicator.
 * @param completion Notifies the caller that the publish has completed, whether successfully or not, on the main thread. Use this to dismiss any sort of loading indicators, present error alerts, etc.
 */
- (void)publishWithProgressOnMainQueue:
          (nullable void (^)(DEComponentLibraryPublisherProgressModel *progress))progressBlock
                 completionOnMainQueue:(nullable void (^)(NSError *_Nullable error))completion;

/**
 * @abstract Cancels the publish process
 *
 * @discussion Attempts to cancel the currently-running publishing process.
 * The publishing process involves nearly a dozen asynchronous operations that may be run
 * sequentially or concurrently.
 * So, calling this may only cancel some operations that have not been executed yet.
 * Those that are currently executing when this is called may complete most, if not all of their scheduled tasks. Simply due to the fact
 * some are executing upload tasks, graphQL mutations, etc.
 *
 * @note This does NOT perform any cleanup of the previously completed operations.
 * @note This does NOT perform any cleanup of currently-executing operations.
 * @note This does NOT call any completion block.
 */
- (void)cancel;

/**
 * @abstract Re-attempts the publish
 *
 * @discussion Re-attempts to publish the component library
 * using the the same @c DEModelController instance that was passed into the initializer.
 * More specifically, the @c DEComponentPublishingSystemInfoModel is what is used
 * to publish again.
 *
 * @note This calls the same completion block and progress block from the @c publishWithProgressOnMainQueue:completionOnMainQueue function.
 */
- (void)retry;

@end

NS_ASSUME_NONNULL_END
