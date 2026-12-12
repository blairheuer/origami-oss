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

#import <Foundation/Foundation.h>

#import <Utils/NSArray+DAdditions.h>

#define DEAssertEqualPoints(p1, p2)                                                                                    \
  XCTAssertTrue(                                                                                                       \
    CGPointEqualToPoint(p1, p2), @"The point %@ is not equal to %@", NSStringFromPoint(p1), NSStringFromPoint(p2))

#define DEAssertEqualSize(s1, s2)                                                                                      \
  _XCTPrimitiveAssertTrue(self,                                                                                        \
                          DESizeEqualToSize(s1, s2),                                                                   \
                          @"DESizeEqualToSize(" @ #s1 @", " @ #s2 @")",                                                \
                          @"The size %@ is not equal to %@",                                                           \
                          NSStringFromDESize(s1),                                                                      \
                          NSStringFromDESize(s2))

#define DEAssertEqualMargins(m1, m2)                                                                                   \
  XCTAssertTrue(DEMarginsEqualToMargins(m1, m2),                                                                       \
                @"The margins %@ are not equal to %@",                                                                 \
                NSStringFromMargins(m1),                                                                               \
                NSStringFromMargins(m2))

#define DEAssertEqualPaddings(p1, p2)                                                                                  \
  XCTAssertTrue(DEPaddingsEqualToPaddings(p1, p2),                                                                     \
                @"The paddings %@ are not equal to %@",                                                                \
                NSStringFromPaddings(p1),                                                                              \
                NSStringFromPaddings(p2))

#define DEAssertEqualPositions(p1, p2)                                                                                 \
  XCTAssertTrue(DEPositionEqualToPosition(p1, p2),                                                                     \
                @"The position %@ is not equal to %@",                                                                 \
                NSStringFromPosition(p1),                                                                              \
                NSStringFromPosition(p2))

#define DEAssertEqualSpacing(s1, s2)                                                                                   \
  XCTAssertTrue(DESpacingEqualToSpacing(s1, s2),                                                                       \
                @"The spacing %@ is not equal to %@",                                                                  \
                NSStringFromSpacing(s1),                                                                               \
                NSStringFromSpacing(s2))

#define DEAssertChildrenOrder(children, expected)                                                                      \
  NSArray<NSNumber *> *identifiers = [children map:^id(__kindof DEVisualLayoutLayer *obj) {                            \
    return @(obj.identifier);                                                                                          \
  }];                                                                                                                  \
  XCTAssertEqualObjects(expected, identifiers, @"Order of children %@ is not equal to %@", identifiers, expected);

/// Asserts that a container has the expected layout-enabled properties with zero spacing.
#define DEAssertContainerProps(container, expectedID, expectedSize, expectedDirection, expectedAlignment)              \
  do {                                                                                                                 \
    XCTAssertEqual(expectedID, (container).identifier);                                                                \
    XCTAssertTrue(DESizeEqualToSize(expectedSize, (container).size),                                                   \
                  @"Size %@ != %@",                                                                                    \
                  NSStringFromDESize(expectedSize),                                                                    \
                  NSStringFromDESize((container).size));                                                               \
    XCTAssertEqual(expectedDirection, (container).direction);                                                          \
    XCTAssertTrue((container).hasLayoutEnabled);                                                                       \
    XCTAssertEqual(expectedAlignment, (container).alignment);                                                          \
    XCTAssertTrue(DESpacingEqualToSpacing(DESpacingZero, (container).horizontalSpacing));                              \
    XCTAssertTrue(DESpacingEqualToSpacing(DESpacingZero, (container).verticalSpacing));                                \
  } while (0)

/// Asserts that a container has the expected layout-enabled properties with custom spacing.
#define DEAssertContainerPropsWithSpacing(                                                                             \
  container, expectedID, expectedSize, expectedDirection, expectedAlignment, expectedHSpacing, expectedVSpacing)       \
  do {                                                                                                                 \
    XCTAssertEqual(expectedID, (container).identifier);                                                                \
    XCTAssertTrue(DESizeEqualToSize(expectedSize, (container).size),                                                   \
                  @"Size %@ != %@",                                                                                    \
                  NSStringFromDESize(expectedSize),                                                                    \
                  NSStringFromDESize((container).size));                                                               \
    XCTAssertEqual(expectedDirection, (container).direction);                                                          \
    XCTAssertTrue((container).hasLayoutEnabled);                                                                       \
    XCTAssertEqual(expectedAlignment, (container).alignment);                                                          \
    XCTAssertTrue(DESpacingEqualToSpacing(expectedHSpacing, (container).horizontalSpacing),                            \
                  @"HSpacing %@ != %@",                                                                                \
                  NSStringFromSpacing(expectedHSpacing),                                                               \
                  NSStringFromSpacing((container).horizontalSpacing));                                                 \
    XCTAssertTrue(DESpacingEqualToSpacing(expectedVSpacing, (container).verticalSpacing),                              \
                  @"VSpacing %@ != %@",                                                                                \
                  NSStringFromSpacing(expectedVSpacing),                                                               \
                  NSStringFromSpacing((container).verticalSpacing));                                                   \
  } while (0)

/// Asserts that a layer has the expected identifier, origin, and size.
#define DEAssertLayerProps(layer, expectedID, expectedOrigin, expectedSize)                                            \
  do {                                                                                                                 \
    XCTAssertEqual(expectedID, (layer).identifier);                                                                    \
    XCTAssertTrue(DEPositionEqualToPosition(expectedOrigin, (layer).origin),                                           \
                  @"Origin %@ != %@",                                                                                  \
                  NSStringFromPosition(expectedOrigin),                                                                \
                  NSStringFromPosition((layer).origin));                                                               \
    XCTAssertTrue(DESizeEqualToSize(expectedSize, (layer).size),                                                       \
                  @"Size %@ != %@",                                                                                    \
                  NSStringFromDESize(expectedSize),                                                                    \
                  NSStringFromDESize((layer).size));                                                                   \
  } while (0)

/// Asserts that a container has the expected layout-disabled properties with zero spacing.
#define DEAssertContainerDisabledProps(container, expectedID, expectedSize, expectedDirection, expectedAlignment)      \
  do {                                                                                                                 \
    XCTAssertEqual(expectedID, (container).identifier);                                                                \
    XCTAssertTrue(DESizeEqualToSize(expectedSize, (container).size),                                                   \
                  @"Size %@ != %@",                                                                                    \
                  NSStringFromDESize(expectedSize),                                                                    \
                  NSStringFromDESize((container).size));                                                               \
    XCTAssertEqual(expectedDirection, (container).direction);                                                          \
    XCTAssertFalse((container).hasLayoutEnabled);                                                                      \
    XCTAssertEqual(expectedAlignment, (container).alignment);                                                          \
    XCTAssertTrue(DESpacingEqualToSpacing(DESpacingZero, (container).horizontalSpacing));                              \
    XCTAssertTrue(DESpacingEqualToSpacing(DESpacingZero, (container).verticalSpacing));                                \
  } while (0)

/// Asserts that a snapping guide has the expected properties.
#define DEAssertSnappingGuideProps(guide, expectedLayer, expectedAxis, expectedTolerance, expectedDimension)           \
  do {                                                                                                                 \
    XCTAssertEqual(expectedLayer, (guide).layer);                                                                      \
    XCTAssertEqual(expectedAxis, (guide).axis);                                                                        \
    XCTAssertEqual(expectedTolerance, (guide).tolerance);                                                              \
    XCTAssertEqual(expectedDimension, (guide).dimensionToSnapTo);                                                      \
  } while (0)
