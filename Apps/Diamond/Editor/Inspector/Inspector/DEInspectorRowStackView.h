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
#import <DEView/DEView.h>
#import <Utils/DDefines.h>
#import <ViewUtils/DESizable.h>

@class DEInspectorRow;

@protocol DEInspectorRow;

NS_ASSUME_NONNULL_BEGIN

D_FINAL_CLASS
@interface DEInspectorRowStackView : DEView <DESizable>

D_INIT_WITH_CODER_UNAVAILABLE

D_INIT_WITH_FRAME_UNAVAILABLE

- (instancetype)init NS_DESIGNATED_INITIALIZER;

@property (nonatomic, copy) NSArray<NSView<DEInspectorRow> *> *rows;

@property (nonatomic, assign) CGFloat minRowHeight;

- (void)addRow:(NSView<DEInspectorRow> *)row;

- (void)removeRow:(NSView<DEInspectorRow> *)row;

@end

NS_ASSUME_NONNULL_END
