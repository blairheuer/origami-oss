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

#import <AppKit/AppKit.h>
#import <DYDesktop/DYAutosizeTextView.h>
#import <DYLayout/DYContainer.h>
#import <Utils/DDefines.h>

NS_ASSUME_NONNULL_BEGIN
/// Creates a DYNode with an NSTextView that is managed by DYLayout.
@interface DYTextViewNode : DYNode

- (instancetype)initWithView:(id<DYViewProtocol>)view D_NOT_DESIGNATED_INITIALIZER;
+ (instancetype)newWithView:(id<DYViewProtocol>)view D_NOT_DESIGNATED_INITIALIZER;
+ (instancetype)newWithTextView:(__kindof DYAutosizeTextView *)textView;
- (instancetype)init;
- (instancetype)initWithTextView:(__kindof DYAutosizeTextView *)textView NS_DESIGNATED_INITIALIZER;

@property (nonatomic, readonly) __kindof DYAutosizeTextView *textView;

@end

NS_ASSUME_NONNULL_END
