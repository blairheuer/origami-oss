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

#import "DEEngineValueObserverContext.h"

#import <Model/DEPatchIndexPathModel.h>
#import <ModelSupport/DEModelHash.h>

NS_ASSUME_NONNULL_BEGIN

@implementation DEEngineValueObserverContext

- (instancetype)initWithFullLoopPorts:(NSSet<NSNumber *> *)fullLoopPorts
                            loopIndex:(NSUInteger)loopIndex
                         instancePath:(nullable DEPatchIndexPathModel *)instancePath
                          evaluatorID:(DEIdentifier)evaluatorID
                          containerID:(DEIdentifier)containerID
{
  self = [super init];
  if (self) {
    _fullLoopPorts = [fullLoopPorts copy];
    _loopIndex = loopIndex;
    _instancePath = [instancePath copy];
    _evaluatorID = evaluatorID;
    _containerID = containerID;
  }
  return self;
}

- (id)copyWithZone:(nullable NSZone *)zone
{
  return self;
}

- (BOOL)isEqual:(id)object
{
  if (self == object) {
    return YES;
  }
  if (![object isKindOfClass:[DEEngineValueObserverContext class]]) {
    return NO;
  }
  DEEngineValueObserverContext *other = object;
  return DEModelObjectsEqual(_fullLoopPorts, other->_fullLoopPorts) && _loopIndex == other->_loopIndex &&
    DEModelObjectsEqual(_instancePath, other->_instancePath) && _evaluatorID == other->_evaluatorID &&
    _containerID == other->_containerID;
}

- (NSUInteger)hash
{
  NSUInteger hash = DEModelHashCombine(0, _fullLoopPorts.hash);
  hash = DEModelHashCombine(hash, _loopIndex);
  hash = DEModelHashCombine(hash, _instancePath.hash);
  hash = DEModelHashCombine(hash, DEModelHashUInt64(_evaluatorID));
  return DEModelHashCombine(hash, DEModelHashUInt64(_containerID));
}

- (NSString *)description
{
  return [NSString
    stringWithFormat:
      @"%@ - \n\t fullLoopPorts: %@; \n\t loopIndex: %tu; \n\t instancePath: %@; \n\t evaluatorID: %llu; \n\t containerID: %llu; \n",
      [super description],
      _fullLoopPorts,
      _loopIndex,
      _instancePath,
      (unsigned long long)_evaluatorID,
      (unsigned long long)_containerID];
}

@end

NS_ASSUME_NONNULL_END
