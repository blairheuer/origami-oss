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

#import "DEFileMetadata+Utils.h"

#import <Model/DEFileMetadataBuilder.h>
#import <Utils/DBuildInfo.h>
#import <diamond/foundation/defs.h>

@implementation DEFileMetadata (Utils)

static NSString *_generateFileMetadataIdentifier(void)
{
  return [NSUUID UUID].UUIDString;
}

static NSTimeInterval _currentTime(void)
{
  return [NSDate date].timeIntervalSince1970;
}

+ (instancetype)defaultFileMetadata
{
  return [DEFileMetadata metadataWithIdentifier:_generateFileMetadataIdentifier()
                                    fileVersion:diamond::engine::OrigamiFileVersionCurrent
                           compatibilityVersion:diamond::engine::OrigamiFileVersionOldestThatCanOpenThisFile
                          createdWithAppVersion:DBuildInfo.appVersionString
                      lastUpdatedWithAppVersion:DBuildInfo.appVersionString
                                    createdTime:_currentTime()
                             previousIdentifier:nil];
}

- (instancetype)metadataForDuplicatedFile
{
  auto *const builder = [DEFileMetadataBuilder fileMetadataFromExistingFileMetadata:self];
  [builder withIdentifier:_generateFileMetadataIdentifier()];
  [builder withPreviousIdentifier:self.identifier];
  [builder withLastUpdatedWithAppVersion:DBuildInfo.appVersionString];
  [builder withCreatedTime:_currentTime()];
  return [builder build];
}

- (instancetype)metadataForCreatedFile
{
  auto *const builder = [DEFileMetadataBuilder fileMetadataFromExistingFileMetadata:self];
  [builder withCreatedWithAppVersion:DBuildInfo.appVersionString];
  [builder withLastUpdatedWithAppVersion:DBuildInfo.appVersionString];
  [builder withCreatedTime:_currentTime()];
  return [builder build];
}

- (instancetype)metadataForUpdatedFile
{
  auto *const builder = [DEFileMetadataBuilder fileMetadataFromExistingFileMetadata:self];
  [builder withLastUpdatedWithAppVersion:DBuildInfo.appVersionString];
  return [builder build];
}

- (instancetype)metadataWithCurrentCreatedTime
{
  auto *const builder = [DEFileMetadataBuilder fileMetadataFromExistingFileMetadata:self];
  [builder withCreatedTime:_currentTime()];
  return [builder build];
}

+ (instancetype)metadataWithIdentifier:(NSString *)identifier
                           fileVersion:(NSUInteger)fileVersion
                  compatibilityVersion:(NSUInteger)compatibilityVersion
                 createdWithAppVersion:(NSString *)createdWithAppVersion
             lastUpdatedWithAppVersion:(NSString *)lastUpdatedWithAppVersion
                           createdTime:(NSTimeInterval)createdTime
                    previousIdentifier:(nullable NSString *)previousIdentifier
{
  return [[self alloc] initWithIdentifier:identifier
                              fileVersion:fileVersion
                     compatibilityVersion:compatibilityVersion
                    createdWithAppVersion:createdWithAppVersion
                lastUpdatedWithAppVersion:lastUpdatedWithAppVersion
                              createdTime:createdTime
                       previousIdentifier:previousIdentifier];
}

- (NSDate *)fileCreateDate
{
  return [NSDate dateWithTimeIntervalSince1970:self.createdTime];
}

@end
