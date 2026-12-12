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

#import "DResourceReference.h"

NS_ASSUME_NONNULL_BEGIN

@implementation DResourceReference

+ (instancetype)newWithResourceReference:(diamond::engine::ResourceReference)resourceReference
{
  DResourceReference *rr = [[self alloc] init];
  if (!rr) {
    return nil;
  }

  rr->_resourceReference = resourceReference;

  return rr;
}

- (diamond::engine::Type)type
{
  return _resourceReference.type;
}

- (diamond::engine::ID)identifier
{
  return _resourceReference.identifier;
}

@end

NS_ASSUME_NONNULL_END
