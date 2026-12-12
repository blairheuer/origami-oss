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

#import <WebKit/WebKit.h>

#import <AppKit/AppKit.h>

@class DEPixelcloudUploadWarning;
@protocol DPixelcloudFileURLResolver;
@protocol DEPixelcloudRecordingHost;
@protocol DEPixelcloudShareHost;

NS_ASSUME_NONNULL_BEGIN

/// What the editor can do with Pixelcloud. Only Internal builds register one, through `DEPixelcloud`.
@protocol DEPixelcloudProvider <NSObject>

/// Registers the handler that loads `px://SHORT_CODE` links. WebKit requires this before the web view is created.
- (void)registerURLSchemeHandlerWithConfiguration:(WKWebViewConfiguration *)configuration;

/// Lets `webView` load Pixelcloud files.
- (void)provisionWebView:(WKWebView *)webView;

/// Looks up the media of the Pixelcloud post with `shortCode`. `handler` is called on a background queue, once for
/// each media file of the post, and not at all when the lookup fails or the post has no media.
- (void)mediaURLsForShortCode:(NSString *)shortCode handler:(void (^)(NSString *mediaURL))handler;

/// Resolves the Pixelcloud frame links that open remote compositions.
- (id<DPixelcloudFileURLResolver>)downloadURLResolver;

/// The image, label, and tooltip of the toolbar button that uploads the document.
- (NSImage *)toolbarImage;
- (NSString *)toolbarLabel;
- (NSString *)toolbarToolTip;

/// Uploads the document of `host` to Pixelcloud, after checking the connection and asking the user to save it if
/// needed. Does nothing while an upload for the same `host` is in progress.
- (void)shareDocumentWithHost:(id<DEPixelcloudShareHost>)host;

/// The title of the review sheet button that posts a recording.
- (NSString *)recordingUploadButtonTitle;

/// Checks whether a recording can be posted. `completion` is called on the main queue with a warning for the record
/// settings window, or with nil when there is nothing to warn about.
- (void)checkRecordingUploadWithCompletion:(void (^)(DEPixelcloudUploadWarning *_Nullable warning))completion;

/// Posts the video at `videoURL` with the document of `host`, after checking the connection. Does nothing while an
/// upload for the same `host` is in progress.
- (void)uploadRecordingAtURL:(NSURL *)videoURL useAsPreview:(BOOL)useAsPreview host:(id<DEPixelcloudRecordingHost>)host;

@end

NS_ASSUME_NONNULL_END
