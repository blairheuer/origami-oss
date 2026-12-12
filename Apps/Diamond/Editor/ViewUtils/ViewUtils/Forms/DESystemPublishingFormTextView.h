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

#import <optional>

#import <Cocoa/Cocoa.h>
#import <Utils/DDefines.h>
#import <ViewUtils/DYFormTextView.h>

NS_ASSUME_NONNULL_BEGIN

/**
 * @abstract Multi-line text view
 *
 * @discussion A multiline text view component with padding that automatically will grow itself (if part of layout)
 * Use the nullable handlers to listen to various events.
 *
 * Subclass of @c DEFormTextView, but with additional features such as preventing pasting with text attributes.
 */
@interface DESystemPublishingFormTextView : DYFormTextView
D_INIT_AND_NEW_UNAVAILABLE
- (instancetype)initWithDelegate:(nullable id<DYFormTextViewDelegate>)delegate
                            text:(NSString *)text
                     placeholder:(NSString *)placeholder
                 onTextDidChange:(nullable void (^)(NSString *_Nonnull))onTextDidChangeHandler
                 onDidEndEditing:(nullable void (^)(NSString *_Nonnull))onDidEndEditingHandler
  NS_DESIGNATED_INITIALIZER;
- (instancetype)initWithText:(nullable NSString *)text
                 placeholder:(nullable NSString *)placeholder
             onTextDidChange:(nullable void (^)(NSString *))onTextDidChangeHandler
             onDidEndEditing:(nullable void (^)(NSString *))onDidEndEditingHandler NS_UNAVAILABLE;

@end

NS_ASSUME_NONNULL_END
