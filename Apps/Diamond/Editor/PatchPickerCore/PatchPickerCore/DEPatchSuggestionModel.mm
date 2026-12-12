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

#import "DEPatchSuggestionModel.h"

#import <DEReportObjC/DEReportObjC.h>
#import <ModelSupport/DEModelHash.h>

NS_ASSUME_NONNULL_BEGIN

@implementation DEPatchSuggestionModel

- (instancetype)initWithIdentifier:(DEIdentifier)identifier
                    suggestedPatch:(DEPatchLibraryMain *)suggestedPatch
                   suggestionTitle:(NSString *)suggestionTitle
                suggestionSubtitle:(nullable NSString *)suggestionSubtitle
                           context:(nullable id)context
{
  DEReportMustFixIfNil(suggestedPatch, @"Expected `suggestedPatch` to be non-nil");
  DEReportMustFixIfNil(suggestionTitle, @"Expected `suggestionTitle` to be non-nil");
  self = [super init];
  if (self) {
    _identifier = identifier;
    // `DEPatchLibraryMain` is only forward-declared here, so message it as `id`.
    id const patch = suggestedPatch;
    _suggestedPatch = [patch copy];
    _suggestionTitle = [suggestionTitle copy];
    _suggestionSubtitle = [suggestionSubtitle copy];
    _context = [context copy];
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
  if (![object isKindOfClass:[DEPatchSuggestionModel class]]) {
    return NO;
  }
  DEPatchSuggestionModel *other = object;
  return _identifier == other->_identifier && DEModelObjectsEqual(_suggestedPatch, other->_suggestedPatch) &&
    DEModelObjectsEqual(_suggestionTitle, other->_suggestionTitle) &&
    DEModelObjectsEqual(_suggestionSubtitle, other->_suggestionSubtitle) &&
    DEModelObjectsEqual(_context, other->_context);
}

- (NSUInteger)hash
{
  NSUInteger hash = DEModelHashCombine(0, DEModelHashUInt64(_identifier));
  id const suggestedPatch = _suggestedPatch;
  hash = DEModelHashCombine(hash, [suggestedPatch hash]);
  hash = DEModelHashCombine(hash, _suggestionTitle.hash);
  hash = DEModelHashCombine(hash, _suggestionSubtitle.hash);
  return DEModelHashCombine(hash, [_context hash]);
}

- (NSString *)description
{
  return [NSString
    stringWithFormat:
      @"%@ - \n\t identifier: %llu; \n\t suggestedPatch: %@; \n\t suggestionTitle: %@; \n\t suggestionSubtitle: %@; \n\t context: %@; \n",
      [super description],
      static_cast<unsigned long long>(_identifier),
      _suggestedPatch,
      _suggestionTitle,
      _suggestionSubtitle,
      _context];
}

@end

NS_ASSUME_NONNULL_END
