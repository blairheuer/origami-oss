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
#import <diamond/foundation/types.h>

NS_ASSUME_NONNULL_BEGIN

@class DEGradientEditorView;
@class DEValue;

@protocol DEGradientEditorViewDelegate <NSObject>

/// Called when gradient changes.
- (void)gradientEditorView:(DEGradientEditorView *)view
         didUpdateGradient:(const diamond::engine::GradientColor &)gradientColor;

/// Called when a stop on the gradient is selected.
- (void)gradientEditorView:(DEGradientEditorView *)view
      didSelectStopAtIndex:(NSUInteger)index
                 withColor:(NSColor *)color;

/// Called when a color well is clicked (to open the solid color popover).
- (void)gradientEditorView:(DEGradientEditorView *)view
  didClickColorWellAtIndex:(NSUInteger)index
                 withColor:(NSColor *)color
                  fromView:(NSView *)colorWellView;

/// Called when the preferred content height changes (e.g., stops added/removed).
- (void)gradientEditorView:(DEGradientEditorView *)view didChangePreferredHeight:(CGFloat)preferredHeight;

/// Called when the user saves the current gradient to document swatches.
- (void)gradientEditorView:(DEGradientEditorView *)view didSaveDocumentGradient:(DEValue *)gradientValue;

/// Called when the user deletes a document gradient swatch.
- (void)gradientEditorView:(DEGradientEditorView *)view didDeleteDocumentGradientAtIndex:(NSUInteger)index;

/// Called when all stops are deselected (e.g., a document gradient swatch is selected).
- (void)gradientEditorViewDidDeselectAllStops:(DEGradientEditorView *)view;

/// Returns the array of document gradients for display in the swatch grid.
- (NSArray<DEValue *> *)documentGradientsForGradientEditorView:(DEGradientEditorView *)view;

@end

D_FINAL_CLASS
@interface DEGradientEditorView : DYView

D_INIT_AND_NEW_UNAVAILABLE
D_INIT_WITH_CODER_UNAVAILABLE
D_INIT_WITH_NIB_NAME_UNAVAILABLE

- (instancetype)initWithFrame:(NSRect)frameRect NS_DESIGNATED_INITIALIZER;

@property (nonatomic, weak) id<DEGradientEditorViewDelegate> delegate;
@property (nonatomic, readonly) CGFloat preferredHeight;

- (void)updateWithGradientColor:(const diamond::engine::GradientColor &)gradientColor;
- (void)updateStopColor:(NSColor *)color atIndex:(NSUInteger)index;

- (void)setDocumentGradients:(NSArray<DEValue *> *)gradients;

/// Refreshes the document gradients by re-fetching from the delegate.
/// Call this when document colors have changed externally (e.g., via undo/redo).
- (void)refreshDocumentGradients;

/// Resets the gradient to a simple two-stop gradient using the given solid color.
/// Used when transitioning from the Solid tab to the Gradient tab.
- (void)resetGradientWithSolidColor:(NSColor *)color;

/// Returns the color of the first gradient stop, or nil if no stops exist.
/// Used when transitioning from the Gradient tab to the Solid tab.
@property (nullable, nonatomic, readonly) NSColor *firstStopColor;

@end

NS_ASSUME_NONNULL_END
