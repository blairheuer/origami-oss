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

#import "DEPatchEditorDataJavascriptPrompt.h"

#import <DEReportObjC/DEReportObjC.h>
#import <ModelSupport/DEModelHash.h>

NS_ASSUME_NONNULL_BEGIN

@implementation DEPatchEditorDataJavascriptPrompt

- (instancetype)initWithUnsubmittedPrompt:(nullable NSString *)unsubmittedPrompt
                           originalPrompt:(nullable NSString *)originalPrompt
                          additionalEdits:(NSArray<NSString *> *)additionalEdits
                               lastRating:(NSUInteger)lastRating
                       codeEditorExpanded:(BOOL)codeEditorExpanded
{
  DEReportMustFixIfNil(additionalEdits, @"Expected `additionalEdits` to be non-nil");
  self = [super init];
  if (self) {
    _unsubmittedPrompt = [unsubmittedPrompt copy];
    _originalPrompt = [originalPrompt copy];
    _additionalEdits = [additionalEdits copy];
    _lastRating = lastRating;
    _codeEditorExpanded = codeEditorExpanded;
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
  if (![object isKindOfClass:[DEPatchEditorDataJavascriptPrompt class]]) {
    return NO;
  }
  DEPatchEditorDataJavascriptPrompt *other = object;
  return DEModelObjectsEqual(_unsubmittedPrompt, other->_unsubmittedPrompt) &&
    DEModelObjectsEqual(_originalPrompt, other->_originalPrompt) &&
    DEModelObjectsEqual(_additionalEdits, other->_additionalEdits) && _lastRating == other->_lastRating &&
    _codeEditorExpanded == other->_codeEditorExpanded;
}

- (NSUInteger)hash
{
  NSUInteger hash = DEModelHashCombine(0, _unsubmittedPrompt.hash);
  hash = DEModelHashCombine(hash, _originalPrompt.hash);
  hash = DEModelHashCombine(hash, _additionalEdits.hash);
  hash = DEModelHashCombine(hash, _lastRating);
  return DEModelHashCombine(hash, _codeEditorExpanded);
}

- (NSString *)description
{
  return [NSString
    stringWithFormat:
      @"%@ - \n\t unsubmittedPrompt: %@; \n\t originalPrompt: %@; \n\t additionalEdits: %@; \n\t lastRating: %tu; \n\t codeEditorExpanded: %d; \n",
      [super description],
      _unsubmittedPrompt,
      _originalPrompt,
      _additionalEdits,
      _lastRating,
      _codeEditorExpanded];
}

@end

NS_ASSUME_NONNULL_END
