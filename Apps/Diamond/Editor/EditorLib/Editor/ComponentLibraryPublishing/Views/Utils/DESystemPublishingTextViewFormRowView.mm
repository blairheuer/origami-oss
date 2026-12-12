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

#import "DESystemPublishingTextViewFormRowView.h"

#import <DYDesktop/DYContainerView+Subclass.h>
#import <DYDesktop/DYTextViewNode.h>
#import <Utils/NSEvent+DAdditions.h>
#import <ViewUtils/DESystemPublishingFormTextView.h>

static const CGFloat kDEDefaultMinHeight = 46.0f;

@implementation DESystemPublishingTextViewFormRowView {
  __weak id<DESystemPublishingTextViewFormRowViewDelegate> _delegate;
  CGFloat _minHeight;
}

- (instancetype)initTextViewWithDelegate:(nullable id<DESystemPublishingTextViewFormRowViewDelegate>)delegate
                                   label:(NSString *)label
                             currentText:(NSString *)currentText
                             placeholder:(NSString *)placeholder
                       textViewMinHeight:(std::optional<CGFloat>)textViewMinHeight
                                onChange:(void (^)(NSString *))onChange
{
  self = [super initWithLabel:label type:DYSystemPublishingFormRowViewTypeTextView];
  if (!self) {
    return nil;
  }

  _minHeight = textViewMinHeight.value_or(kDEDefaultMinHeight);
  _delegate = delegate;

  _textView = [[DESystemPublishingFormTextView alloc] initWithDelegate:delegate
                                                                  text:currentText
                                                           placeholder:placeholder
                                                       onTextDidChange:onChange
                                                       onDidEndEditing:nil];

  DYTextViewNode *const textViewNode = [[DYTextViewNode alloc] initWithTextView:_textView];
  _textView = textViewNode.textView;
  [_textView setTextViewPadding:{10., 2.}];
  _textView.font = [NSFont fbeSystemMakerField];
  _textView.textColor = [NSColor deTextPrimary];
  textViewNode.size = [DYSize W:[DYDimension Fixed:kDYFieldWidth] H:[DYDimension.Auto withMinValue:_minHeight]];
  [self.root addChild:textViewNode];
  return self;
}

- (void)keyDown:(NSEvent *)event
{
  if (_textView == nil) {
    return;
  }
  // Capture ⌘+K to add links on description field.
  if (event.commandIsDown && event.keyCode == 0x28) {
    [_delegate systemPublishingFormRowView:self textViewRequestedLinkAddition:_textView.selectedRange];
  }
}

- (CGSize)autoSize:(CGSize)availableSize
{
  self.root.size = [DYSize W:[DYDimension Fixed:availableSize.width] H:DYDimension.Auto];
  CGSize size = [self.root rootSizeComputingIfNecessary];
  return size;
}

@end
