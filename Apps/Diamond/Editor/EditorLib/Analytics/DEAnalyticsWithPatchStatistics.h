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

#import <EditorAnalytics/DEFalcoAnalytics.h>
#import <Model/DEFileMetadata.h>
#import <Utils/DDefines.h>

@class DEModelController;

NS_ASSUME_NONNULL_BEGIN

@interface DEAnalyticsWithPatchStatistics : NSObject

D_INIT_AND_NEW_UNAVAILABLE

- (instancetype)initWithModelController:(DEModelController *)modelController NS_DESIGNATED_INITIALIZER;

- (void)updateCompositionMetadata:(DEFileMetadata *)fileMetadata;

- (void)trackCompositionOpened:(NSString *)deviceName;

- (void)trackSavedComposition:(NSString *)deviceName;

- (void)trackSavedAsComposition:(NSString *)deviceName
  previousPrototypeTotalActiveTimeSpent:(NSTimeInterval)previousPrototypeTotalActiveTimeSpent;

- (void)trackPixelcloudNewPostSucceeded:(FBPXAnalyticsUploadType)uploadType
                                postURL:(nullable NSURL *)postURL
                       numberOfArboards:(nullable NSNumber *)artboards
                             totalBytes:(NSInteger)totalBytes
                              totalTime:(CFTimeInterval)time;

- (void)trackPixelcloudRevisePostSucceeded:(FBPXAnalyticsUploadType)uploadType
                                   postURL:(nullable NSURL *)postURL
                         numberOfArtboards:(nullable NSNumber *)artboards
                                totalBytes:(NSInteger)totalBytes
                                 totalTime:(CFTimeInterval)time;

- (void)trackRecordingSaveToFileSucceeded;

- (void)trackRecordingRecordSuccededWithSource:(NSString *)source;

- (void)trackRecordingWindowOpened;

@end

NS_ASSUME_NONNULL_END
