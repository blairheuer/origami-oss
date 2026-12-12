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

NS_ASSUME_NONNULL_BEGIN

@class DEColorPickerController;
@class DETypeInfo;
@class DEValue;

/// Protocol for document color operations.
/// Implemented by DEEditor to provide access to document-level color/gradient storage.
@protocol DEDocumentColorProvider <NSObject>

/// Returns the array of document gradients for display in the swatch grid.
- (NSArray<DEValue *> *)documentGradients;

/// Saves a gradient to document swatches.
- (void)saveDocumentGradient:(DEValue *)gradientValue;

/// Deletes a gradient from document swatches at the given index.
- (void)deleteDocumentGradientAtIndex:(NSUInteger)index;

/// Returns the array of document solid colors for display in the swatch grid.
- (NSArray<DEValue *> *)documentColors;

/// Saves a solid color to document swatches.
- (void)saveDocumentColor:(DEValue *)colorValue;

/// Deletes a solid color from document swatches at the given index.
- (void)deleteDocumentColorAtIndex:(NSUInteger)index;

@end

@protocol DEPopoverColorPickerDelegate <NSObject>

- (void)colorChanged:(DEColorPickerController *)control color:(NSColor *)color;

@end

@protocol DEPopoverGradientColorPickerDelegate <DEPopoverColorPickerDelegate>

- (void)gradientColorChanged:(DEColorPickerController *)control value:(DEValue *)value;

/// Returns the provider for document color operations (save/delete/get gradients).
- (nullable id<DEDocumentColorProvider>)documentColorProviderForColorPicker:(DEColorPickerController *)control;

@end

@interface DEColorPickerController : NSViewController

D_INIT_AND_NEW_UNAVAILABLE
D_INIT_WITH_CODER_UNAVAILABLE

+ (instancetype)sharedColorPicker;

@property (nonatomic, weak) id<DEPopoverColorPickerDelegate> delegate;
@property (nonatomic, weak) NSPopover *popover;
@property (nonatomic, copy) NSColor *color;
@property (nullable, nonatomic, copy) DEValue *gradientValue;

/// Unified setter: inspects the gradient type to select the correct tab.
/// Solid colors (GradientColorType::NONE) select the Solid tab; real gradients select the Gradient tab.
@property (nullable, nonatomic, copy) DEValue *value;

/// Type info for the color port. Used to determine the type of picker (solid-only versus standard) to show.
@property (nullable, nonatomic, strong) DETypeInfo *typeInfo;

/// Shows the color picker from the given view.
- (void)showFromView:(NSView *)view;

/// Refreshes the document gradients in the gradient editor view.
/// Call this when document colors have changed externally (e.g., via undo/redo).
- (void)refreshDocumentGradients;

/// Refreshes document gradients in the shared color picker singleton.
/// Call this from DEEditor when document colors change (e.g., via undo/redo).
+ (void)refreshDocumentGradients;

/// Refreshes document colors in the shared color picker singleton.
/// Call this from DEEditor when document colors change (e.g., via undo/redo).
+ (void)refreshDocumentColors;

@end

NS_ASSUME_NONNULL_END
