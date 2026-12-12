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

#import "DEComboBoxCell.h"

@interface NSComboBoxCell (Private)
- (void)setDelegate:(id)delegate;
@end

@implementation DEComboBoxCell {
  __weak id _comboBoxDelegate;
}

- (void)editWithFrame:(NSRect)textFrame
               inView:(NSView *)controlView
               editor:(NSText *)textObj
             delegate:(id)anObject
                event:(NSEvent *)theEvent
{
  [self _ensureDelegateIsSet:anObject];
  [super editWithFrame:textFrame inView:controlView editor:textObj delegate:anObject event:theEvent];
}

- (void)selectWithFrame:(NSRect)textFrame
                 inView:(NSView *)controlView
                 editor:(NSText *)textObj
               delegate:(id)anObject
                  start:(NSInteger)selStart
                 length:(NSInteger)selLength
{
  [self _ensureDelegateIsSet:anObject];
  [super selectWithFrame:textFrame inView:controlView editor:textObj delegate:anObject start:selStart length:selLength];
}

- (void)_ensureDelegateIsSet:(id)delegate
{
  if (_comboBoxDelegate != delegate) {
    _comboBoxDelegate = delegate;
    [self setDelegate:delegate];
  }
}

- (void)setDelegate:(id)delegate
{
  _comboBoxDelegate = delegate;
  [super setDelegate:delegate];
}

@end
