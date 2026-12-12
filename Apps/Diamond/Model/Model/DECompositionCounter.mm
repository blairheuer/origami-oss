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

#import "DECompositionCounter.h"

#import <Model/DEComposition.h>
#import <Model/DECompositionCountingOperation.h>
#import <Model/DETraverseContainerOptions.h>
#import <Model/DIdentifierMutableDictionary.h>

NS_ASSUME_NONNULL_BEGIN

@implementation DECompositionCounter {
  DEComposition *_composition;
  id<DEPortValueReader> _portValueReader;
  DIdentifierMutableDictionary<NSMutableArray<DECompositionCountingOperation *> *> *_operations;
}

- (instancetype)initWithComposition:(DEComposition *)composition portValues:(id<DEPortValueReader>)reader
{
  if ((self = [super init])) {
    _composition = [composition copy];
    _portValueReader = reader;
    _operations = [DIdentifierMutableDictionary new];
  }

  return self;
}

+ (DECompositionCounter *)counterForComposition:(DEComposition *)composition
                                 withPortValues:(id<DEPortValueReader>)reader
{
  return [[self alloc] initWithComposition:composition portValues:reader];
}

- (void)addOperation:(DECompositionCountingOperation *)operation
{
  NSMutableArray<DECompositionCountingOperation *> *v = _operations[operation.options];
  if (!v) {
    v = [NSMutableArray array];
    _operations[operation.options] = v;
  }

  [v addObject:operation];
}

- (void)collectResults
{
  auto operations = _operations.immutableCopy;

  // Get all operations grouped by the which containers are needed to be traversed.
  // Traverse all the instances in composition and call all operations on each one of them
  [operations enumerateObjects:^(DEIdentifier option,
                                 NSMutableArray<DECompositionCountingOperation *> *_Nonnull object,
                                 BOOL *_Nonnull stop) {
    [self->_composition traverseAllInstances:static_cast<DETraverseContainerOptions>(option)
                               traverseBlock:^(DEPatchContainer *_Nonnull container,
                                               DEPatchInstance *_Nonnull instance,
                                               DEContainerType containerType) {
                                 for (DECompositionCountingOperation *operation in object) {
                                   [operation evaluateInstance:instance
                                                   onContainer:container
                                           withPortValueReader:self->_portValueReader];
                                 }
                               }];
  }];
}

@end

NS_ASSUME_NONNULL_END
