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

#import <Foundation/Foundation.h>

#import <Model/DEFileMetadata.h>

@interface DEFileMetadata (Utils)

/// Returns default file metadata to start with for a document.
+ (instancetype)defaultFileMetadata;

/// Returns the file metadata updated for a duplicated file.
- (instancetype)metadataForDuplicatedFile;

/// Returns the file metadata updated for a created file.
- (instancetype)metadataForCreatedFile;

/// Returns the file metadata updated for an updated file.
- (instancetype)metadataForUpdatedFile;

/// Returns the file metadata updated with the current time as the created time.
- (instancetype)metadataWithCurrentCreatedTime;

+ (instancetype)metadataWithIdentifier:(NSString *)identifier
                           fileVersion:(NSUInteger)fileVersion
                  compatibilityVersion:(NSUInteger)compatibilityVersion
                 createdWithAppVersion:(NSString *)createdWithAppVersion
             lastUpdatedWithAppVersion:(NSString *)lastUpdatedWithAppVersion
                           createdTime:(NSTimeInterval)createdTime
                    previousIdentifier:(nullable NSString *)previousIdentifier;

- (NSDate *)fileCreateDate;

@end
