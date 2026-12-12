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

#import "DEGlobalVariableConnection.h"

#import <DEReportObjC/DEReportObjC.h>
#import <Model/DETypeInfo.h>
#import <ModelSupport/DEModelHash.h>

NS_ASSUME_NONNULL_BEGIN

@implementation DEGlobalVariableConnection

- (instancetype)initWithPatchName:(NSString *)patchName patchTypeInfo:(DETypeInfo *)patchTypeInfo
{
  DEReportMustFixIfNil(patchName, @"Expected `patchName` to be non-nil");
  DEReportMustFixIfNil(patchTypeInfo, @"Expected `patchTypeInfo` to be non-nil");
  self = [super init];
  if (self) {
    _patchName = [patchName copy];
    _patchTypeInfo = [patchTypeInfo copy];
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
  if (![object isKindOfClass:[DEGlobalVariableConnection class]]) {
    return NO;
  }
  DEGlobalVariableConnection *other = object;
  return DEModelObjectsEqual(_patchName, other->_patchName) &&
    DEModelObjectsEqual(_patchTypeInfo, other->_patchTypeInfo);
}

- (NSUInteger)hash
{
  NSUInteger hash = DEModelHashCombine(0, _patchName.hash);
  return DEModelHashCombine(hash, _patchTypeInfo.hash);
}

- (NSString *)description
{
  return [NSString stringWithFormat:@"%@ - \n\t patchName: %@; \n\t patchTypeInfo: %@; \n",
                                    [super description],
                                    _patchName,
                                    _patchTypeInfo];
}

@end

NS_ASSUME_NONNULL_END
