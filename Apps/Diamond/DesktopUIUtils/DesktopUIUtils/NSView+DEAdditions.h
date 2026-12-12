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

#import <AppKit/AppKit.h>

NS_ASSUME_NONNULL_BEGIN

extern CALayer *_Nullable FBLayerDescendantBFS(CALayer *layer,
                                               BOOL (^testBlock)(CALayer *layer, NSUInteger depth, BOOL *ptrStop));

extern NSView *_Nullable FBViewDescendantBFS(NSView *view,
                                             BOOL (^testBlock)(NSView *view, NSUInteger depth, BOOL *ptrStop));

@interface NSView (DEAdditions)

/// Private in NSView, just exposing making available for us to use.
@property (nonatomic, strong) NSColor *backgroundColor;

/// Private in NSView, just exposing making available for us to use.
@property BOOL clipsToBounds;

/// Helper to avoid having to call `setNeedsLayout:YES`.
- (void)setNeedsLayout;

- (NSRect)visibleRectInWindowForRect:(NSRect)rect;

- (CGAffineTransform)affineTransformToView:(NSView *)other;

- (NSInteger)debug_recursiveSubviewCount;

@end

NS_ASSUME_NONNULL_END
