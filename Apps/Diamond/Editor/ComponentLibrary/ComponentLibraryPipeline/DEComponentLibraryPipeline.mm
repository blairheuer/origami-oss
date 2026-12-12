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

#import "DEComponentLibraryPipeline.h"

#import <ComponentLibraryPipeline/DEComponentLibraryPipeline+Mutations.h>

@implementation DEComponentLibraryPipeline

- (nullable DEComponentLibraryOperation *)lastOperation
{
  return [self.pipelineOperations lastObject];
}

- (__kindof id)readOutput
{
  return nil;
}

- (BOOL)allOperationsHaveFinished
{
  for (DEComponentLibraryOperation *const operation in self.pipelineOperations) {
    if (operation.isFinished == NO && operation.isCancelled == NO) {
      // Found at least operation that is neither finished or cancelled.
      // Meaning it is currently executing or will begin executing at some point.
      // Return early, all operations must be finished, to satisfy the condition.
      return NO;
    }
  }
  return YES;
}

@end
