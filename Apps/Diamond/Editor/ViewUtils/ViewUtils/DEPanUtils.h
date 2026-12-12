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

@protocol DEPanUtilsDelegate <NSObject>
/**
 Tells the receiver to execute the pan.

 @param panOffset The new scroll point after the pan.
 */
- (void)panToPoint:(CGPoint)panOffset;

/**
 Notifies the view when pan might start.
 */
- (void)viewWillStartPan;

/**
 Notifies the view when the pan event has ended.
 */
- (void)viewDidEndPan;

/**
 Notifies the view when the pan has been canceled.
 */
- (void)viewDidCancelPan;

/**
 Ask the receiver for the current magnification level on the scrollView.

 @return the current zoom level.
 */
- (CGFloat)zoomLevel;

/**
 Ask the receiver for the current visible rect on the document scrollView.

 */
- (CGRect)visibleRect;

@end

D_FINAL_CLASS
@interface DEPanUtils : NSObject

- (instancetype)initWithDelegate:(id<DEPanUtilsDelegate>)delegate NS_DESIGNATED_INITIALIZER;

D_INIT_AND_NEW_UNAVAILABLE

- (BOOL)processKeyDownEvent:(NSEvent *)event;
- (BOOL)processKeyUpEvent:(NSEvent *)event;
- (BOOL)processMouseDownEvent:(NSEvent *)event;
- (BOOL)processMouseUpEvent:(NSEvent *)event;
- (BOOL)processMouseDraggedEvent:(NSEvent *)event;
- (BOOL)processOtherMouseDownEvent:(NSEvent *)event;
- (BOOL)processOtherMouseUpEvent:(NSEvent *)event;
- (BOOL)processOtherMouseDraggedEvent:(NSEvent *)event;

@property (nonatomic, readonly) BOOL isPanning;

@property (nonatomic, weak) id<DEPanUtilsDelegate> delegate;

- (void)reset;

@end

NS_ASSUME_NONNULL_END
