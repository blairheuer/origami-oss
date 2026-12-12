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

#import "DEMCPEditResult.h"

NS_ASSUME_NONNULL_BEGIN

@implementation DEMCPEditResult

- (instancetype)initWithValue:(nullable id)value errorMessage:(nullable NSString *)errorMessage
{
  self = [super init];
  if (self) {
    _value = value;
    _errorMessage = [errorMessage copy];
  }
  return self;
}

+ (instancetype)resultWithValue:(id)value
{
  return [[self alloc] initWithValue:value errorMessage:nil];
}

+ (instancetype)resultWithErrorMessage:(NSString *)errorMessage
{
  return [[self alloc] initWithValue:nil errorMessage:errorMessage];
}

@end

NS_ASSUME_NONNULL_END
