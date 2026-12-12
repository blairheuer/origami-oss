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

#ifndef DE_DECanvasComponentStyle_h
#define DE_DECanvasComponentStyle_h

#import <AppKit/AppKit.h>
#import <Model/DEIdentifier.h>
#import <Utils/DDefines.h>

@class DECanvasStateModel;
@class DEEditorFocus;

@interface DECanvasComponentStyle : NSObject

D_INIT_AND_NEW_UNAVAILABLE

@property (class, nonatomic, readonly) CGFloat minZoomAmount;
@property (class, nonatomic, readonly) CGFloat maxZoomAmount;

// This can scale based on the zoom level
@property (nonatomic, readonly) NSFont *stateTitleLabelFont;
// This can scale based on the zoom level
@property (nonatomic, readonly) CGPoint stateTitleOriginOffset;

/*
 * Returns the amount of padding that should be between state frames
 * in Canvas and the overlay components
 */
@property (class, nonatomic, readonly) CGFloat overlayComponentPadding;

/*
 * Returns the height for the top Toolbar in canvas
 */
@property (class, nonatomic, readonly) CGFloat canvasToolbarHeight;

/*
 * Returns the raw zoom level. This is useful for memoization
 */
@property (nonatomic, readonly) CGFloat zoomLevel;

/*
 * Returns the current canvas state
 */
@property (nonatomic, readonly) DEIdentifier canvasState;

- (instancetype)initWithFocus:(DEEditorFocus *)focus
                  canvasState:(DEIdentifier)canvasState
                        scale:(CGFloat)scale NS_DESIGNATED_INITIALIZER;

- (BOOL)stateSelected:(DECanvasStateModel *)state;
- (BOOL)stateFocused:(DECanvasStateModel *)state;
- (BOOL)titleFocusedInState:(DECanvasStateModel *)state;

- (NSColor *)backgroundColorForState:(DECanvasStateModel *)state;
- (NSColor *)borderColorForState:(DECanvasStateModel *)state;
- (NSColor *)foregroundColorForState:(DECanvasStateModel *)state;

- (BOOL)isEqualToCanvasComponentStyle:(DECanvasComponentStyle *)other;

@end

#endif // DE_DECanvasComponentStyle_h
