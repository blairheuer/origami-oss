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

#import "DYCheckboxButton.h"

NS_ASSUME_NONNULL_BEGIN

@implementation DYCheckboxButton

+ (instancetype)checkboxWithTitle:(NSString *)title target:(nullable id)target action:(nullable SEL)action
{
  return [[self alloc] initWithTitle:title target:target action:action];
}

- (instancetype)initWithTitle:(NSString *)title
{
  return [self initWithTitle:title target:nil action:nil];
}

- (instancetype)initWithTitle:(NSString *)title target:(nullable id)target action:(nullable SEL)action
{
  self = [super initWithFrame:NSZeroRect];
  if (!self) {
    return nil;
  }

  self.title = title;
  self.target = target;
  self.action = action;
  self.bezelStyle = NSBezelStyleRounded;
  [self setButtonType:NSButtonTypeSwitch];

  return self;
}

- (CGSize)autoSize:(CGSize)availableSize
{
  return [self fittingSize];
}

- (BOOL)hasFixedSize
{
  return NO;
}

@end

NS_ASSUME_NONNULL_END
