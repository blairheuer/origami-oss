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
#import <EditorLib/DEFloatingOverlayItemController.h>
#import <Utils/DDefines.h>

NS_ASSUME_NONNULL_BEGIN

/**
 Wrapper around the connection view to handle showing it as an overlay
 */
@interface DEDraggingConnectionOverlay : DEFloatingOverlayItemController

D_INIT_AND_NEW_UNAVAILABLE

- (instancetype)initWithStartPoint:(CGPoint)startPoint
                         lineWidth:(CGFloat)lineWidth
                             color:(NSColor *)color
                        validColor:(NSColor *)validColor NS_DESIGNATED_INITIALIZER;
D_INIT_WITH_CODER_UNAVAILABLE

/**
 Setting this to YES will cause the connection to render with the validColor passed into the constructor
 */
@property (nonatomic, assign) BOOL isValid;

/**
 Updates the initial point of the connection. The point should be in screen coordinates

 @param startPoint The start point of the connection, in screen coordinates
 */
- (void)updateWithStartPoint:(CGPoint)startPoint;

/**
 Updates the connection to draw to the current endPoint. This point should be in screen coordinates

 @param endPoint The end point of the connection, in screen coordinates
 */
- (void)updateWithEndPoint:(CGPoint)endPoint;

@end

NS_ASSUME_NONNULL_END
