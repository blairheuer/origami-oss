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

#import <EditorLib/DESystemBuilderOperation.h>
#import <Utils/DDefines.h>

NS_ASSUME_NONNULL_BEGIN

/**
 * @abstract Writes thumbnails to disk
 *
 * @discussion A .origami-system file is actully a package (otherwise called a folder)
 * that contains other files within it.
 * When the .origami-system file is being created, we use a series of @c NSOperations to write files to specified folders.
 * This operation is responsible for writing the thumbnail images to a folder named "thumbnails"
 * Other operations create the "patches" folder, "icons" folder, etc.
 */
@interface DESystemBuilderWriteThumbnailsOperation : DESystemBuilderOperation

D_INIT_AND_NEW_UNAVAILABLE

- (instancetype)initWithTempURL:(NSURL *)tempURL
                  thumbnailPath:(NSString *)thumbnailPath
                     makerModel:(DESystemMakerModel *)makerModel NS_DESIGNATED_INITIALIZER;
- (instancetype)initWithTempURL:(NSURL *)tempURL makerModel:(DESystemMakerModel *)makerModel NS_UNAVAILABLE;

@end

NS_ASSUME_NONNULL_END
