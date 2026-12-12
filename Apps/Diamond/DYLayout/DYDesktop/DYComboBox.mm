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

#import "DYComboBox.h"

@implementation DYComboBox

- (instancetype)initWithDataSource:(nullable id<NSComboBoxDataSource>)dataSource
                          delegate:(nullable id<NSComboBoxDelegate>)delegate
{
  self = [super initWithFrame:CGRectZero];
  if (self) {
    self.usesDataSource = YES;
    self.dataSource = dataSource;
    self.delegate = delegate;
  }
  return self;
}

- (void)setDataSource:(id<NSComboBoxDataSource>)dataSource
{
  [super setDataSource:dataSource];
  [self reloadData];
}

- (CGSize)autoSize:(CGSize)availableSize
{
  return self.fittingSize;
}

- (BOOL)hasFixedSize
{
  return NO;
}

@end
