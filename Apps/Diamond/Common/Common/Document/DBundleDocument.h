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

#import <Common/DDocument.h>
#import <Utils/DDefines.h>

NS_ASSUME_NONNULL_BEGIN

@interface DBundleDocument : DDocument

D_INIT_AND_NEW_UNAVAILABLE

// Should remove this in the future, it's just becasue of the brokenness that is serialized
@property (nonatomic, strong) NSFileWrapper *fileWrapper;

- (nullable instancetype)initWithContentsOfURL:(NSURL *)url
                                      fileType:(NSString *)fileType
                                         error:(NSError **)outError NS_DESIGNATED_INITIALIZER;
- (nullable instancetype)initWithSerialized:(NSDictionary<NSString *, id> *)serialized
                                   fileType:(NSString *)fileType
                          preferredFilename:(nullable NSString *)preferredFilename
                               documentInfo:(nullable DDocumentInfoModel *)info
                          cacheDirectoryURL:(nullable NSURL *)cacheURL
                         existingDiamondURL:(nullable NSURL *)existingDiamondURL
                         existingOrigamiURL:(nullable NSURL *)existingOrigamiURL NS_UNAVAILABLE;

@end

NS_ASSUME_NONNULL_END
