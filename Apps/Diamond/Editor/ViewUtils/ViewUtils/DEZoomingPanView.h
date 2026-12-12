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
#import <Utils/DDefines.h>

@interface DEZoomingPanView : DEView

D_INIT_AND_NEW_UNAVAILABLE
D_INIT_WITH_CODER_UNAVAILABLE

- (instancetype)initWithFrame:(NSRect)frameRect NS_DESIGNATED_INITIALIZER;

/**
 DEZoomingPanView only makes sense for a view whose main subview is a NSScrollView (like).
 On this method we also add the scrollView to the view hierarchy.
 Set this one to nil, to also remove the current main scroll from the view hierarchy.
 */
@property (nonatomic, strong) NSScrollView *mainScrollView;

/**
 Indicates when the view is processing a pan, zoom event or both.
 */
@property (nonatomic, readonly) BOOL isPanning;
@property (nonatomic, readonly) BOOL isZoomToSelection;
@property (nonatomic, readonly) BOOL isPanningOrZooming;

#pragma mark - Utilities

- (CGPoint)pointInViewCoordinates:(CGPoint)point;
- (CGPoint)pointInContentCoordinates:(CGPoint)point;

/**
 Centers the infinite scrollview to the given rectangle
 */
- (void)centerRect:(CGRect)rect animated:(BOOL)animated;

@end
