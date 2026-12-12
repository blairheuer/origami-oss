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

#import "DEPatchIndexPathModel.h"

@implementation DEPatchIndexPathModel {
  diamond::engine::PatchIndexPath _enginePatchIndexPath;
}

+ (instancetype)modelWithEnginePatchIndexPath:(const diamond::engine::PatchIndexPath &)enginePatchIndexPath
{
  DEPatchIndexPathModel *model = [[self alloc] init];
  if (!model) {
    return nil;
  }

  model->_enginePatchIndexPath = enginePatchIndexPath;

  return model;
}

- (DEIdentifier)legacyPatchID
{
  return _enginePatchIndexPath.legacyPatchID();
}

- (NSUInteger)lastLoopIndex
{
  return _enginePatchIndexPath.lastLoopIndex();
}

- (const diamond::engine::PatchIndexPath &)enginePatchIndexPath
{
  return _enginePatchIndexPath;
}

- (NSString *)description
{
  return [NSString stringWithFormat:@"<%@ %p>", self.class, self];
}

- (id)copyWithZone:(NSZone *)zone
{
  return self;
}

- (BOOL)isEqual:(id)object
{
  return [object isKindOfClass:[DEPatchIndexPathModel class]] && [object isEqualToPatchIndexPathModel:self];
}

- (BOOL)isEqualToPatchIndexPathModel:(DEPatchIndexPathModel *)other
{
  if (other == nil) {
    return NO;
  }

  if (other == self) {
    return YES;
  }

  return _enginePatchIndexPath == other->_enginePatchIndexPath;
}

- (NSUInteger)hash
{
  return _enginePatchIndexPath.hash();
}

@end
