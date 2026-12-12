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
#import <PixelcloudCore/DEPixelcloudUploadDocumentProperties.h>

@class DEPixelcloudUploadResult;

NS_ASSUME_NONNULL_BEGIN

/// The recording that "Post to Pixelcloud…" uploads, as the editor exposes it to `DEPixelcloudProvider`.
@protocol DEPixelcloudRecordingHost <DEPixelcloudUploadDocumentProperties>

/// The window that alerts and the uploader sheets attach to.
- (nullable NSWindow *)parentWindow;

- (NSString *)documentIdentifier;

/// The short code of the post to revise, if the document was opened from or uploaded to Pixelcloud before.
- (nullable NSString *)shortCode;

- (NSArray<NSString *> *)tagsForSharing;

/// The file name of the video in the post.
- (NSString *)videoFileName;

/// Makes the video the preview of the document.
- (void)useVideoAsPreviewAtURL:(NSURL *)videoURL;

/// Writes a zipped copy of the document, which is posted with the video. `completion` is called with nil if that
/// fails.
- (void)zipDocumentWithCompletion:(void (^)(NSURL *_Nullable zipURL))completion;

/// Asks the user where to save the video instead of posting it.
- (void)saveVideoLocallyAtURL:(NSURL *)videoURL useAsPreview:(BOOL)useAsPreview;

/// Called on the main queue after a post is created or revised.
- (void)recordingUploadDidSucceedWithResult:(DEPixelcloudUploadResult *)result;

@end

NS_ASSUME_NONNULL_END
