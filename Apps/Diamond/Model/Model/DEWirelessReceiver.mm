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

#import "DEWirelessReceiver.h"

#import <DEReportObjC/DEReportObjC.h>
#import <Model/DETypeInfo.h>
#import <ModelSupport/DEModelHash.h>

NS_ASSUME_NONNULL_BEGIN

@implementation DEWirelessReceiver

- (instancetype)initWithReceiverName:(NSString *)receiverName
                    receiverTypeInfo:(DETypeInfo *)receiverTypeInfo
                     receiverPatchID:(DEIdentifier)receiverPatchID
                      receiverPortID:(DEIdentifier)receiverPortID
                           container:(NSString *)container
{
  DEReportMustFixIfNil(receiverName, @"Expected `receiverName` to be non-nil");
  DEReportMustFixIfNil(receiverTypeInfo, @"Expected `receiverTypeInfo` to be non-nil");
  DEReportMustFixIfNil(container, @"Expected `container` to be non-nil");
  self = [super init];
  if (self) {
    _receiverName = [receiverName copy];
    _receiverTypeInfo = [receiverTypeInfo copy];
    _receiverPatchID = receiverPatchID;
    _receiverPortID = receiverPortID;
    _container = [container copy];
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
  if (![object isKindOfClass:[DEWirelessReceiver class]]) {
    return NO;
  }
  DEWirelessReceiver *other = object;
  return DEModelObjectsEqual(_receiverName, other->_receiverName) &&
    DEModelObjectsEqual(_receiverTypeInfo, other->_receiverTypeInfo) && _receiverPatchID == other->_receiverPatchID &&
    _receiverPortID == other->_receiverPortID && DEModelObjectsEqual(_container, other->_container);
}

- (NSUInteger)hash
{
  NSUInteger hash = DEModelHashCombine(0, _receiverName.hash);
  hash = DEModelHashCombine(hash, _receiverTypeInfo.hash);
  hash = DEModelHashCombine(hash, DEModelHashUInt64(_receiverPatchID));
  hash = DEModelHashCombine(hash, DEModelHashUInt64(_receiverPortID));
  return DEModelHashCombine(hash, _container.hash);
}

- (NSString *)description
{
  return [NSString
    stringWithFormat:
      @"%@ - \n\t receiverName: %@; \n\t receiverTypeInfo: %@; \n\t receiverPatchID: %llu; \n\t receiverPortID: %llu; \n\t container: %@; \n",
      [super description],
      _receiverName,
      _receiverTypeInfo,
      static_cast<unsigned long long>(_receiverPatchID),
      static_cast<unsigned long long>(_receiverPortID),
      _container];
}

@end

NS_ASSUME_NONNULL_END
