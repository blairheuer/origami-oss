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

#import "NSIndexPath+DAdditions.h"

NS_ASSUME_NONNULL_BEGIN

#if !TARGET_OS_IPHONE

@implementation NSIndexPath (DAdditions)

+ (NSIndexPath *)indexPathForItem:(NSInteger)item inSection:(NSInteger)section
{
  return [NSIndexPath indexPathWithIndexes:(const NSUInteger[]) {section, item} length:2];
}

- (NSInteger)section
{
  return [self indexAtPosition:0];
}

- (NSInteger)row
{
  return [self indexAtPosition:1];
}

- (NSInteger)item
{
  return [self indexAtPosition:1];
}

@end

#endif

NS_ASSUME_NONNULL_END
