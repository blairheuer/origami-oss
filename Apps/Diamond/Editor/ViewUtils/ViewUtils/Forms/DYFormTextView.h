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

#import <AppKit/AppKit.h>
#import <DYDesktop/DYAutosizeTextView.h>
#import <DYLayout/DYLayout.h>
#import <Utils/DDefines.h>

NS_ASSUME_NONNULL_BEGIN

@class DYFormTextView;

@protocol DYFormTextViewDelegate <NSObject>

- (NSMenu *)formTextView:(DYFormTextView *)formTextView
                    menu:(NSMenu *)menu
                forEvent:(NSEvent *)event
                 atIndex:(NSUInteger)charIndex;

- (BOOL)formTextViewPerformActionForTab:(DYFormTextView *)formTextView;
- (BOOL)formTextViewPerformActionForBackTab:(DYFormTextView *)formTextView;

@end

/**
 * @abstract Multi-line text view
 *
 * @discussion A multiline text view component with padding that automatically will grow itself (if part of layout)
 * Use the nullable handlers to listen to various events.
 */
@interface DYFormTextView : DYAutosizeTextView <DYViewProtocol>

D_INIT_AND_NEW_UNAVAILABLE

- (instancetype)initWithText:(nullable NSString *)text
                 placeholder:(nullable NSString *)placeholder
             onTextDidChange:(nullable void (^)(NSString *))onTextDidChangeHandler
             onDidEndEditing:(nullable void (^)(NSString *))onDidEndEditingHandler NS_DESIGNATED_INITIALIZER;
- (instancetype)initWithFrame:(CGRect)frame textContainer:(nullable NSTextContainer *)textContainer NS_UNAVAILABLE;
D_INIT_WITH_CODER_UNAVAILABLE

- (void)setTextViewPadding:(CGVector)padding;

@property (nullable, nonatomic, weak) id<DYFormTextViewDelegate> formTextViewDelegate;

@end

NS_ASSUME_NONNULL_END
