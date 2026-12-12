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

#import "DESystemSemanticVersionModelBuilder.h"

#import <ComponentLibraryModel/DESystemSemanticVersionModel.h>
#import <DEReportObjC/DEReportObjC.h>

@implementation DESystemSemanticVersionModelBuilder {
  NSUInteger _major;
  NSUInteger _minor;
  NSUInteger _revision;
}

+ (instancetype)systemSemanticVersionModel
{
  return [self new];
}

+ (instancetype)systemSemanticVersionModelFromExistingSystemSemanticVersionModel:
  (DESystemSemanticVersionModel *)existingSystemSemanticVersionModel
{
  DEReportMustFixIfNil(existingSystemSemanticVersionModel,
                       @"Expected `existingSystemSemanticVersionModel` to be non-nil");
  DESystemSemanticVersionModelBuilder *builder = [self new];
  builder->_major = existingSystemSemanticVersionModel.major;
  builder->_minor = existingSystemSemanticVersionModel.minor;
  builder->_revision = existingSystemSemanticVersionModel.revision;
  return builder;
}

- (DESystemSemanticVersionModel *)build
{
  return [[DESystemSemanticVersionModel alloc] initWithMajor:_major minor:_minor revision:_revision];
}

- (instancetype)withMajor:(NSUInteger)major
{
  _major = major;
  return self;
}

- (instancetype)withMinor:(NSUInteger)minor
{
  _minor = minor;
  return self;
}

- (instancetype)withRevision:(NSUInteger)revision
{
  _revision = revision;
  return self;
}

@end
