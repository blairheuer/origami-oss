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

#import "DEComponentStoreLibraryInstallation.h"

#import <ComponentLibraryModel/DESystemInfoModel.h>
#import <DEReportObjC/DEReportObjC.h>
#import <ModelSupport/DEModelHash.h>

NS_ASSUME_NONNULL_BEGIN

@implementation DEComponentStoreLibraryInstallation

- (instancetype)initWithSystemID:(NSString *)systemID
                             url:(NSURL *)url
                            info:(DESystemInfoModel *)info
                         enabled:(BOOL)enabled
{
  DEReportMustFixIfNil(systemID, @"Expected `systemID` to be non-nil");
  DEReportMustFixIfNil(url, @"Expected `url` to be non-nil");
  DEReportMustFixIfNil(info, @"Expected `info` to be non-nil");
  self = [super init];
  if (self) {
    _systemID = [systemID copy];
    _url = [url copy];
    _info = [info copy];
    _enabled = enabled;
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
  if (![object isKindOfClass:[DEComponentStoreLibraryInstallation class]]) {
    return NO;
  }
  DEComponentStoreLibraryInstallation *other = object;
  return DEModelObjectsEqual(_systemID, other->_systemID) && DEModelObjectsEqual(_url, other->_url) &&
    DEModelObjectsEqual(_info, other->_info) && _enabled == other->_enabled;
}

- (NSUInteger)hash
{
  NSUInteger hash = DEModelHashCombine(0, _systemID.hash);
  hash = DEModelHashCombine(hash, _url.hash);
  hash = DEModelHashCombine(hash, _info.hash);
  return DEModelHashCombine(hash, _enabled);
}

- (NSString *)description
{
  return [NSString stringWithFormat:@"%@ - \n\t systemID: %@; \n\t url: %@; \n\t info: %@; \n\t enabled: %d; \n",
                                    [super description],
                                    _systemID,
                                    _url,
                                    _info,
                                    _enabled];
}

@end

NS_ASSUME_NONNULL_END
