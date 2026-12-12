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

#import <XCTest/XCTest.h>

#import <EngineTypeAdapter/objc_interop.h>
#import <Renderer/DRRenderer.h>
#import <Renderer/DRConversions.h>

@interface DECanvasRenderTests : XCTestCase

@end

@implementation DECanvasRenderTests

- (void)testToFromCA
{
  diamond::engine::FloatVec3 enginePoint = {124, 34};
  CGSize size = {100, 120};
  diamond::engine::FloatVec2 parentSize = {300, 400};
  diamond::engine::FloatVec2 topLeft = {0, 1.0};
  diamond::engine::FloatVec3 middle = {0.5, 0.5};

  CGPoint caPoint = DRConvertPositionToCA(enginePoint, topLeft, size, parentSize, middle);
  CGPoint from = DRConvertPositionFromCA(
    caPoint, diamond::toCGPoint(topLeft), size, diamond::toCGSize(parentSize), diamond::toCGPoint(middle));

  CGFloat accuracy = 0.0001;
  XCTAssertEqualWithAccuracy(enginePoint.x, from.x, accuracy, @"Must convert point correctly");
  XCTAssertEqualWithAccuracy(enginePoint.y, from.y, accuracy, @"Must convert point correctly");
}

@end
