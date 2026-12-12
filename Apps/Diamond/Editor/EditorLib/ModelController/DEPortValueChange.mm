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

#import "DEPortValueChange.h"

NS_ASSUME_NONNULL_BEGIN

@implementation DEPortValueChange

- (instancetype)initWithPortID:(DEIdentifier)portID
                   valueBefore:(nullable DEValue *)valueBefore
                    valueAfter:(nullable DEValue *)valueAfter
{
  self = [super init];
  if (self) {
    _portID = portID;
    _valueBefore = valueBefore;
    _valueAfter = valueAfter;
  }
  return self;
}

- (NSString *)description
{
  return [NSString stringWithFormat:@"<%@: %p; portID: %llu; %@ -> %@>",
                                    self.class,
                                    self,
                                    static_cast<unsigned long long>(_portID),
                                    _valueBefore,
                                    _valueAfter];
}

@end

NS_ASSUME_NONNULL_END
