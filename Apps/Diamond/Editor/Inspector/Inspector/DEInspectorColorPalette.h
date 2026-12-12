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

namespace diamond::inspector::palette {
NSColor *bigSurBackground(BOOL bound = NO, BOOL delegated = NO);

NSColor *bigSurBorder();

NSColor *background(BOOL bound = NO, BOOL delegated = NO);

NSColor *border(BOOL bound = NO, BOOL delegated = NO);

// text field
NSColor *textFieldBackground(BOOL bound = NO, BOOL delegated = NO);

// anchor view
NSColor *anchorViewBorder(BOOL bound = NO, BOOL delegated = NO);
NSColor *anchorCircleFill(BOOL bound = NO, BOOL delegated = NO);

// color well
NSColor *wellBorder();

NSColor *fill(BOOL bound = NO, BOOL delegated = NO);

NSColor *text(BOOL bound = NO, BOOL delegated = NO, BOOL dependent = NO);

NSColor *disabledText();

NSColor *lightText();

NSColor *dot(BOOL bound = NO, BOOL delegated = NO);

NSColor *highlighted();

NSColor *shapeFill(BOOL bound = NO, BOOL delegated = NO);

NSColor *shapeBorder(BOOL bound = NO, BOOL delegated = NO);

NSColor *connectionIcon(BOOL bound, BOOL delegated = NO);

NSColor *checkerboard();

NSColor *sliderKnobBorder();

NSColor *menuText(BOOL selected = NO);

NSColor *menuBackground(BOOL selected = NO);

NSColor *tableStyleMenuBackground(BOOL hover, BOOL pressed, BOOL activated);

NSColor *tableStyleMenuTextForeground(BOOL hover, BOOL pressed, BOOL activated);

NSColor *tableControlBackground();
} // namespace diamond::inspector::palette
