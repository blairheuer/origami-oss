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

#import "DYTextViewNode.h"

#import <DYLayout/DYLayout.h>

@implementation DYTextViewNode {
  id<NSObject> _observer;
}

+ (instancetype)newWithTextView:(__kindof DYAutosizeTextView *)textView
{
  return [[self.class alloc] initWithTextView:textView];
}

- (instancetype)init
{
  return [self initWithTextView:[DYAutosizeTextView new]];
}

- (instancetype)initWithTextView:(__kindof DYAutosizeTextView *)textView
{
  self = [super initWithView:textView];
  if (!self) {
    return nil;
  }

  _textView = textView;
  auto __weak weakSelf = self;
  _observer = [[NSNotificationCenter defaultCenter] addObserverForName:NSTextDidChangeNotification
                                                                object:textView
                                                                 queue:[NSOperationQueue mainQueue]
                                                            usingBlock:^(NSNotification *_Nonnull note) {
                                                              [weakSelf setNeedsLayout];
                                                            }];
  return self;
}

- (void)setSize:(DYSize *)size
{
  if (size.height.minValue) {
    // This forwards the min height value to text view. This is because
    // textView doesn't respect the frame, and NSTextLayoutManager controls this
    // and we need to set the actual textView a min Size for it to not resize
    // small than the min height
    [self.textView setMinHeight:size.height.minValue.floatValue];
  }
  [super setSize:size];
}

- (void)dealloc
{
  if (_observer) {
    [[NSNotificationCenter defaultCenter] removeObserver:_observer];
  }
}

@end
