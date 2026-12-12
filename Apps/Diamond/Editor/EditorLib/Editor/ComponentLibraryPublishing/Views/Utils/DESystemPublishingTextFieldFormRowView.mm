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

#import "DESystemPublishingTextFieldFormRowView.h"

#import <DYDesktop/DYContainerView+Subclass.h>
#import <DYLayout/DYLayout.h>
#import <ViewUtils/DEFormTextField.h>

@implementation DESystemPublishingTextFieldFormRowView {
  DYNode *_textFieldNode;
  CGFloat _height;
}

- (instancetype)initTextFieldWithLabel:(NSString *)label
                           currentText:(NSString *)currentText
                           placeholder:(NSString *)placeholder
                       onDidEndEditing:(nullable void (^)(NSString *))onDidEndEditingHandler
                       onTextDidChange:(nullable void (^)(NSString *))onTextDidChangeHandler
{
  self = [super initWithLabel:label type:DYSystemPublishingFormRowViewTypeTextField];
  if (!self) {
    return nil;
  }

  _textField = [[DEFormTextField alloc] initWithTitle:currentText
                                          placeholder:placeholder
                                      onTextDidChange:onTextDidChangeHandler
                                      onDidEndEditing:onDidEndEditingHandler];
  _height = kDYTextFieldViewHeight;
  _textFieldNode = [DYNode newWithView:_textField];
  _textField.font = [NSFont fbeSystemMakerField];
  _textField.textColor = [NSColor deTextPrimary];
  _textFieldNode.size = [DYSize fromCGSize:CGSize {
                                             .width = kDYFieldWidth,
                                             .height = kDYFieldHeight,
                                           }];

  [self.root addChild:_textFieldNode];

  return self;
}

- (void)setHeight:(CGFloat)height
{
  _height = height;
}

- (CGFloat)getHeight
{
  return _height;
}

- (void)setTextFieldSize:(CGSize)size
{
  _textFieldNode.size = [DYSize fromCGSize:size];
}

@end
