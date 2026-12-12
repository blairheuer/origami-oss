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

@class DEComponentLibraryOperation;

NS_ASSUME_NONNULL_BEGIN

@protocol DEComponentLibraryOperationDelegate <NSObject>

- (void)operationDidBeginExecuting:(DEComponentLibraryOperation *)operation;
- (void)operation:(DEComponentLibraryOperation *)operation didFinishWithError:(nullable NSError *)error;

@end

/**
 Provides logic to perform an individual operation for the component store.
 Users of this API should subclass \c DEComponentLibraryOperation

 Each operation is meant to be self contained, but can define an optional output.
 This output can then be used to bridge other operations together by passing along the value from @c readOutput.
 */
@interface DEComponentLibraryOperation<OutputType> : NSOperation

/**
 Call this to get the optional output model from this operation
 */
- (nullable OutputType)readOutput;

// Allow subclasses to write these (readonly in NSOperation)
@property (readwrite, getter=isExecuting) BOOL executing;
@property (readwrite, getter=isFinished) BOOL finished;

@property (nullable, nonatomic, weak) id<DEComponentLibraryOperationDelegate> delegate;

@end

NS_ASSUME_NONNULL_END
