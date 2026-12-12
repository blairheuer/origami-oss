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

#import <array>

#import <Metal/Metal.h>
#import <QuartzCore/QuartzCore.h>
#import <XCTest/XCTest.h>

#import <Renderer/DRCompositedLayerImage.h>
#import <RendererBase/DRImage.h>

NS_ASSUME_NONNULL_BEGIN

@interface DRCompositedLayerImageTests : XCTestCase
@end

@implementation DRCompositedLayerImageTests

static CALayer *_square(CGRect frame, CGFloat red, CGFloat blue)
{
  CALayer *const layer = [CALayer layer];
  layer.frame = frame;
  CGColorRef const color = CGColorCreateGenericRGB(red, 0, blue, 1);
  layer.backgroundColor = color;
  CGColorRelease(color);
  return layer;
}

/// The pixel at `point` (top-left origin) as { red, green, blue, alpha }, 0-255.
static std::array<uint8_t, 4> _pixel(DRImage *image, CGPoint point)
{
  std::array<uint8_t, 4> rgba {};
  CGColorSpaceRef const colorSpace = CGColorSpaceCreateWithName(kCGColorSpaceSRGB);
  CGContextRef const context =
    CGBitmapContextCreate(rgba.data(), 1, 1, 8, 4, colorSpace, kCGImageAlphaPremultipliedLast);
  CGColorSpaceRelease(colorSpace);
  const CGFloat height = static_cast<CGFloat>(CGImageGetHeight(image.CGImage));
  CGContextDrawImage(
    context, CGRectMake(-point.x, point.y + 1 - height, CGImageGetWidth(image.CGImage), height), image.CGImage);
  CGContextRelease(context);
  return rgba;
}

- (void)setUp
{
  [super setUp];
  if (!MTLCreateSystemDefaultDevice()) {
    XCTSkip(@"No Metal device");
  }
}

- (void)test_rendersTheSublayersTopDown_andPutsAnAttachedLayerBack
{
  CALayer *const parent = [CALayer layer];
  CALayer *const before = [CALayer layer];
  CALayer *const root = _square(CGRectMake(20, 30, 100, 80), 1, 1);
  [root addSublayer:_square(CGRectMake(0, 0, 40, 40), 1, 0)];
  [root addSublayer:_square(CGRectMake(60, 40, 40, 40), 0, 1)];
  parent.sublayers = @[ before, root, [CALayer layer] ];

  DRImage *const image = DRCompositedLayerImage(root, 2);

  XCTAssertEqual(CGImageGetWidth(image.CGImage), 200u);
  XCTAssertEqual(CGImageGetHeight(image.CGImage), 160u);
  const auto topLeft = _pixel(image, CGPointMake(20, 20));
  XCTAssertTrue(topLeft[0] > 200 && topLeft[2] < 60,
                @"the red sublayer is at the top left: %d %d %d",
                topLeft[0],
                topLeft[1],
                topLeft[2]);
  const auto bottomRight = _pixel(image, CGPointMake(180, 140));
  XCTAssertTrue(bottomRight[2] > 200 && bottomRight[0] < 60,
                @"the blue sublayer is at the bottom right: %d %d %d",
                bottomRight[0],
                bottomRight[1],
                bottomRight[2]);
  XCTAssertEqual(root.superlayer, parent);
  XCTAssertEqual([parent.sublayers indexOfObjectIdenticalTo:root], 1u, @"the layer is back where it was");
}

@end

NS_ASSUME_NONNULL_END
