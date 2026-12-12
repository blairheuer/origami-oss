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

#import "DEWirelessReceiverOrigin.h"

#import <DEReportObjC/DEReportObjC.h>
#import <ModelSupport/DEModelHash.h>

typedef NS_ENUM(NSUInteger, DEWirelessReceiverOriginSubtype) {
  DEWirelessReceiverOriginSubtypeLocalBroadcaster,
  DEWirelessReceiverOriginSubtypeGlobalBroadcaster,
  DEWirelessReceiverOriginSubtypeExposedPort,
};

NS_ASSUME_NONNULL_BEGIN

@interface DEWirelessReceiverOrigin ()

- (instancetype)initWithSubtype:(DEWirelessReceiverOriginSubtype)subtype;

@end

@implementation DEWirelessReceiverOrigin {
  DEWirelessReceiverOriginSubtype _subtype;
  NSString *_Nullable _localBroadcaster_broadcasterPatchName;
  DEIdentifier _localBroadcaster_broadcasterPatchIdentifier;
  NSString *_Nullable _globalBroadcaster_broadcasterPatchName;
  DETypeInfo *_Nullable _globalBroadcaster_broadcasterPatchTypeInfo;
  NSString *_Nullable _globalBroadcaster_container;
  NSString *_Nullable _exposedPort_portName;
  DETypeInfo *_Nullable _exposedPort_portTypeInfo;
  NSString *_Nullable _exposedPort_container;
}

+ (instancetype)exposedPortWithPortName:(NSString *)portName
                           portTypeInfo:(DETypeInfo *)portTypeInfo
                              container:(NSString *)container
{
  DEReportMustFixIfNil(portName, @"Expected `portName` to be non-nil");
  DEReportMustFixIfNil(portTypeInfo, @"Expected `portTypeInfo` to be non-nil");
  DEReportMustFixIfNil(container, @"Expected `container` to be non-nil");
  DEWirelessReceiverOrigin *object = [[self alloc] initWithSubtype:DEWirelessReceiverOriginSubtypeExposedPort];
  object->_exposedPort_portName = portName;
  object->_exposedPort_portTypeInfo = portTypeInfo;
  object->_exposedPort_container = container;
  return object;
}

+ (instancetype)globalBroadcasterWithBroadcasterPatchName:(NSString *)broadcasterPatchName
                                 broadcasterPatchTypeInfo:(DETypeInfo *)broadcasterPatchTypeInfo
                                                container:(NSString *)container
{
  DEReportMustFixIfNil(broadcasterPatchName, @"Expected `broadcasterPatchName` to be non-nil");
  DEReportMustFixIfNil(broadcasterPatchTypeInfo, @"Expected `broadcasterPatchTypeInfo` to be non-nil");
  DEReportMustFixIfNil(container, @"Expected `container` to be non-nil");
  DEWirelessReceiverOrigin *object = [[self alloc] initWithSubtype:DEWirelessReceiverOriginSubtypeGlobalBroadcaster];
  object->_globalBroadcaster_broadcasterPatchName = broadcasterPatchName;
  object->_globalBroadcaster_broadcasterPatchTypeInfo = broadcasterPatchTypeInfo;
  object->_globalBroadcaster_container = container;
  return object;
}

+ (instancetype)localBroadcasterWithBroadcasterPatchName:(NSString *)broadcasterPatchName
                              broadcasterPatchIdentifier:(DEIdentifier)broadcasterPatchIdentifier
{
  DEReportMustFixIfNil(broadcasterPatchName, @"Expected `broadcasterPatchName` to be non-nil");
  DEWirelessReceiverOrigin *object = [[self alloc] initWithSubtype:DEWirelessReceiverOriginSubtypeLocalBroadcaster];
  object->_localBroadcaster_broadcasterPatchName = broadcasterPatchName;
  object->_localBroadcaster_broadcasterPatchIdentifier = broadcasterPatchIdentifier;
  return object;
}

- (instancetype)initWithSubtype:(DEWirelessReceiverOriginSubtype)subtype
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
  if (![object isKindOfClass:[DEWirelessReceiverOrigin class]]) {
    return NO;
  }
  DEWirelessReceiverOrigin *other = object;
  if (_subtype != other->_subtype) {
    return NO;
  }
  switch (_subtype) {
    case DEWirelessReceiverOriginSubtypeLocalBroadcaster:
      return DEModelObjectsEqual(_localBroadcaster_broadcasterPatchName,
                                 other->_localBroadcaster_broadcasterPatchName) &&
        _localBroadcaster_broadcasterPatchIdentifier == other->_localBroadcaster_broadcasterPatchIdentifier;
    case DEWirelessReceiverOriginSubtypeGlobalBroadcaster:
      return DEModelObjectsEqual(_globalBroadcaster_broadcasterPatchName,
                                 other->_globalBroadcaster_broadcasterPatchName) &&
        DEModelObjectsEqual(_globalBroadcaster_broadcasterPatchTypeInfo,
                            other->_globalBroadcaster_broadcasterPatchTypeInfo) &&
        DEModelObjectsEqual(_globalBroadcaster_container, other->_globalBroadcaster_container);
    case DEWirelessReceiverOriginSubtypeExposedPort:
      return DEModelObjectsEqual(_exposedPort_portName, other->_exposedPort_portName) &&
        DEModelObjectsEqual(_exposedPort_portTypeInfo, other->_exposedPort_portTypeInfo) &&
        DEModelObjectsEqual(_exposedPort_container, other->_exposedPort_container);
    default:
      DEReportMustFix(@"Unknown DEWirelessReceiverOrigin subtype: %tu", static_cast<NSUInteger>(_subtype));
      return NO;
  }
}

- (NSUInteger)hash
{
  NSUInteger hash = DEModelHashCombine(0, static_cast<NSUInteger>(_subtype));
  switch (_subtype) {
    case DEWirelessReceiverOriginSubtypeLocalBroadcaster:
      hash = DEModelHashCombine(hash, _localBroadcaster_broadcasterPatchName.hash);
      return DEModelHashCombine(hash, DEModelHashUInt64(_localBroadcaster_broadcasterPatchIdentifier));
    case DEWirelessReceiverOriginSubtypeGlobalBroadcaster:
      hash = DEModelHashCombine(hash, _globalBroadcaster_broadcasterPatchName.hash);
      hash = DEModelHashCombine(hash, _globalBroadcaster_broadcasterPatchTypeInfo.hash);
      return DEModelHashCombine(hash, _globalBroadcaster_container.hash);
    case DEWirelessReceiverOriginSubtypeExposedPort:
      hash = DEModelHashCombine(hash, _exposedPort_portName.hash);
      hash = DEModelHashCombine(hash, _exposedPort_portTypeInfo.hash);
      return DEModelHashCombine(hash, _exposedPort_container.hash);
    default:
      DEReportMustFix(@"Unknown DEWirelessReceiverOrigin subtype: %tu", static_cast<NSUInteger>(_subtype));
      return hash;
  }
}

- (NSString *)description
{
  switch (_subtype) {
    case DEWirelessReceiverOriginSubtypeLocalBroadcaster:
      return
        [NSString stringWithFormat:
                    @"%@ - localBroadcaster \n\t broadcasterPatchName: %@; \n\t broadcasterPatchIdentifier: %llu; \n",
                    [super description],
                    _localBroadcaster_broadcasterPatchName,
                    static_cast<unsigned long long>(_localBroadcaster_broadcasterPatchIdentifier)];
    case DEWirelessReceiverOriginSubtypeGlobalBroadcaster:
      return [NSString
        stringWithFormat:
          @"%@ - globalBroadcaster \n\t broadcasterPatchName: %@; \n\t broadcasterPatchTypeInfo: %@; \n\t container: %@; \n",
          [super description],
          _globalBroadcaster_broadcasterPatchName,
          _globalBroadcaster_broadcasterPatchTypeInfo,
          _globalBroadcaster_container];
    case DEWirelessReceiverOriginSubtypeExposedPort:
      return
        [NSString stringWithFormat:@"%@ - exposedPort \n\t portName: %@; \n\t portTypeInfo: %@; \n\t container: %@; \n",
                                   [super description],
                                   _exposedPort_portName,
                                   _exposedPort_portTypeInfo,
                                   _exposedPort_container];
    default:
      DEReportMustFix(@"Unknown DEWirelessReceiverOrigin subtype: %tu", static_cast<NSUInteger>(_subtype));
      return [super description];
  }
}

- (void)matchLocalBroadcaster:
          (nullable NS_NOESCAPE DEWirelessReceiverOriginLocalBroadcasterMatchHandler)localBroadcasterMatchHandler
            globalBroadcaster:
              (nullable NS_NOESCAPE DEWirelessReceiverOriginGlobalBroadcasterMatchHandler)globalBroadcasterMatchHandler
                  exposedPort:
                    (nullable NS_NOESCAPE DEWirelessReceiverOriginExposedPortMatchHandler)exposedPortMatchHandler
{
  switch (_subtype) {
    case DEWirelessReceiverOriginSubtypeLocalBroadcaster:
      if (localBroadcasterMatchHandler) {
        localBroadcasterMatchHandler(_localBroadcaster_broadcasterPatchName,
                                     _localBroadcaster_broadcasterPatchIdentifier);
      }
      return;
    case DEWirelessReceiverOriginSubtypeGlobalBroadcaster:
      if (globalBroadcasterMatchHandler) {
        globalBroadcasterMatchHandler(_globalBroadcaster_broadcasterPatchName,
                                      _globalBroadcaster_broadcasterPatchTypeInfo,
                                      _globalBroadcaster_container);
      }
      return;
    case DEWirelessReceiverOriginSubtypeExposedPort:
      if (exposedPortMatchHandler) {
        exposedPortMatchHandler(_exposedPort_portName, _exposedPort_portTypeInfo, _exposedPort_container);
      }
      return;
    default:
      DEReportMustFix(@"Unknown DEWirelessReceiverOrigin subtype: %tu", static_cast<NSUInteger>(_subtype));
      return;
  }
}

@end

NS_ASSUME_NONNULL_END
