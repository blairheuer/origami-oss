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

#import "DEPatchPromptState.h"

NS_ASSUME_NONNULL_BEGIN

@implementation DEPatchPromptState

- (instancetype)initWithUnsubmittedPrompt:(NSString *)unsubmittedPrompt
                           originalPrompt:(NSString *)originalPrompt
                          additionalEdits:(NSArray<NSString *> *)additionalEdits
                               lastRating:(NSUInteger)lastRating
                       codeEditorExpanded:(BOOL)codeEditorExpanded
{
  self = [super init];
  if (!self) {
    return nil;
  }
  _unsubmittedPrompt = [unsubmittedPrompt copy];
  _originalPrompt = [originalPrompt copy];
  _additionalEdits = [additionalEdits copy];
  _lastRating = lastRating;
  _codeEditorExpanded = codeEditorExpanded;
  return self;
}

@end

NS_ASSUME_NONNULL_END
