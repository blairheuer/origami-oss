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

#import "DESystemSemanticVersionModel+JSON.h"

#import <Utils/DESafeAccess.h>

static NSString *const kJSONKeyMajor = @"major";
static NSString *const kJSONKeyMinor = @"minor";
static NSString *const kJSONKeyRevision = @"revision";

NS_ASSUME_NONNULL_BEGIN

@implementation DESystemSemanticVersionModel (JSON)

+ (nullable instancetype)fromJSON:(JSONObj *)jsonRaw withError:(NSError **)error
{
  JSONObj *const json = DESafeDictionary(jsonRaw); // Sanitize input

  return [[self alloc] initWithMajor:DESafeNumber(json[kJSONKeyMajor]).unsignedIntegerValue
                               minor:DESafeNumber(json[kJSONKeyMinor]).unsignedIntegerValue
                            revision:DESafeNumber(json[kJSONKeyRevision]).unsignedIntegerValue];
}

- (nullable JSONObj *)toJSONWithError:(NSError **)error
{
  return @{
    kJSONKeyMajor : @(self.major),
    kJSONKeyMinor : @(self.minor),
    kJSONKeyRevision : @(self.revision),
  };
}

@end

NS_ASSUME_NONNULL_END
