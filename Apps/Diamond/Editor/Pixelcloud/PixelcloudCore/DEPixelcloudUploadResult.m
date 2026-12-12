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

#import "DEPixelcloudUploadResult.h"

NS_ASSUME_NONNULL_BEGIN

@implementation DEPixelcloudUploadResult

- (instancetype)initWithPostURL:(nullable NSURL *)postURL
                    revisedPost:(BOOL)revisedPost
                  artboardCount:(NSUInteger)artboardCount
                     totalBytes:(NSInteger)totalBytes
                      totalTime:(NSTimeInterval)totalTime
                     uploadType:(FBPXAnalyticsUploadType)uploadType
{
  self = [super init];
  if (!self) {
    return nil;
  }

  _postURL = [postURL copy];
  _revisedPost = revisedPost;
  _artboardCount = artboardCount;
  _totalBytes = totalBytes;
  _totalTime = totalTime;
  _uploadType = uploadType;

  return self;
}

@end

NS_ASSUME_NONNULL_END
