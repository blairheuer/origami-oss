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

#import <EditorLib/DYSystemPublishingFormRowView.h>
#import <Utils/DDefines.h>
#import <ViewUtils/DYFormTextView.h>

NS_ASSUME_NONNULL_BEGIN

@class DESystemPublishingFormTextView;
@class DESystemPublishingTextViewFormRowView;

@protocol DESystemPublishingTextViewFormRowViewDelegate <DYFormTextViewDelegate>
- (void)systemPublishingFormRowView:(DESystemPublishingTextViewFormRowView *)formRowView
      textViewRequestedLinkAddition:(NSRange)range;
@end

@interface DESystemPublishingTextViewFormRowView : DYSystemPublishingFormRowView

D_INIT_AND_NEW_UNAVAILABLE
D_INIT_WITH_CODER_UNAVAILABLE
D_INIT_WITH_FRAME_UNAVAILABLE

- (instancetype)initTextViewWithDelegate:(nullable id<DESystemPublishingTextViewFormRowViewDelegate>)delegate
                                   label:(NSString *)label
                             currentText:(NSString *)currentText
                             placeholder:(NSString *)placeholder
                       textViewMinHeight:(std::optional<CGFloat>)textViewMinHeight
                                onChange:(void (^)(NSString *))onChange NS_DESIGNATED_INITIALIZER;
- (instancetype)initWithLabel:(NSString *)label type:(DYSystemPublishingFormRowViewType)type NS_UNAVAILABLE;

@property (nonatomic, readonly) DESystemPublishingFormTextView *textView;

@end

NS_ASSUME_NONNULL_END
