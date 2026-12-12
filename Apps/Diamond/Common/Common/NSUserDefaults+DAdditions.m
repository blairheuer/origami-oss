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

#import "NSUserDefaults+DAdditions.h"

#import <Common/DRColor+MainColorSpace.h>

NS_ASSUME_NONNULL_BEGIN

@implementation NSUserDefaults (DEAdditions)

#if TARGET_OS_OSX
- (void)setColor:(NSColor *)color forKey:(NSString *)key
{
  NSData *const data = [NSKeyedArchiver archivedDataWithRootObject:[NSColor convertToRGBGeneric:color]
                                             requiringSecureCoding:NO
                                                             error:nil];
  [self setObject:data forKey:key];
}

- (nullable NSColor *)colorForKey:(NSString *)key
{
  NSData *const archived = [self dataForKey:key];
  if (!archived) {
    return nil;
  }

  return [NSKeyedUnarchiver unarchivedObjectOfClass:[NSColor class] fromData:archived error:nil];
}

#endif

- (void)setDate:(NSDate *)date forKey:(NSString *)key
{
  [self setDouble:date.timeIntervalSince1970 forKey:key];
}

- (nullable NSDate *)dateForKey:(NSString *)key
{
  const NSTimeInterval timestamp = [self doubleForKey:key];
  if (timestamp) {
    return [NSDate dateWithTimeIntervalSince1970:timestamp];
  }
  return nil;
}

- (void)setSet:(NSSet<id> *)set forKey:(NSString *)key
{
  [self setObject:set.allObjects forKey:key];
}

- (nullable NSSet<id> *)setForKey:(NSString *)key
{
  NSArray<id> *array = [self arrayForKey:key];
  if (!array) {
    return nil;
  }

  return [NSSet setWithArray:array];
}

@end

NS_ASSUME_NONNULL_END
