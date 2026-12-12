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

#import <ComponentLibraryPipeline/DEComponentLibraryPipeline.h>

@class DEComponentLibraryOperation;

NS_ASSUME_NONNULL_BEGIN

/**
 * @abstract Allows us to mutate properties on the pipeline
 *
 * @discussion The pipeline has  readonly properties, such as @c pipelineOperations
 * This should only be writable from classes that are of type @c DEComponentLibraryPipeline (or subclasses)
 */
@interface DEComponentLibraryPipeline ()

@property (nonatomic, readwrite, strong) NSArray<DEComponentLibraryOperation *> *pipelineOperations;

@end

NS_ASSUME_NONNULL_END
