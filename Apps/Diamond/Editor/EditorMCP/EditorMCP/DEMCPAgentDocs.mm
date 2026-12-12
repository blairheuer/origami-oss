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

#import "DEMCPAgentDocs.h"

#import <Utils/DESafeAccess.h>
#import <Utils/NSArray+DAdditions.h>

NS_ASSUME_NONNULL_BEGIN

static NSDictionary<NSString *, NSDictionary<NSString *, id> *> *_entriesFromBundledFile(NSString *name)
{
  NSURL *const url = [NSBundle.mainBundle URLForResource:name withExtension:@"json"];
  NSData *const data = url ? [NSData dataWithContentsOfURL:url] : nil;
  id const object = data ? [NSJSONSerialization JSONObjectWithData:data options:0 error:nil] : nil;
  return DESafeDictionary(object) ?: @ {};
}

@implementation DEMCPAgentDocs {
  NSDictionary<NSString *, NSDictionary<NSString *, id> *> *_entries;
}

- (instancetype)initWithEntries:(NSDictionary<NSString *, NSDictionary<NSString *, id> *> *)entries
{
  self = [super init];
  if (self) {
    _entries = [entries copy];
  }
  return self;
}

+ (instancetype)bundledDocs
{
  NSMutableDictionary<NSString *, NSDictionary<NSString *, id> *> *const entries = [NSMutableDictionary dictionary];
  [entries addEntriesFromDictionary:_entriesFromBundledFile(@"patches")];
  [entries addEntriesFromDictionary:_entriesFromBundledFile(@"components")];
  return [[self alloc] initWithEntries:entries];
}

- (nullable NSDictionary<NSString *, id> *)entryForPrototype:(NSString *)prototype
{
  return DESafeDictionary(_entries[prototype]);
}

- (nullable NSString *)textForKey:(NSString *)key prototype:(NSString *)prototype
{
  NSString *const text = DESafeString([self entryForPrototype:prototype][key]);
  if (!text) {
    return nil;
  }
  NSRegularExpression *const comments =
    [NSRegularExpression regularExpressionWithPattern:@"\\s*<!--.*?-->\\s*"
                                              options:NSRegularExpressionDotMatchesLineSeparators
                                                error:nil];
  NSString *const stripped = [[comments stringByReplacingMatchesInString:text
                                                                 options:0
                                                                   range:NSMakeRange(0, text.length)
                                                            withTemplate:@"\n\n"]
    stringByTrimmingCharactersInSet:NSCharacterSet.whitespaceAndNewlineCharacterSet];
  return stripped.length > 0 ? stripped : nil;
}

- (nullable NSDictionary<NSString *, id> *)portWithDirection:(NSString *)direction
                                                        name:(NSString *)name
                                                         tag:(NSString *)tag
                                                   prototype:(NSString *)prototype
{
  NSArray<NSDictionary<NSString *, id> *> *const ports =
    [DESafeArray([self entryForPrototype:prototype][@"ports"]) ?: @[] filter:^BOOL(id port) {
      return [DESafeString(DESafeDictionary(port)[@"direction"]) isEqualToString:direction];
    }];
  NSDictionary<NSString *, id> *const byName = name.length > 0
    ? [ports de_firstObjectPassingTest:^BOOL(NSDictionary<NSString *, id> *port, NSUInteger idx, BOOL *stop) {
        return [DESafeString(port[@"name"]) isEqualToString:name];
      }]
    : nil;
  return byName
    ?: [ports de_firstObjectPassingTest:^BOOL(NSDictionary<NSString *, id> *port, NSUInteger idx, BOOL *stop) {
        return tag.length > 0 && [DESafeString(port[@"tag"]) isEqualToString:tag];
      }];
}

@end

NS_ASSUME_NONNULL_END
