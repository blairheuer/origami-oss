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

#import <Cocoa/Cocoa.h>
#import <Utils/DDefines.h>

@protocol DERecordReviewViewDelegate;

@interface DERecordReviewView : NSVisualEffectView

D_INIT_AND_NEW_UNAVAILABLE

D_INIT_WITH_CODER_UNAVAILABLE
D_INIT_WITH_FRAME_UNAVAILABLE

@property (nonatomic, readwrite, weak) id<DERecordReviewViewDelegate> delegate;

@property (nonatomic, readonly) BOOL trimming;
@property (nonatomic, readonly) BOOL useAsPreview;

- (instancetype)initWithVideoURL:(NSURL *)videoURL;

@end

@protocol DERecordReviewViewDelegate <NSObject>

- (void)recordReviewViewShouldCancel:(DERecordReviewView *)view;
- (void)recordReviewView:(DERecordReviewView *)view
      shouldSaveVideoURL:(NSURL *)videoURL
            useAsPreview:(BOOL)useAsPreview;
- (void)recordReviewView:(DERecordReviewView *)view
  shouldPostToPixelcloudVideoURL:(NSURL *)videoURL
                    useAsPreview:(BOOL)useAsPreview;

@end
