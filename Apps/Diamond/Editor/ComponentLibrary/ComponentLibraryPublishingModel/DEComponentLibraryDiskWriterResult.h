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

NS_ASSUME_NONNULL_BEGIN

/**
 * Represents the successful result of the pipeline that creates the .origami-system file
 */
D_FINAL_CLASS
NS_SWIFT_SENDABLE
@interface DEComponentLibraryDiskWriterResult : NSObject <NSCopying>

/**
 * The URL of the parent directory that will contain the .origami-system file on disk.
 */
@property (nonatomic, readonly, copy) NSURL *parentDirectoryURL;
/**
 * The URL pointing to the actual .origami-system file on disk.
 */
@property (nonatomic, readonly, copy) NSURL *origamiSystemFileURL;

D_INIT_AND_NEW_UNAVAILABLE

- (instancetype)initWithParentDirectoryURL:(NSURL *)parentDirectoryURL
                      origamiSystemFileURL:(NSURL *)origamiSystemFileURL NS_DESIGNATED_INITIALIZER NS_SWIFT_NONISOLATED;

@end

NS_ASSUME_NONNULL_END
