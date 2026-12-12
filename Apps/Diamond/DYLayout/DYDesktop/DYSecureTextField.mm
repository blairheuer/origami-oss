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

#import "DYSecureTextField.h"

#import <Utils/DESafeAccess.h>

NS_ASSUME_NONNULL_BEGIN

@implementation DYSecureTextField

- (BOOL)becomeFirstResponder
{
  if (![super becomeFirstResponder]) {
    return NO;
  }

  [self _syncTextColorToInsertionPointColor];

  return YES;
}

- (void)setTextColor:(NSColor *_Nullable)textColor
{
  [super setTextColor:textColor];

  [self _syncTextColorToInsertionPointColor];
}

- (void)_syncTextColorToInsertionPointColor
{
  // Avoid a weird bug where the insertion pointer is hidden because it is a color that is
  // not visible on the background by syncing it with the text color if we are editing.
  if (NSTextView *textView = DESafeCastToClass(self.currentEditor, NSTextView)) {
    [textView setInsertionPointColor:self.textColor];
  }
}

@end

NS_ASSUME_NONNULL_END
