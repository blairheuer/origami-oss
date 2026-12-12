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

typedef NS_ENUM(NSUInteger, DEViewTrackingMode) {
  DEViewTrackingModeKeyWindow,
  DEViewTrackingModeActiveApp,
};

/*
 * DEView is a base class for custom views in Diamond where possible.
 * It provides a couple niceties along the lines of UIView and flips coordinates.
 */
@interface DEView : NSView

@property (nonatomic, assign) BOOL userInteractionEnabled;

@property (nonatomic, assign) CGFloat alpha;

@property (nonatomic, strong) NSColor *backgroundColor;

@property BOOL clipsToBounds;

@property (nonatomic, assign) NSInteger tag;

- (void)setNeedsLayout;
- (void)setNeedsDisplay;

// Sign up for NSTrackingMouseEnteredAndExited | NSTrackingMouseMoved
// Depending on the mouseEventTrackingMode property this will also add NSTrackingActiveInActiveApp or NSTrackingActiveInKeyWindow
@property (nonatomic, assign) BOOL wantsMouseMovedEvents;

// Defaults to NO
@property (nonatomic, assign) BOOL wantsCursorUpdateEvents;

// Defaults to DEViewTrackingModeKeyWindow
@property (nonatomic, assign) DEViewTrackingMode mouseEventTrackingMode;

@property (nonatomic, readonly) CGRect boundsForTrackingArea;

/**
 Whether this view needs a layout pass after the backing scale factor changes.

 Switching screens doesn't automatically invalidate layout, but some layout
 is dependent on scale factor.
 Defaults to @c NO. Subclasses can override this method and return @c YES
 */
- (BOOL)wantsLayoutOnBackingScaleFactorChange;

@end
