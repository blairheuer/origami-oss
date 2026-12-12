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

#import "DECascadingGlobalVariableState.h"

#import <DEReportObjC/DEReportObjC.h>
#import <Model/DEContainerGlobalVariableState.h>
#import <Model/DEGlobalBroadcasterToReceiversState.h>
#import <ModelSupport/DEModelHash.h>

NS_ASSUME_NONNULL_BEGIN

@implementation DECascadingGlobalVariableState

- (instancetype)initWithContainerGlobalVariableStates:
                  (NSDictionary<NSString *, DEContainerGlobalVariableState *> *)containerGlobalVariableStates
                    globalBroadcasterToReceiversState:
                      (DEGlobalBroadcasterToReceiversState *)globalBroadcasterToReceiversState
{
  DEReportMustFixIfNil(containerGlobalVariableStates, @"Expected `containerGlobalVariableStates` to be non-nil");
  DEReportMustFixIfNil(globalBroadcasterToReceiversState,
                       @"Expected `globalBroadcasterToReceiversState` to be non-nil");
  self = [super init];
  if (self) {
    _containerGlobalVariableStates = [containerGlobalVariableStates copy];
    _globalBroadcasterToReceiversState = [globalBroadcasterToReceiversState copy];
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
  if (![object isKindOfClass:[DECascadingGlobalVariableState class]]) {
    return NO;
  }
  DECascadingGlobalVariableState *other = object;
  return DEModelObjectsEqual(_containerGlobalVariableStates, other->_containerGlobalVariableStates) &&
    DEModelObjectsEqual(_globalBroadcasterToReceiversState, other->_globalBroadcasterToReceiversState);
}

- (NSUInteger)hash
{
  NSUInteger hash = DEModelHashCombine(0, _containerGlobalVariableStates.hash);
  return DEModelHashCombine(hash, _globalBroadcasterToReceiversState.hash);
}

- (NSString *)description
{
  return [NSString
    stringWithFormat:@"%@ - \n\t containerGlobalVariableStates: %@; \n\t globalBroadcasterToReceiversState: %@; \n",
                     [super description],
                     _containerGlobalVariableStates,
                     _globalBroadcasterToReceiversState];
}

@end

NS_ASSUME_NONNULL_END
