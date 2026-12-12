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

#import "DEFormTokenField.h"

#import "DEFormTokenAttachmentCell.h"
#import "DETokenFieldCell.h"

@interface DEFormTokenField () <OEXTokenFieldDelegate, NSTokenFieldDelegate>
@end

@implementation DEFormTokenField {
  void (^_onChanged)(NSArray<NSString *> *);
}

+ (Class)cellClass
{
  return [DETokenFieldCell class];
}

- (instancetype)initWithTokens:(NSArray<NSString *> *)tokens
                   placeholder:(NSString *)placeholder
                      onChange:(void (^)(NSArray<NSString *> *))onChange
{
  self = [super initWithFrame:CGRectZero];
  if (!self) {
    return nil;
  }

  [self setObjectValue:tokens];
  self.bordered = NO;
  self.placeholderString = placeholder ?: @"";
  self.cell.scrollable = YES;
  self.delegate = self;
  self.drawsBackground = NO;
  _onChanged = [onChange copy];

  return self;
}

- (void)updateTokens:(NSArray<NSString *> *)tokens
{
  [self setObjectValue:tokens];
}

- (NSArray *)trackingAreas
{
  // implementing trackingAreas and returning and empty array prevents a mouse over bug that hides the bottom border.
  return @[];
}

- (void)controlTextDidEndEditing:(NSNotification *)obj
{
  if (_onChanged) {
    _onChanged([self objectValue]);
  }
}

- (NSTextAttachmentCell *)tokenField:(OEXTokenField *)tokenField
  attachmentCellForRepresentedObject:(id)representedObject
{
  return [[DEFormTokenAttachmentCell alloc] initTextCell:representedObject];
}

@end
