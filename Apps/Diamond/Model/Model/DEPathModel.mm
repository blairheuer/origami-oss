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

#import "DEPathModel.h"

@implementation DEPathModel {
  diamond::engine::Path _enginePath;
}

+ (instancetype)modelWithEnginePath:(const diamond::engine::Path &)enginePath
{
  DEPathModel *model = [[self alloc] init];
  if (!model) {
    return nil;
  }

  model->_enginePath = enginePath;

  return model;
}

- (const diamond::engine::Path &)enginePath
{
  return _enginePath;
}

- (NSString *)description
{
  return [NSString stringWithFormat:@"<%@ %p: elements:%lu>", self.class, self, _enginePath.elements.size()];
}

- (id)copyWithZone:(NSZone *)zone
{
  return self;
}

- (BOOL)isEqual:(id)object
{
  return [object isKindOfClass:[DEPathModel class]] && [object isEqualToPathModel:self];
}

- (BOOL)isEqualToPathModel:(DEPathModel *)other
{
  return other == self || _enginePath == other->_enginePath;
}

@end
