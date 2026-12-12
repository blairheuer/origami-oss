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

#import <vector>

#import <DEView/DEView.h>
#import <Utils/DDefines.h>

typedef NS_ENUM(NSUInteger, DEConnectionStyle) {
  DEConnectionStyleStraight = 0,
  DEConnectionStyleCurved = 1,
  DEConnectionStyleAnimated = 2,
  DEConnectionStyleCatenary = 3,
};

extern const CGFloat kDECatenaryLengthFactor;

NS_ASSUME_NONNULL_BEGIN

/**
 This view can be used to render connections, either as a bezier curve or as a straight line.
 This view can be wrapped by components for CK based surfaces
 */
@interface DEConnectionView : DEView

D_INIT_WITH_CODER_UNAVAILABLE

+ (instancetype)new NS_UNAVAILABLE;
- (instancetype)init NS_DESIGNATED_INITIALIZER;
D_INIT_WITH_FRAME_UNAVAILABLE

// Input
@property (nonatomic, readwrite) NSColor *lineColor;
@property (nonatomic, readwrite) CGFloat lineWidth;
@property (nonatomic, assign) DEConnectionStyle connectionStyle;
@property (nonatomic, assign) std::vector<CGPoint> points;

/**
 This method can be used to determine the frame of the connection view, based on the points used to draw it

 @param points A vector of CGPoints that form the connection.
 @param lineWidth The width of the connection that will be drawn.
 @return The bounds that the view should be to encompass the entire connection.
 */
+ (CGRect)frameForConnectionWithPoints:(const std::vector<CGPoint> &)points lineWidth:(CGFloat)lineWidth;

@end

NS_ASSUME_NONNULL_END
