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

#import "DYCollectionView.h"

NS_ASSUME_NONNULL_BEGIN

@implementation DYCollectionView

- (void)setFrame:(NSRect)frame
{
  [super setFrame:frame];
  [self.collectionViewLayout invalidateLayout];
}

#pragma mark - Properties

- (void)setShouldAcceptFirstResponder:(BOOL)shouldAcceptFirstResponder
{
  _shouldAcceptFirstResponder = shouldAcceptFirstResponder;
}

- (BOOL)acceptsFirstResponder
{
  return _shouldAcceptFirstResponder;
}

- (void)keyDown:(NSEvent *)event
{
  [[self nextResponder] keyDown:event];
}

@end

NS_ASSUME_NONNULL_END
