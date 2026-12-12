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

#import <UIKit/UIKit.h>

NS_ASSUME_NONNULL_BEGIN

/// File helpers for Origami prototypes: `.diamond` bundles and `.origami` (zipped bundle) files.
@interface DVPrototypeFiles : NSObject

- (instancetype)init NS_UNAVAILABLE;
+ (instancetype)new NS_UNAVAILABLE;

/// A file to share: the `.origami` file itself, or a `.diamond` bundle zipped into a temporary `.origami` file.
+ (nullable NSURL *)shareableURLForPrototypeAtURL:(NSURL *)url
                                            error:(NSError *_Nullable *_Nullable)error
  NS_SWIFT_NAME(shareableURL(forPrototypeAt:));

/// Extracts the `.origami` and `.diamond` prototypes in a `.zip` archive into `directory` and returns them.
/// Entries outside the archive root and oversized entries are rejected.
+ (nullable NSArray<NSURL *> *)extractPrototypesFromArchiveAtURL:(NSURL *)archiveURL
                                                     toDirectory:(NSURL *)directory
                                                           error:(NSError *_Nullable *_Nullable)error
  NS_SWIFT_NAME(extractPrototypes(fromArchiveAt:toDirectory:));

/// The preview image Origami Studio stored in the document (`preview.png`), if any.
+ (nullable UIImage *)storedPreviewImageForPrototypeAtURL:(NSURL *)url
  NS_SWIFT_NAME(storedPreviewImage(forPrototypeAt:));

/// Renders the prototype's first frame off the main thread; calls back on the main queue.
+ (void)renderPreviewImageForPrototypeAtURL:(NSURL *)url
                                 completion:(void (^)(UIImage *_Nullable image))completion
  NS_SWIFT_NAME(renderPreviewImage(forPrototypeAt:completion:));

@end

NS_ASSUME_NONNULL_END
