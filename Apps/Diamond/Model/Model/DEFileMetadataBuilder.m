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

#import "DEFileMetadataBuilder.h"

#import <DEReportObjC/DEReportObjC.h>
#import <Model/DEFileMetadata.h>

NS_ASSUME_NONNULL_BEGIN

@implementation DEFileMetadataBuilder {
  NSString *_identifier;
  NSUInteger _fileVersion;
  NSUInteger _compatibilityVersion;
  NSString *_Nullable _createdWithAppVersion;
  NSString *_Nullable _lastUpdatedWithAppVersion;
  NSTimeInterval _createdTime;
  NSString *_Nullable _previousIdentifier;
}

+ (instancetype)fileMetadataFromExistingFileMetadata:(DEFileMetadata *)existingFileMetadata
{
  DEReportMustFixIfNil(existingFileMetadata, @"Expected `existingFileMetadata` to be non-nil");
  DEFileMetadataBuilder *builder = [[DEFileMetadataBuilder alloc] initWithIdentifier:existingFileMetadata.identifier];
  builder->_fileVersion = existingFileMetadata.fileVersion;
  builder->_compatibilityVersion = existingFileMetadata.compatibilityVersion;
  builder->_createdWithAppVersion = [existingFileMetadata.createdWithAppVersion copy];
  builder->_lastUpdatedWithAppVersion = [existingFileMetadata.lastUpdatedWithAppVersion copy];
  builder->_createdTime = existingFileMetadata.createdTime;
  builder->_previousIdentifier = [existingFileMetadata.previousIdentifier copy];
  return builder;
}

- (instancetype)initWithIdentifier:(NSString *)identifier
{
  DEReportMustFixIfNil(identifier, @"Expected `identifier` to be non-nil");
  self = [super init];
  if (self) {
    _identifier = [identifier copy];
  }
  return self;
}

- (DEFileMetadata *)build
{
  return [[DEFileMetadata alloc] initWithIdentifier:_identifier
                                        fileVersion:_fileVersion
                               compatibilityVersion:_compatibilityVersion
                              createdWithAppVersion:_createdWithAppVersion
                          lastUpdatedWithAppVersion:_lastUpdatedWithAppVersion
                                        createdTime:_createdTime
                                 previousIdentifier:_previousIdentifier];
}

- (instancetype)withIdentifier:(NSString *)identifier
{
  DEReportMustFixIfNil(identifier, @"Expected `identifier` to be non-nil");
  _identifier = [identifier copy];
  return self;
}

- (instancetype)withFileVersion:(NSUInteger)fileVersion
{
  _fileVersion = fileVersion;
  return self;
}

- (instancetype)withCompatibilityVersion:(NSUInteger)compatibilityVersion
{
  _compatibilityVersion = compatibilityVersion;
  return self;
}

- (instancetype)withCreatedWithAppVersion:(nullable NSString *)createdWithAppVersion
{
  _createdWithAppVersion = [createdWithAppVersion copy];
  return self;
}

- (instancetype)withLastUpdatedWithAppVersion:(nullable NSString *)lastUpdatedWithAppVersion
{
  _lastUpdatedWithAppVersion = [lastUpdatedWithAppVersion copy];
  return self;
}

- (instancetype)withCreatedTime:(NSTimeInterval)createdTime
{
  _createdTime = createdTime;
  return self;
}

- (instancetype)withPreviousIdentifier:(nullable NSString *)previousIdentifier
{
  _previousIdentifier = [previousIdentifier copy];
  return self;
}

@end

NS_ASSUME_NONNULL_END
