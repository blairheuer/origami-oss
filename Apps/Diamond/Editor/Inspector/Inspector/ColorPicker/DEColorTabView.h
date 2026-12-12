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
#import <DEView/DEView.h>
#import <DYDesktop/DYView.h>
#import <Utils/DDefines.h>

NS_ASSUME_NONNULL_BEGIN

@class DEColorTabItem;

@protocol DEColorTabViewDelegate <NSObject>

- (void)tabItemSelected:(DEColorTabItem *)tabItem atIndex:(NSUInteger)index;

@end

D_FINAL_CLASS
@interface DEColorTabView : DYView

D_INIT_AND_NEW_UNAVAILABLE
D_INIT_WITH_CODER_UNAVAILABLE
D_INIT_WITH_NIB_NAME_UNAVAILABLE

- (instancetype)initWithFrame:(NSRect)frame tabItems:(NSArray<DEColorTabItem *> *)items NS_DESIGNATED_INITIALIZER;
D_INIT_WITH_FRAME_UNAVAILABLE

@property (nonatomic, weak) id<DEColorTabViewDelegate> delegate;
@property (nonatomic, assign) NSUInteger indexSelected;
@property (nullable, nonatomic, copy) NSColor *tintColor;

@end

NS_ASSUME_NONNULL_END
