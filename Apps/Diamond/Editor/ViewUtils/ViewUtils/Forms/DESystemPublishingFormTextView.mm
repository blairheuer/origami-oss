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

#import "DESystemPublishingFormTextView.h"

#import <optional>

@implementation DESystemPublishingFormTextView

- (instancetype)initWithDelegate:(nullable id<DYFormTextViewDelegate>)delegate
                            text:(NSString *)text
                     placeholder:(NSString *)placeholder
                 onTextDidChange:(nullable void (^)(NSString *_Nonnull))onTextDidChangeHandler
                 onDidEndEditing:(nullable void (^)(NSString *_Nonnull))onDidEndEditingHandler
{
  DESystemPublishingFormTextView *const textView = [super initWithText:text
                                                           placeholder:placeholder
                                                       onTextDidChange:onTextDidChangeHandler
                                                       onDidEndEditing:onDidEndEditingHandler];

  textView.formTextViewDelegate = delegate;

  return textView;
}

- (void)paste:(id)sender
{
  // Prevent pasting text with its own attributes. (e.g. color, font, etc.)
  // Instead, default to using the attributes already being used by this textView.
  [self pasteAsPlainText:sender];
}

- (void)keyDown:(NSEvent *)event
{
  [super keyDown:event];
  [[self nextResponder] keyDown:event];
}

@end
