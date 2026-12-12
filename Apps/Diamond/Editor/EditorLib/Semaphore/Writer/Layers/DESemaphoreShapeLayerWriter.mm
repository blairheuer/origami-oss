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

#import "DESemaphoreShapeLayerWriter.h"

#import <EditorLib/DESemaphoreLayerWriter+Private.h>
#import <EngineTypeAdapter/objc_interop.h>
#import <Utils/CGGeometry+DAdditions.h>
#import <Utils/DESafeAccess.h>
#import <Utils/NSArray+DAdditions.h>
#import <Utils/NSDictionary+DAdditions.h>

using diamond::engine::PathInstruction;

@interface DESemaphoreShapeLayerWriter ()
@property (nonatomic, readonly, assign) CGRect computedFrame;
@end

@implementation DESemaphoreShapeLayerWriter {
  CGRect _computedFrame;
  BOOL _computedFrameComputed;
}

+ (NSArray<NSString *> *)supportedPrototypes
{
  return @[ DEPatchPrototypeShapeLayer ];
}

- (NSString *)semaphoreLayerType
{
  return kDESemaphoreLayerTypeShape;
}

- (CGPoint)frameOrigin
{
  return super.frameOrigin + CGPointScale(self.computedFrame.origin, self.scaleFactor);
}

- (CGSize)frameSize
{
  return CGSizeScale(self.computedFrame.size, self.scaleFactor);
}

- (CGRect)computedFrame
{
  if (!_computedFrameComputed) {
    // In Origami, our shape layers have X,Y positions from 0,0 in the center of the layer,
    // but semaphore wants the positions as [0,1] within the shape layer size, so we have
    // to figure out the frame that contains the shape, so we can return that frame and
    // adjust our points to be [0,1] within that.

    CGPoint minPoint = CGPointZero;
    CGPoint maxPoint = CGPointZero;

    const auto &path = self.renderLayer.path;
    if (path.has_value()) {
      BOOL first = YES;
      for (const auto &element : path->elements) {
        for (const auto &point : element.points) {
          CGFloat x = point.x;
          CGFloat y = point.y;
          if (first) {
            minPoint = CGPointMake(x, y);
            maxPoint = CGPointMake(x, y);
            first = NO;
          } else {
            if (x < minPoint.x) {
              minPoint.x = x;
            } else if (x > maxPoint.x) {
              maxPoint.x = x;
            }
            if (y < minPoint.y) {
              minPoint.y = y;
            } else if (y > maxPoint.y) {
              maxPoint.y = y;
            }
          }
        }
      }
    }

    _computedFrame = (CGRect) {
      .origin = minPoint,
      .size = CGSizeMake(maxPoint.x - minPoint.x, maxPoint.y - minPoint.y),
    };
    _computedFrameComputed = YES;
  }

  return _computedFrame;
}

- (NSDictionary *)semaphoreFill
{
  if (!self.renderLayer.foregroundColor.getFirstColor().alpha()) {
    return nil;
  }
  return @{
    kDESemaphoreKeyFillType : kDESemaphoreFillTypeColor,
    kDESemaphoreKeyColor : deSemaphoreWriterColor(self.renderLayer.foregroundColor.getFirstColor()),
  };
}

// Cleans up path operations to make sure that we pass through points with "x" and "y" not "X" and "Y".
- (NSDictionary<NSString *, id> *)_adjustPathOperation:(NSDictionary<NSString *, id> *)operation
{
  return [operation mapObjects:^id(NSString *key, id obj, BOOL *stop) {
    if ([key isEqualToString:@"type"]) {
      // Type value should be passed through.
      return obj;
    } else if ([obj isKindOfClass:[NSDictionary class]]) {
      // All other values are points and we should make sure the keys are lowercased.
      NSDictionary *const point = obj;
      return [point mapKeys:^id(NSString *innerKey, NSNumber *innerObj, BOOL *innerStop) {
        return [innerKey lowercaseString];
      }];
    } else {
      return obj;
    }
  }];
}

- (NSDictionary *)customAttributes
{
  const auto &path = self.renderLayer.path;
  if (!path.has_value()) {
    return nil;
  }

  if (path->isEmpty()) {
    return nil;
  }

  const CGRect computedFrame = self.computedFrame;

  const auto &pathConverted = path->convertFrame((diamond::engine::FloatVec4) {
    .x = computedFrame.origin.x,
    .y = computedFrame.origin.y,
    .z = computedFrame.size.width,
    .w = computedFrame.size.height,
  });

  NSDictionary *const asDict = DESafeDictionary(diamond::unstructuredFromCppType(pathConverted.asUnstructured()));
  if (!asDict) {
    return nil;
  }

  // We export path X/Y in uppercase, but semaphore expects it in lowercase, so we have to clean them.
  NSArray<NSDictionary *> *const pathSemaphore = [asDict[@"path"] map:^id(NSDictionary *operation) {
    return [self _adjustPathOperation:operation];
  }];

  return @{
    kDESemaphoreKeyPath : pathSemaphore,
  };
}

@end
