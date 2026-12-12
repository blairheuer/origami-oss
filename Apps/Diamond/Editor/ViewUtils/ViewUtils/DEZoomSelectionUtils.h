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

@protocol DEZoomToSelectionUtilsDelegate <NSObject>

/**
 Tells the receiver to execute the zoom to selection.

 @param selectionRect. The rectangle to center and zoom into.
 */
- (void)zoomToSelection:(CGRect)selectionRect;

/**
 Tells the receiver to execute the zoom to point with a given point as center.

 @param point. the center to which start the zooming.
 @param magnification. The zoom level.
 */
- (void)zoomToPoint:(CGPoint)point magnification:(CGFloat)magnification;

/**
 Notifies the view when zoom to selection might start.
 */
- (void)viewWillStartZoomToSelection;

/**
 Notifies the view when the zoom to selection event has ended.
 */
- (void)viewDidEndZoomToSelection;

/**
 Notifies the view when the zoom has been canceled.
 */
- (void)viewDidCancelZoomToSelection;

/**
 Notifies the view when the selection rect has changed.
 */
- (void)viewHasUpdatedSelectionRect:(CGRect)rect;

/**
 Ask the receiver for the current magnification level on the scrollView.

 @return the current zoom level.
 */
- (CGFloat)zoomLevel;

/**
 Converts the given point into the delegates coordinate system.

 @param point in the window coordinate system.
 @return converted point into the delegate coordinate system.
 */
- (CGPoint)pointInViewCoordinates:(CGPoint)point;

/**
 Converts the given point into the scrollView content coordinate system.

 @param point in the delegate's coordinate system.
 @return converted point into the content coordinate system.
 */
- (CGPoint)pointInContentCoordinates:(CGPoint)point;

/**
 Converts the given rect into the scrollView document coordinate system.

 @param rect in the delegate's coordinate system
 @return converted frame into the document's coordinate system.
 */
- (CGRect)rectInDocumentCoordinates:(CGRect)rect;

@end

D_FINAL_CLASS
@interface DEZoomSelectionUtils : NSObject

- (instancetype)initWithDelegate:(id<DEZoomToSelectionUtilsDelegate>)delegate NS_DESIGNATED_INITIALIZER;

D_INIT_AND_NEW_UNAVAILABLE

- (BOOL)processKeyDownEvent:(NSEvent *)event;
- (BOOL)processKeyUpEvent:(NSEvent *)event;
- (BOOL)processMouseDownEvent:(NSEvent *)event;
- (BOOL)processMouseUpEvent:(NSEvent *)event;
- (BOOL)processMouseDraggedEvent:(NSEvent *)event;

@property (nonatomic, readonly) BOOL isZoomToSelection;

@property (nonatomic, weak) id<DEZoomToSelectionUtilsDelegate> delegate;

- (void)reset;

@end

NS_ASSUME_NONNULL_END
