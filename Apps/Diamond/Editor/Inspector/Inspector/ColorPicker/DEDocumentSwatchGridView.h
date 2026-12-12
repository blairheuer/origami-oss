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

#import <DYDesktop/DYView.h>
#import <Utils/DDefines.h>

NS_ASSUME_NONNULL_BEGIN

@class DEDocumentSwatchGridView;
@class DEValue;

@protocol DEDocumentSwatchGridViewDelegate <NSObject>

// Swatch was selected - apply it to the current value.
- (void)swatchGridView:(DEDocumentSwatchGridView *)view didSelectSwatchAtIndex:(NSUInteger)index;

// Swatch was deleted.
- (void)swatchGridView:(DEDocumentSwatchGridView *)view didRequestDeleteSwatchAtIndex:(NSUInteger)index;

// Current value is added to document.
- (void)swatchGridViewDidRequestAddSwatch:(DEDocumentSwatchGridView *)view;

@end

D_FINAL_CLASS
@interface DEDocumentSwatchGridView : DYView

D_INIT_AND_NEW_UNAVAILABLE
D_INIT_WITH_CODER_UNAVAILABLE
D_INIT_WITH_NIB_NAME_UNAVAILABLE

- (instancetype)initWithFrame:(NSRect)frameRect NS_DESIGNATED_INITIALIZER;

@property (nonatomic, weak) id<DEDocumentSwatchGridViewDelegate> delegate;

- (void)setSwatches:(NSArray<DEValue *> *)swatches;

@property (nonatomic, assign) NSUInteger selectedIndex;
@property (nonatomic, readonly) CGFloat preferredHeight;

@end

NS_ASSUME_NONNULL_END
