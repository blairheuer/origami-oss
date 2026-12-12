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

#import <AppKit/NSStackView.h>
#import <Utils/DDefines.h>

NS_ASSUME_NONNULL_BEGIN

@class DDocumentInfoModel;
@class DEDocumentInfoView;

@protocol DEDocumentInfoViewDelegate <NSObject>
- (void)documentInfoViewDidFinish:(DEDocumentInfoView *)view;
- (void)documentInfoViewDidCancel:(DEDocumentInfoView *)view;
@end

D_FINAL_CLASS
@interface DEDocumentInfoView : NSStackView

D_INIT_AND_NEW_UNAVAILABLE
D_INIT_WITH_CODER_AND_FRAME_UNAVAILABLE

- (instancetype)initWithModel:(DDocumentInfoModel *)model
                     delegate:(id<DEDocumentInfoViewDelegate>)delegate NS_DESIGNATED_INITIALIZER;

/// A video file chosen in the sheet, which the document still has to copy in.
@property (nullable, nonatomic, readonly, copy) NSURL *chosenPreviewVideoURL;

/// Applies the sheet's text, image and cleared video to `model`. Returns `model` when nothing changed.
- (DDocumentInfoModel *)updatedModelFromModel:(DDocumentInfoModel *)model;
- (void)stopPlayback;

@end

NS_ASSUME_NONNULL_END
