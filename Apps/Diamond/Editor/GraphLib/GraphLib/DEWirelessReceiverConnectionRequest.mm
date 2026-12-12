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

#import "DEWirelessReceiverConnectionRequest.h"

#import <DEReportObjC/DEReportObjC.h>
#import <ModelSupport/DEModelHash.h>

typedef NS_ENUM(NSUInteger, DEWirelessReceiverConnectionRequestSubtype) {
  DEWirelessReceiverConnectionRequestSubtypeLocalBroadcaster,
  DEWirelessReceiverConnectionRequestSubtypeGlobalBroadcaster,
  DEWirelessReceiverConnectionRequestSubtypeNone,
};

NS_ASSUME_NONNULL_BEGIN

@interface DEWirelessReceiverConnectionRequest ()
- (instancetype)initWithSubtype:(DEWirelessReceiverConnectionRequestSubtype)subtype;
@end

@implementation DEWirelessReceiverConnectionRequest {
  DEWirelessReceiverConnectionRequestSubtype _subtype;
  DEIdentifier _localBroadcaster_broadcasterPatchIdentifier;
  NSString *_globalBroadcaster_broadcasterPatchName;
  DETypeInfo *_globalBroadcaster_broadcasterPatchTypeInfo;
  NSString *_none_noBroadcasterName;
}

+ (instancetype)globalBroadcasterWithBroadcasterPatchName:(NSString *)broadcasterPatchName
                                 broadcasterPatchTypeInfo:(DETypeInfo *)broadcasterPatchTypeInfo
{
  DEReportMustFixIfNil(broadcasterPatchName, @"Expected `broadcasterPatchName` to be non-nil");
  DEReportMustFixIfNil(broadcasterPatchTypeInfo, @"Expected `broadcasterPatchTypeInfo` to be non-nil");
  DEWirelessReceiverConnectionRequest *object =
    [[self alloc] initWithSubtype:DEWirelessReceiverConnectionRequestSubtypeGlobalBroadcaster];
  object->_globalBroadcaster_broadcasterPatchName = broadcasterPatchName;
  object->_globalBroadcaster_broadcasterPatchTypeInfo = broadcasterPatchTypeInfo;
  return object;
}

+ (instancetype)localBroadcasterWithBroadcasterPatchIdentifier:(DEIdentifier)broadcasterPatchIdentifier
{
  DEWirelessReceiverConnectionRequest *object =
    [[self alloc] initWithSubtype:DEWirelessReceiverConnectionRequestSubtypeLocalBroadcaster];
  object->_localBroadcaster_broadcasterPatchIdentifier = broadcasterPatchIdentifier;
  return object;
}

+ (instancetype)noneWithNoBroadcasterName:(NSString *)noBroadcasterName
{
  DEReportMustFixIfNil(noBroadcasterName, @"Expected `noBroadcasterName` to be non-nil");
  DEWirelessReceiverConnectionRequest *object =
    [[self alloc] initWithSubtype:DEWirelessReceiverConnectionRequestSubtypeNone];
  object->_none_noBroadcasterName = noBroadcasterName;
  return object;
}

- (instancetype)initWithSubtype:(DEWirelessReceiverConnectionRequestSubtype)subtype
{
  self = [super init];
  if (self) {
    _subtype = subtype;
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
  if (![object isKindOfClass:[DEWirelessReceiverConnectionRequest class]]) {
    return NO;
  }
  DEWirelessReceiverConnectionRequest *other = object;
  if (_subtype != other->_subtype) {
    return NO;
  }
  switch (_subtype) {
    case DEWirelessReceiverConnectionRequestSubtypeLocalBroadcaster:
      return _localBroadcaster_broadcasterPatchIdentifier == other->_localBroadcaster_broadcasterPatchIdentifier;
    case DEWirelessReceiverConnectionRequestSubtypeGlobalBroadcaster:
      return DEModelObjectsEqual(_globalBroadcaster_broadcasterPatchName,
                                 other->_globalBroadcaster_broadcasterPatchName) &&
        DEModelObjectsEqual(_globalBroadcaster_broadcasterPatchTypeInfo,
                            other->_globalBroadcaster_broadcasterPatchTypeInfo);
    case DEWirelessReceiverConnectionRequestSubtypeNone:
      return DEModelObjectsEqual(_none_noBroadcasterName, other->_none_noBroadcasterName);
    default:
      DEReportMustFix(@"Unknown DEWirelessReceiverConnectionRequest subtype: %tu", static_cast<NSUInteger>(_subtype));
      return NO;
  }
}

- (NSUInteger)hash
{
  NSUInteger hash = DEModelHashCombine(0, static_cast<NSUInteger>(_subtype));
  switch (_subtype) {
    case DEWirelessReceiverConnectionRequestSubtypeLocalBroadcaster:
      return DEModelHashCombine(hash, DEModelHashUInt64(_localBroadcaster_broadcasterPatchIdentifier));
    case DEWirelessReceiverConnectionRequestSubtypeGlobalBroadcaster:
      hash = DEModelHashCombine(hash, _globalBroadcaster_broadcasterPatchName.hash);
      return DEModelHashCombine(hash, _globalBroadcaster_broadcasterPatchTypeInfo.hash);
    case DEWirelessReceiverConnectionRequestSubtypeNone:
      return DEModelHashCombine(hash, _none_noBroadcasterName.hash);
    default:
      DEReportMustFix(@"Unknown DEWirelessReceiverConnectionRequest subtype: %tu", static_cast<NSUInteger>(_subtype));
      return hash;
  }
}

- (NSString *)description
{
  switch (_subtype) {
    case DEWirelessReceiverConnectionRequestSubtypeLocalBroadcaster:
      return [NSString stringWithFormat:@"%@ - localBroadcaster \n\t broadcasterPatchIdentifier: %llu; \n",
                                        [super description],
                                        static_cast<unsigned long long>(_localBroadcaster_broadcasterPatchIdentifier)];
    case DEWirelessReceiverConnectionRequestSubtypeGlobalBroadcaster:
      return [NSString
        stringWithFormat:@"%@ - globalBroadcaster \n\t broadcasterPatchName: %@; \n\t broadcasterPatchTypeInfo: %@; \n",
                         [super description],
                         _globalBroadcaster_broadcasterPatchName,
                         _globalBroadcaster_broadcasterPatchTypeInfo];
    case DEWirelessReceiverConnectionRequestSubtypeNone:
      return [NSString
        stringWithFormat:@"%@ - none \n\t noBroadcasterName: %@; \n", [super description], _none_noBroadcasterName];
    default:
      DEReportMustFix(@"Unknown DEWirelessReceiverConnectionRequest subtype: %tu", static_cast<NSUInteger>(_subtype));
      return [super description];
  }
}

- (void)matchLocalBroadcaster:(nullable NS_NOESCAPE DEWirelessReceiverConnectionRequestLocalBroadcasterMatchHandler)
                                localBroadcasterMatchHandler
            globalBroadcaster:(nullable NS_NOESCAPE DEWirelessReceiverConnectionRequestGlobalBroadcasterMatchHandler)
                                globalBroadcasterMatchHandler
                         none:(nullable NS_NOESCAPE DEWirelessReceiverConnectionRequestNoneMatchHandler)noneMatchHandler
{
  switch (_subtype) {
    case DEWirelessReceiverConnectionRequestSubtypeLocalBroadcaster:
      if (localBroadcasterMatchHandler) {
        localBroadcasterMatchHandler(_localBroadcaster_broadcasterPatchIdentifier);
      }
      return;
    case DEWirelessReceiverConnectionRequestSubtypeGlobalBroadcaster:
      if (globalBroadcasterMatchHandler) {
        globalBroadcasterMatchHandler(_globalBroadcaster_broadcasterPatchName,
                                      _globalBroadcaster_broadcasterPatchTypeInfo);
      }
      return;
    case DEWirelessReceiverConnectionRequestSubtypeNone:
      if (noneMatchHandler) {
        noneMatchHandler(_none_noBroadcasterName);
      }
      return;
    default:
      DEReportMustFix(@"Unknown DEWirelessReceiverConnectionRequest subtype: %tu", static_cast<NSUInteger>(_subtype));
      return;
  }
}

@end

NS_ASSUME_NONNULL_END
