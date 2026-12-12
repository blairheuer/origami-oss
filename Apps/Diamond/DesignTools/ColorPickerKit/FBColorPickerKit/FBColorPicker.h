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

@class FBColorChooserViewController;
@class FBColorPicker;

NS_ASSUME_NONNULL_BEGIN

@protocol FBColorPickerDelegate <NSObject>

#pragma mark - Document Colors

/// Returns the current list of document solid colors as RGBA dictionaries.
- (NSArray<NSDictionary *> *)documentColorsForColorPicker:(FBColorPicker *)picker;

/// Called when the user adds a new solid color to document colors from ColorKit.
- (void)colorPicker:(FBColorPicker *)picker didSaveDocumentColor:(NSColor *)color;

/// Called when the user deletes a solid color from document colors at the given index.
- (void)colorPicker:(FBColorPicker *)picker didDeleteDocumentColorAtIndex:(NSUInteger)index;

- (void)colorPicker:(FBColorPicker *)chooserView choseNewColor:(NSColor *)newColor;
@optional
- (void)colorPicker:(FBColorPicker *)chooserView selectedTabAtIndex:(NSNumber *)index;

@end

@interface FBColorPicker : NSObject

@property (nullable, nonatomic, weak) id<FBColorPickerDelegate> delegate;

- (instancetype)initWithTabs:(nullable NSArray<NSString *> *)tabTitles;

- (void)colorPicker:(nullable FBColorPicker *)chooserView
      choseNewColor:(NSColor *)newColor
         identifier:(NSString *)identifier
               name:(NSString *)name;

- (void)onTabChanged:(NSNumber *)tabSelectedIndex;

- (void)setColor:(NSColor *)color;

- (NSView *)colorPickerView;

- (FBColorChooserViewController *)colorViewController;

#pragma mark - Document Colors

/// Updates the document colors displayed in the ColorKit dropdown.
- (void)setDocumentColors:(NSArray<NSDictionary *> *)colors;

/// Called by FBColorChooserViewController when the user saves a document color from JS.
- (void)onSaveDocumentColor:(NSColor *)color;

/// Called by FBColorChooserViewController when the user deletes a document color from JS.
- (void)onDeleteDocumentColorAtIndex:(NSUInteger)index;

/// Refreshes the document colors from the delegate and updates the WebView.
- (void)refreshDocumentColors;

/// Enables or disables the Document colors feature in the ColorKit dropdown (based on DEPreferences gating)
- (void)setDocumentColorsEnabled:(BOOL)enabled;

@end

NS_ASSUME_NONNULL_END
