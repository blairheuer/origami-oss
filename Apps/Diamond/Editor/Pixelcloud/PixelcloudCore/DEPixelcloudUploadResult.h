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

#import <EditorAnalytics/DEFalcoAnalyticsTypes.h>
#import <Utils/DDefines.h>

NS_ASSUME_NONNULL_BEGIN

/// A Pixelcloud post that was created or revised.
D_FINAL_CLASS
@interface DEPixelcloudUploadResult : NSObject

/// Nil when Pixelcloud returns no URL for the post.
@property (nullable, nonatomic, readonly, copy) NSURL *postURL;
@property (nonatomic, readonly, assign) BOOL revisedPost;
@property (nonatomic, readonly, assign) NSUInteger artboardCount;
@property (nonatomic, readonly, assign) NSInteger totalBytes;
@property (nonatomic, readonly, assign) NSTimeInterval totalTime;
@property (nonatomic, readonly, assign) FBPXAnalyticsUploadType uploadType;

D_INIT_AND_NEW_UNAVAILABLE

- (instancetype)initWithPostURL:(nullable NSURL *)postURL
                    revisedPost:(BOOL)revisedPost
                  artboardCount:(NSUInteger)artboardCount
                     totalBytes:(NSInteger)totalBytes
                      totalTime:(NSTimeInterval)totalTime
                     uploadType:(FBPXAnalyticsUploadType)uploadType NS_DESIGNATED_INITIALIZER;

@end

NS_ASSUME_NONNULL_END
