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

#import <Utils/DDefines.h>

@class DESystemInfoModel;

NS_ASSUME_NONNULL_BEGIN

/**
 * Information about the installation of a library.
 */
D_FINAL_CLASS
@interface DEComponentStoreLibraryInstallation : NSObject <NSCopying>

/**
 * The unique identifier of the library.
 */
@property (nonatomic, readonly, copy) NSString *systemID;
/**
 * The local file system URL for the installation.
 */
@property (nonatomic, readonly, copy) NSURL *url;
/**
 * The system info model stored inside the library.
 */
@property (nonatomic, readonly, copy) DESystemInfoModel *info;
/**
 * Whether the library is enabled or disabled.
 */
@property (nonatomic, readonly) BOOL enabled;

D_INIT_AND_NEW_UNAVAILABLE

/**
 * @param systemID The unique identifier of the library.
 * @param url The local file system URL for the installation.
 * @param info The system info model stored inside the library.
 * @param enabled Whether the library is enabled or disabled.
 */
- (instancetype)initWithSystemID:(NSString *)systemID
                             url:(NSURL *)url
                            info:(DESystemInfoModel *)info
                         enabled:(BOOL)enabled NS_DESIGNATED_INITIALIZER NS_SWIFT_NONISOLATED;

@end

NS_ASSUME_NONNULL_END
