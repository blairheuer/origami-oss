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

#import <AppKit/AppKit.h>
#import <PixelcloudCore/DEPixelcloudFiles.h>
#import <PixelcloudCore/DEPixelcloudUploadDocumentProperties.h>

@class DEPixelcloudArtboard;
@class DEPixelcloudUploadResult;

NS_ASSUME_NONNULL_BEGIN

/// The document that the toolbar Pixelcloud button uploads, as the editor exposes it to `DEPixelcloudProvider`.
@protocol DEPixelcloudShareHost <DEPixelcloudUploadDocumentProperties>

/// The window that alerts and the uploader sheets attach to.
- (nullable NSWindow *)parentWindow;

/// Whether the document has a file on disk. Only saved documents can be uploaded.
- (BOOL)isDocumentSaved;

/// Saves the document, which may ask the user where to save it.
- (void)saveDocument;

- (nullable NSString *)documentIdentifier;

/// The short code of the post to revise, if the document was opened from or uploaded to Pixelcloud before.
- (nullable NSString *)prefilledShortCode;

- (NSArray<NSString *> *)tagsForSharing;

/// Writes a zipped copy of the document. `completion` is called on the main queue with the copy, or with nil after
/// the error is shown to the user.
- (void)prepareCompositionWithCompletion:(void (^)(NSURL *_Nullable compositionURL))completion;

/// The artboards the user can pick for the post.
- (NSArray<DEPixelcloudArtboard *> *)artboards;

/// Generates the spec kit files for the selected artboards and states, or all of them when nil.
- (void)filesWithFileName:(NSString *)fileName
  selectedArtboardsAndStates:(nullable NSArray<NSNumber *> *)selectedArtboardsAndStates
                  completion:(void (^)(DEPixelcloudFiles *_Nullable files))completion;

/// Called on the main queue after a post is created or revised.
- (void)uploadDidSucceedWithResult:(DEPixelcloudUploadResult *)result;

@end

NS_ASSUME_NONNULL_END
