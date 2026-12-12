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

#import "DEEditorState.h"

#import <DEReportObjC/DEReportObjC.h>
#import <EditorRemodel/DEEditorFocus.h>
#import <ModelSupport/DEModelHash.h>

NS_ASSUME_NONNULL_BEGIN

@implementation DEEditorState

- (instancetype)initWithCurrentContainerID:(DEIdentifier)currentContainerID
                                     focus:(DEEditorFocus *)focus
                          selectedRenderer:(DEIdentifier)selectedRenderer
{
  DEReportMustFixIfNil(focus, @"Expected `focus` to be non-nil");
  self = [super init];
  if (self) {
    _currentContainerID = currentContainerID;
    _focus = [focus copy];
    _selectedRenderer = selectedRenderer;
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
  if (![object isKindOfClass:[DEEditorState class]]) {
    return NO;
  }
  DEEditorState *other = object;
  return _currentContainerID == other->_currentContainerID && DEModelObjectsEqual(_focus, other->_focus) &&
    _selectedRenderer == other->_selectedRenderer;
}

- (NSUInteger)hash
{
  NSUInteger hash = DEModelHashCombine(0, DEModelHashUInt64(_currentContainerID));
  hash = DEModelHashCombine(hash, _focus.hash);
  return DEModelHashCombine(hash, DEModelHashUInt64(_selectedRenderer));
}

- (NSString *)description
{
  return
    [NSString stringWithFormat:@"%@ - \n\t currentContainerID: %llu; \n\t focus: %@; \n\t selectedRenderer: %llu; \n",
                               [super description],
                               (unsigned long long)_currentContainerID,
                               _focus,
                               (unsigned long long)_selectedRenderer];
}

@end

NS_ASSUME_NONNULL_END
