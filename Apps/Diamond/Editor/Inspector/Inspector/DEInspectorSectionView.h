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

#import <DEView/DEView.h>
#import <Utils/DDefines.h>
#import <ViewUtils/DESizable.h>

@class DEInspectorRowStackView;

@protocol DEInspectorRow;

NS_ASSUME_NONNULL_BEGIN

@protocol DEInspectorSectionViewDelegate;

/**
 Inspector sections have a stack of rows (showing values) and an optional header/title bar.
 This could be a little cleaner if there were 2 types: with/without header, b/c headless
 sections should not be collapsible.
 */
D_FINAL_CLASS
@interface DEInspectorSectionView : DEView <DESizable>

D_INIT_WITH_CODER_UNAVAILABLE

D_INIT_WITH_FRAME_UNAVAILABLE

- (instancetype)init NS_DESIGNATED_INITIALIZER;

@property (nullable, nonatomic, weak) id<DEInspectorSectionViewDelegate> delegate;

@property (nonatomic, readonly, strong) DEInspectorRowStackView *stackView;

@property (nonatomic, assign) BOOL hasHeader;

@property (nonatomic, assign) BOOL expanded;

@property (nonatomic, assign) NSEdgeInsets contentInsets;

@property (nonatomic, copy) NSString *title;

- (void)addRow:(NSView<DEInspectorRow> *)row;

- (void)setRows:(NSArray<NSView<DEInspectorRow> *> *)rows;

@end

@protocol DEInspectorSectionViewDelegate <NSObject>
- (void)onArrowClickInSection:(DEInspectorSectionView *)section;
@end

NS_ASSUME_NONNULL_END
