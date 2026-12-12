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

#import "DEPatchPickerItemModel.h"

#import <DEReportObjC/DEReportObjC.h>
#import <ModelSupport/DEModelHash.h>
#import <PatchPickerCore/DEPatchSuggestionModel.h>

#import "DEPatchLibraryInfo.h"
#import "DEPatchLibraryMain.h"
#import "DEPatchPickerItemModelIdentifier.h"
#import "DEPatchPickerItemStaticData.h"
#import "DESystemLookup.h"

NS_ASSUME_NONNULL_BEGIN

@implementation DEPatchPickerItemModel

- (instancetype)initWithMain:(nullable DEPatchLibraryMain *)main
                        info:(nullable DEPatchLibraryInfo *)info
                systemLookup:(nullable DESystemLookup *)systemLookup
                  identifier:(DEPatchPickerItemModelIdentifier *)identifier
             patchSuggestion:(nullable DEPatchSuggestionModel *)patchSuggestion
                  staticData:(nullable DEPatchPickerItemStaticData *)staticData
{
  DEReportMustFixIfNil(identifier, @"Expected `identifier` to be non-nil");
  self = [super init];
  if (self) {
    _main = [main copy];
    _info = [info copy];
    _systemLookup = [systemLookup copy];
    _identifier = [identifier copy];
    _patchSuggestion = [patchSuggestion copy];
    _staticData = [staticData copy];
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
  if (![object isKindOfClass:[DEPatchPickerItemModel class]]) {
    return NO;
  }
  DEPatchPickerItemModel *other = object;
  return DEModelObjectsEqual(_main, other->_main) && DEModelObjectsEqual(_info, other->_info) &&
    DEModelObjectsEqual(_systemLookup, other->_systemLookup) && DEModelObjectsEqual(_identifier, other->_identifier) &&
    DEModelObjectsEqual(_patchSuggestion, other->_patchSuggestion) &&
    DEModelObjectsEqual(_staticData, other->_staticData);
}

- (NSUInteger)hash
{
  NSUInteger hash = DEModelHashCombine(0, _main.hash);
  hash = DEModelHashCombine(hash, _info.hash);
  hash = DEModelHashCombine(hash, _systemLookup.hash);
  hash = DEModelHashCombine(hash, _identifier.hash);
  hash = DEModelHashCombine(hash, _patchSuggestion.hash);
  return DEModelHashCombine(hash, _staticData.hash);
}

- (NSString *)description
{
  return [NSString
    stringWithFormat:
      @"%@ - \n\t main: %@; \n\t info: %@; \n\t systemLookup: %@; \n\t identifier: %@; \n\t patchSuggestion: %@; \n\t staticData: %@; \n",
      [super description],
      _main,
      _info,
      _systemLookup,
      _identifier,
      _patchSuggestion,
      _staticData];
}

@end

NS_ASSUME_NONNULL_END
