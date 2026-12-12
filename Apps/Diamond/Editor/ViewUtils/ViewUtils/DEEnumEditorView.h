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
#import <DYLayout/DYLayout.h>
#import <Utils/DDefines.h>

NS_ASSUME_NONNULL_BEGIN

@protocol DEEnumEditorViewDelegate;

/**
 Provides a generic view for editing/viewing enums in Origami
 Supports: Adding/Deleting items, renaming and re-arranging.
 If in layout, this can auto size to the number of displayed options
 */
@interface DEEnumEditorView : DEView <DYAutoSizableView>

D_INIT_AND_NEW_UNAVAILABLE
D_INIT_WITH_CODER_UNAVAILABLE
D_INIT_WITH_FRAME_UNAVAILABLE

/**
 Creates a new enum editor with initial enum options. This view can't have no options, and it won't allow you to
 delete the last item. If an empty array is passed then a single "Option" will be created

 @param options The options to show initially
 @param delegate The delegate to receive updates from the editor
 @return A new instance. The width won't be set with this constructor with the intention that this will be configured for a layout system.
 */
- (instancetype)initWithOptions:(NSArray<NSString *> *)options
                       delegate:(id<DEEnumEditorViewDelegate>)delegate NS_DESIGNATED_INITIALIZER;

@end

#pragma mark - Delegate

@protocol DEEnumEditorViewDelegate
// This can be used to help keep track of if a default option has changed indexes
- (void)enumEditorView:(DEEnumEditorView *)enumEditorView
  movedOptionFromIndex:(NSUInteger)fromIndex
               toIndex:(NSUInteger)toIndex;

- (void)enumEditorView:(DEEnumEditorView *)enumEditorView itemsChanged:(NSArray<NSString *> *)enumOptions;
@end

NS_ASSUME_NONNULL_END
