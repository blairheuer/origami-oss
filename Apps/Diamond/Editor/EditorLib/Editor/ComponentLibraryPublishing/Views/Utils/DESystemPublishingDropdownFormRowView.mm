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

#import "DESystemPublishingDropdownFormRowView.h"

#import <DYDesktop/DYContainerView+Subclass.h>
#import <DYLayout/DYLayout.h>
#import <ViewUtils/DEFormDropdownField.h>

@implementation DESystemPublishingDropdownFormRowView {
  DYNode *_dropDownNode;
  CGFloat _height;
}

- (instancetype)initDropdownWithLabel:(NSString *)label
                currentSelectedOption:(NSString *)currentSelectedOption
                      dropdownOptions:(NSArray<NSString *> *)dropdownOptions
                             onChange:(nullable void (^)(NSString *category, NSUInteger index))onChange
{
  self = [super initWithLabel:label type:DYSystemPublishingFormRowViewTypeDropdown];
  if (!self) {
    return nil;
  }

  _height = kDYTextFieldViewHeight;
  _dropdownField = [[DEFormDropdownField alloc] initWithOptions:dropdownOptions
                                                       selected:currentSelectedOption
                                                       onChange:onChange];
  _dropdownField.font = [NSFont fbeSystemMakerField];
  _dropDownNode = [DYNode newWithView:_dropdownField];
  _dropDownNode.size = [DYSize fromCGSize:CGSize {.width = kDYFieldWidth, .height = kDYFieldWidth}];

  [self.root addChild:_dropDownNode];

  return self;
}

- (void)setDropDownSize:(CGSize)size
{
  _dropDownNode.size = [DYSize fromCGSize:size];
}

- (void)setHeight:(CGFloat)height
{
  _height = height;
}

- (CGFloat)getHeight
{
  return _height;
}

@end
