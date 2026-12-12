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

@protocol DEJOpaqueValueProvider;

NS_ASSUME_NONNULL_BEGIN

@class DEJVisualJSONEditorController;

@protocol DEJVisualJSONEditorDelegate <NSObject>

/// Called when the user begins editing the JSON document.
- (void)visualJSONEditorDidBeginEditing:(DEJVisualJSONEditorController *)editor;

/// Called when the user edits the JSON document.
- (void)visualJSONEditorDidEdit:(DEJVisualJSONEditorController *)editor;

/// Called when the user finishes editing the JSON document.
- (void)visualJSONEditorDidEndEditing:(DEJVisualJSONEditorController *)editor;

/// Called when the user switches tabs in the editor.
- (void)visualJSONEditor:(DEJVisualJSONEditorController *)editor didSelectTabAtIndex:(NSUInteger)index;

@end

/// A reusable view controller that provides both a Table view and a Text view
/// for editing JSON documents, with tab-based switching between the two.
///
/// Use this controller to embed a full-featured JSON editor in any context.
/// Set JSON content via `jsonString` or `jsonObject`, and receive edit
/// callbacks through the `delegate`.
@interface DEJVisualJSONEditorController : NSViewController

/// The delegate for receiving edit callbacks.
@property (nullable, nonatomic, weak) id<DEJVisualJSONEditorDelegate> delegate;

/// Whether the editor is in read-only mode.
@property (nonatomic, getter=isReadOnly, assign) BOOL readOnly;

/// The current JSON content as a string.
@property (nullable, nonatomic, copy) NSString *jsonString;

/// The current JSON content as a parsed Foundation object (NSDictionary, NSArray, etc.).
/// Returns nil if the document is empty or cannot be serialized.
@property (nullable, nonatomic, strong) id jsonObject;

/// The currently selected tab index. 0 = Table, 1 = Text.
/// Set this before the view loads to choose the initial tab.
@property (nonatomic, assign) NSUInteger selectedTabIndex;

/// Provider for rendering opaque (non-JSON) values in the outline view.
/// Set this before or after setting jsonObject. The host app (e.g., Origami) implements
/// DEJOpaqueValueProvider to supply thumbnails, labels, and icons for opaque types.
@property (nullable, nonatomic, weak) id<DEJOpaqueValueProvider> opaqueValueProvider;

@end

NS_ASSUME_NONNULL_END
