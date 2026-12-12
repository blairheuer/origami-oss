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

@protocol DECodeEditorTheme;
@class DECodeEditorView;
@class NSScrollView;

NS_ASSUME_NONNULL_BEGIN

/**
 Custom view to show line numbers in the code editor LHS gutter.
 Derived from https://github.com/yichizhang/NSTextView-LineNumberView (MIT, notice in the implementation file).
 */
@interface DECodeEditorLineNumberRuler : NSRulerView
D_INIT_AND_NEW_UNAVAILABLE

// This defaults to NO, but when YES the line numbers will be centered by the line height
// e.g. for JSON if you do a heading the font size could change and make a larger line.
@property (nonatomic, readonly, assign) BOOL verticallyCenterLineNumbersByLineHeight;

- (instancetype)initWithCodeEditorView:(DECodeEditorView *)codeEditorView
                                 theme:(id<DECodeEditorTheme>)theme NS_DESIGNATED_INITIALIZER;

- (void)setupInScrollView:(NSScrollView *)scrollView;

D_INIT_WITH_CODER_UNAVAILABLE
- (instancetype)initWithScrollView:(nullable NSScrollView *)scrollView
                       orientation:(NSRulerOrientation)orientation D_NOT_DESIGNATED_INITIALIZER;

@end

NS_ASSUME_NONNULL_END
