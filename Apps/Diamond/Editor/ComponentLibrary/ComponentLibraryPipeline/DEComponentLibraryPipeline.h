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

#import <ComponentLibraryPipeline/DEComponentLibraryOperation.h>

NS_ASSUME_NONNULL_BEGIN

/**
 An operation pipeline encapsulates one or many operations that are needed to complete a component store action.
 E.g. A pipeline may be created for "creating a new component store" which actually involves:
   - An operation to perform a GraphQL mutation to create the component library ent
   - An upload file operation to upload the component library banner
   - An upload file operation to upload the component library icon
 Pipelines can reuse operations, but they will often have to define additional operations to forward or manipulate
 data in between the various operations of a pipeline.
 Pipelines don't run by themselves, they are an input to the \c DEComponentLibraryPipelineQueue
 */
@interface DEComponentLibraryPipeline : NSObject

#pragma mark - Operation Setup

/**
 * @abstract Operations for the pipeline
 *
 * @discussion As noted in the summary, the pipeline sets up the operations,
 * which will be run in the @c DEComponentLibraryPipelineQueue
 * This is readonly by the queue, but is configured individually by each pipeline.
 */
@property (nonatomic, readonly, strong) NSArray<DEComponentLibraryOperation *> *pipelineOperations;

- (nullable DEComponentLibraryOperation *)lastOperation;

/**
 Pipelines can provide a final output object. The queue delegate can read this when the pipeline completes
 */
- (nullable __kindof id)readOutput;

/**
 * @abstract Determines if all operations have finished
 *
 * Looks through all of operations in the @c pipelineOperations array and checks their @c finished property  to determine
 * if all of them have been completed.
 * If even one operation is unfinished, this will return NO. Otherwise, this returns YES.
 * As a subclass of @c NSOperation , each @c DEComponentLibraryOperation should set this property to YES at the conclusion
 * of their tasks. Regardless of whether it was successful or not, or even if they're asynchronous.
 */
- (BOOL)allOperationsHaveFinished;

@end

NS_ASSUME_NONNULL_END
