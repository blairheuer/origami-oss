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

D_EXTERN CGFloat constrainMagnificationLevel(CGFloat magnification, CGFloat min, CGFloat max);

/**
 Returns the maximum size the Infinite Scroll View might need with the minimum zoom level.

 @param minMagnification the minimum level of zoom on the scrollView
 @return the maximum size of the screen taking the zoom level into account.
 */
CGSize maxInfiniteScrollSize(CGFloat minMagnification);

/**
 A clip view that never reaches the edges of a large document view: when the visible rect gets near an edge,
 it moves the document view's bounds and its own bounds by the same amount, so the content stays in place
 and there is room to keep scrolling.
 */
@interface DEInfiniteClipView : NSClipView

D_INIT_AND_NEW_UNAVAILABLE
D_INIT_WITH_CODER_UNAVAILABLE

- (instancetype)initWithFrame:(NSRect)frameRect NS_DESIGNATED_INITIALIZER;

/// Turns off the recentering, leaving a regular clip view.
@property (nonatomic, assign) BOOL preventInfiniteScroll;
/// Centers the document view along each axis on which it is smaller than the visible rect.
@property (nonatomic, assign) BOOL centersDocumentView;

@end

NS_ASSUME_NONNULL_END
