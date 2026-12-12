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

#import "DERecordSourceConfig.h"

@class DEDeviceInfo;
@class DEViewerView;

NS_ASSUME_NONNULL_BEGIN

D_FINAL_CLASS
@interface DEMovieFileScreenRecorder : NSObject

D_INIT_AND_NEW_UNAVAILABLE

- (instancetype)initWithViewerView:(DEViewerView *)viewerView
                            device:(DEDeviceInfo *)device
                      sourceConfig:(const DERecordSourceConfig &)sourceConfig NS_DESIGNATED_INITIALIZER;

/// Call to setup for recording.
- (void)prepareForRecording:(void (^)(NSError *_Nullable error))completionBlock;

/// Call immediately before startCaptureToURL: which is called after a delay.
- (void)willStartCapture;

/// Call to begin capturing.
- (void)startCaptureToURL:(NSURL *)outputURL;

/// Call to end capturing.
- (void)completeCaptureWithCompletion:(void (^)(NSError *_Nullable error, NSURL *_Nullable fileURL))completion;

@end

NS_ASSUME_NONNULL_END
