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

#ifndef DE_DESnappingGuide_h
#define DE_DESnappingGuide_h

#import <Foundation/Foundation.h>

#import <Model/DEIdentifier.h>
#import <Utils/DDefines.h>
#import <diamond/foundation/types.h>

NS_ASSUME_NONNULL_BEGIN

typedef NS_ENUM(NSUInteger, DECanvasGuideAxis) {
  DECanvasGuideAxisHorizontal, // Guide is a vertical line at a certain X coordinate
  DECanvasGuideAxisVertical, // Guide is a horizontal line at a certain Y coordinate
};

/**
 This class represents an abstract snapping guide.

 This class is meant for subclassing.
 */
@interface DESnappingGuide : NSObject

D_INIT_AND_NEW_UNAVAILABLE

@property (nonatomic, readonly) DEIdentifier layer;
@property (nonatomic, readonly) DECanvasGuideAxis axis;
@property (nonatomic, readonly) CGFloat tolerance;

@end

/**
 This class represents a snapping guide. In particular, the kind of snapping guide
 to which we snap the edge of the bounding rect.
 */
@interface DEEdgeSnappingGuide : DESnappingGuide

D_INIT_AND_NEW_UNAVAILABLE

- (instancetype)initWithLayer:(DEIdentifier)layerId
                         axis:(DECanvasGuideAxis)axis
                    tolerance:(CGFloat)tolerance
           coordinateToSnapTo:(CGFloat)coordinateToSnapTo NS_DESIGNATED_INITIALIZER;

/// The coordinate we should snap the edge to, if we are within the tolerance range
@property (nonatomic, readonly) CGFloat coordinateToSnapTo;

@end

/**
 This class representes a snapping guide. In particular, the kind of snapping guide
 to which we snap the width or height of the bounding rect.
 */
@interface DEDimensionSnappingGuide : DESnappingGuide

D_INIT_AND_NEW_UNAVAILABLE

- (instancetype)initWithLayer:(DEIdentifier)layerId
                         axis:(DECanvasGuideAxis)axis
                    tolerance:(CGFloat)tolerance
            dimensionToSnapTo:(CGFloat)dimensionToSnapTo
                minCoordinate:(CGFloat)minCoordinate
                maxCoordinate:(CGFloat)maxCoordinate
                        value:(diamond::engine::Dimension)value NS_DESIGNATED_INITIALIZER;

/// The dimension at which we should snap
@property (nonatomic, readonly) CGFloat dimensionToSnapTo;
/// The position of the min edge if snapping occurs
@property (nonatomic, readonly) CGFloat minCoordinate;
/// The position of the max edge if snapping occurs
@property (nonatomic, readonly) CGFloat maxCoordinate;
/**
 The value to set the dimension to if snapping occurs. This could be a fixed amount of points
 or Grow or Auto.
 */
@property (nonatomic, readonly) diamond::engine::Dimension value;

- (instancetype)withMinCoordinate:(CGFloat)minCoordinate maxCoordinate:(CGFloat)maxCoordinate;

@end

NS_ASSUME_NONNULL_END

#endif // DE_DESnappingGuide_h
