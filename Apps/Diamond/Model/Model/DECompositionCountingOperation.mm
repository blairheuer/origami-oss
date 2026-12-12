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

#import "DECompositionCountingOperation.h"

#import <DEReportObjC/DEReportObjC.h>

NS_ASSUME_NONNULL_BEGIN

@implementation DECompositionCountingOperation {
  DEInstanceCountBlock _countingBlock;
  NSInteger _resultCount;
}

- (instancetype)initWithOptions:(DETraverseContainerOptions)options countingBlock:(DEInstanceCountBlock)countingBlock
{
  DEReportMustFixIfNil(countingBlock, @"Expected `countingBlock` to be non-nil");
  if ((self = [super init])) {
    _options = options;
    _countingBlock = [countingBlock copy];
    _resultCount = 0;
  }

  return self;
}

+ (instancetype)operationWithTraverseOptions:(DETraverseContainerOptions)options
                               countingBlock:(DEInstanceCountBlock)countingBlock
{
  return [[self alloc] initWithOptions:options countingBlock:countingBlock];
}

- (void)evaluateInstance:(DEPatchInstance *)instance
             onContainer:(DEPatchContainer *)container
     withPortValueReader:(id<DEPortValueReader>)portReader
{
  _resultCount += _countingBlock(container, instance, portReader);
}

- (NSInteger)result
{
  return _resultCount;
}

@end

NS_ASSUME_NONNULL_END
