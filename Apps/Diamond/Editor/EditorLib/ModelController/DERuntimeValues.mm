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

#import "DERuntimeValues.h"

NS_ASSUME_NONNULL_BEGIN

@implementation DERuntimeValues

- (instancetype)initWithFrameNumber:(int64_t)frameNumber
                         portValues:(NSDictionary<NSNumber *, DEValue *> *)portValues
                     fullLoopValues:(NSDictionary<NSNumber *, NSArray<DEValue *> *> *)fullLoopValues
                      loopedPortIDs:(NSSet<NSNumber *> *)loopedPortIDs
                    patchLoopCounts:(NSDictionary<NSNumber *, NSNumber *> *)patchLoopCounts
                    layerLoopCounts:(NSDictionary<NSNumber *, NSNumber *> *)layerLoopCounts
                       errorPatches:(NSSet<NSNumber *> *)errorPatches
{
  self = [super init];
  if (self) {
    _frameNumber = frameNumber;
    _portValues = [portValues copy];
    _fullLoopValues = [fullLoopValues copy];
    _loopedPortIDs = [loopedPortIDs copy];
    _patchLoopCounts = [patchLoopCounts copy];
    _layerLoopCounts = [layerLoopCounts copy];
    _errorPatches = [errorPatches copy];
  }
  return self;
}

@end

NS_ASSUME_NONNULL_END
