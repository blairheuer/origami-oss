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

#import <DEView/DEView.h>
#import <Utils/DDefines.h>

NS_ASSUME_NONNULL_BEGIN

@protocol DECollapsibleViewControllerHeaderViewProtocol

@property (nonatomic, readonly) CGFloat preferredHeight;

@end

@interface DECollapsibleViewControllerHeaderView : DEView <DECollapsibleViewControllerHeaderViewProtocol>

D_INIT_AND_NEW_UNAVAILABLE
- (instancetype)initWithFrame:(NSRect)frame NS_DESIGNATED_INITIALIZER;
- (nullable instancetype)initWithCoder:(NSCoder *)coder NS_UNAVAILABLE;

@property (nonatomic, readwrite, copy) NSString *title;
@property (nonatomic, assign) BOOL collapsed;
@property (nonatomic, assign) BOOL collapsingEnabled;
@property (nonatomic, assign) NSInteger section;

//! @abstract Used for adding target / actions for collapsing the view controller.
- (void)addTarget:(id)target action:(SEL)action;

@end

NS_ASSUME_NONNULL_END
