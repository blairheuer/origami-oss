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

#import "NSImage+Cache.h"

NS_ASSUME_NONNULL_BEGIN

@implementation NSImage (Cache)

+ (NSCache *)_cache
{
  static NSCache *cache = nil;
  static dispatch_once_t onceToken;
  dispatch_once(&onceToken, ^{
    cache = [[NSCache alloc] init];
  });
  return cache;
}

+ (nullable NSImage *)cachedImageWithKey:(NSString *)key
{
  return [self._cache objectForKey:key];
}

- (void)cacheWithKey:(NSString *)key
{
  [[self.class _cache] setObject:self forKey:key];
}

@end

NS_ASSUME_NONNULL_END
