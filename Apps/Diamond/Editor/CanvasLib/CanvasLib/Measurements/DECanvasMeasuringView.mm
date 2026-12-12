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

#import "DECanvasMeasuringView.h"

#import <QuartzCore/QuartzCore.h>

#import <EditorLib/DELayout.h>
#import <Renderer/DRRenderStateInspector.h>
#import <Renderer/DRRenderer.h>
#import <Utils/CGGeometry+DAdditions.h>
#import <Utils/DSetterDefines.h>
#import <Utils/NSArray+DAdditions.h>
#import <Utils/NSNumberFormatter+DEAdditions.h>

#import "DECanvasLayerModel.h"
#import "DECanvasMeasurementStyle.h"

// If we have a layer hovered then some sides might not intersect so we don't show measurements
static CGFloat const kDEMeasurementUnknown = FLT_EPSILON;
struct DEMeasurement {
  CGFloat left = kDEMeasurementUnknown;
  CGFloat top = kDEMeasurementUnknown;
  CGFloat right = kDEMeasurementUnknown;
  CGFloat bottom = kDEMeasurementUnknown;
};

static CGFloat const kDELineThickness = 1.f;

typedef void (^DEDrawLabelBlock)(CGPoint centerPoint);

@implementation DECanvasMeasuringView
- (void)setRenderer:(DRRenderer *)renderer
{
  DSetterReturnIfEqualPointers_DOES_NOT_CHECK_OBJECT_EQUALITY_AND_SHOULD_RARELY_BE_USED(_renderer, renderer);
  _renderer = renderer;
  [self setNeedsDisplay];
}

- (void)setHoveredLayer:(DEIdentifier)hoveredLayer
{
  DSetterReturnIfSameValue(_hoveredLayer, hoveredLayer);
  _hoveredLayer = hoveredLayer;
  [self setNeedsDisplay];
}

- (void)setSelectedLayers:(NSArray<DECanvasLayerModel *> *)selectedLayers
{
  DSetterReturnIfSameValue(_selectedLayers, selectedLayers);
  _selectedLayers = [selectedLayers copy];
  [self setNeedsDisplay];
}

- (void)setFocusedParentLayer:(DEIdentifier)focusedParentLayer
{
  DSetterReturnIfSameValue(_focusedParentLayer, focusedParentLayer);
  _focusedParentLayer = focusedParentLayer;
  [self setNeedsDisplay];
}

- (void)setLoopIndex:(NSUInteger)loopIndex
{
  DSetterReturnIfSameValue(_loopIndex, loopIndex);
  _loopIndex = loopIndex;
  [self setNeedsDisplay];
}

- (void)setUseCapHeightBaseline:(BOOL)useCapHeightBaseline
{
  DSetterReturnIfSameValue(_useCapHeightBaseline, useCapHeightBaseline);
  _useCapHeightBaseline = useCapHeightBaseline;
  [self setNeedsDisplay];
}

- (instancetype)initWithRenderer:(DRRenderer *)renderer
{
  NSParameterAssert(renderer);
  self = [super initWithFrame:renderer.outputView.bounds];
  if (!self) {
    return nil;
  }

  _renderer = renderer;
  _zoomScale = 1.f;

  return self;
}

- (void)drawRect:(NSRect)dirtyRect
{
  [super drawRect:dirtyRect];

  // Find the bounding rects
  CGRect selectedRect;
  if (_selectedLayers.count == 1) {
    // If only one layer is selected we might want to use the capHeightBaseline
    selectedRect = [_renderer.evaluator.renderStateInspector boundingRectForLayerPatch:_selectedLayers[0].identifier
                                                                             loopIndex:0
                                                                        rootIdentifier:_renderer.renderRootIdentifier
                                                                              rootSize:_renderer.screenSize];
  } else {
    // For multiple selected layers we measure from the largest rect. No capHeightBaseline supported
    selectedRect = [_renderer.evaluator.renderStateInspector
      boundingRectForLayerPatches:[_selectedLayers map:^id(DECanvasLayerModel *obj) {
        return @(obj.identifier);
      }]
                   rootIdentifier:_renderer.renderRootIdentifier
                         rootSize:_renderer.screenSize];
  }
  if (CGRectEqualToRect(selectedRect, CGRectZero)) {
    // We don't show anything if the our rect is {0, 0}
    return;
  }

  CGRect parentBounds = _focusedParentLayer == DEIdentifierInvalid
    ? self.bounds
    : [_renderer.evaluator.renderStateInspector boundingRectForLayerPatch:_focusedParentLayer
                                                                loopIndex:_loopIndex
                                                           rootIdentifier:_renderer.renderRootIdentifier
                                                                 rootSize:_renderer.screenSize];

  if (CGRectEqualToRect(parentBounds, CGRectZero)) {
    // We don't show anything if the parent rect is {0, 0}
    return;
  }

  CGContextRef ctx = [NSGraphicsContext currentContext].CGContext;
  CGContextSetStrokeColorWithColor(ctx, canvas::measurements::style::lineColor().CGColor);
  CGContextSetLineWidth(ctx, kDELineThickness / _zoomScale);

  // Draw a solid rect around our selected layer
  CGContextStrokeRect(ctx, selectedRect);

  // If our hovered layer is our parent then we want to treat it as if nothing is hovered
  if (_hoveredLayer == _focusedParentLayer) {
    _hoveredLayer = DEIdentifierInvalid;
  }

  // If we don't have a hovered layer then we want to measure to the edge of the view
  if (_hoveredLayer == DEIdentifierInvalid) {
    auto measurement = measureFromRectInContainer(selectedRect, parentBounds);
    drawMeasurementsToParent(ctx, measurement, parentBounds, selectedRect, _zoomScale);
  } else {
    // Draw dotted lines extending from the hovered layer and a solid red outline
    // Then draw measurements to the dotted lines in a solid color
    CGRect hoveredRect =
      [_renderer.evaluator.renderStateInspector boundingRectForLayerPatch:_hoveredLayer
                                                                loopIndex:_loopIndex
                                                           rootIdentifier:_renderer.renderRootIdentifier
                                                                 rootSize:_renderer.screenSize];
    // Draw dotted lines around this rect to the bounds of our view
    drawDottedLinesExtendingFromRectToParentBounds(ctx, hoveredRect, self.bounds, _zoomScale);
    // Draw the solid rect
    CGContextStrokeRect(ctx, hoveredRect);

    // Measure
    DEMeasurement measurement = measureFromRectToRect(selectedRect, hoveredRect);
    drawMeasurementsBetweenRects(ctx, measurement, selectedRect, hoveredRect, _zoomScale);
  }
}

#pragma mark - Measurement functions

static const DEMeasurement measureFromRectInContainer(CGRect rect, const CGRect &container)
{
  // Offset our selection rect by our parent origin if we have a non {0,0} parent
  rect.origin = rect.origin - container.origin;

  return DEMeasurement {.left = rect.origin.x,
                        .top = rect.origin.y,
                        .right = container.size.width - CGRectGetMaxX(rect),
                        .bottom = container.size.height - CGRectGetMaxY(rect)};
}

static const DEMeasurement measureFromRectToRect(const CGRect &rect, const CGRect &other)
{
  DEMeasurement measurement;
  if (CGRectGetMaxX(other) < CGRectGetMinX(rect)) {
    measurement.left = CGRectGetMinX(rect) - CGRectGetMaxX(other);
  } else if (CGRectGetMinX(other) < CGRectGetMinX(rect)) {
    measurement.left = CGRectGetMinX(rect) - CGRectGetMinX(other);
  }

  if (CGRectGetMinX(other) > CGRectGetMaxX(rect)) {
    measurement.right = CGRectGetMinX(other) - CGRectGetMaxX(rect);
  } else if (CGRectGetMaxX(other) > CGRectGetMaxX(rect)) {
    measurement.right = CGRectGetMaxX(other) - CGRectGetMaxX(rect);
  }

  if (CGRectGetMaxY(other) < CGRectGetMinY(rect)) {
    measurement.top = CGRectGetMinY(rect) - CGRectGetMaxY(other);
  } else if (CGRectGetMinY(other) < CGRectGetMinY(rect)) {
    measurement.top = CGRectGetMinY(rect) - CGRectGetMinY(other);
  }

  if (CGRectGetMinY(other) > CGRectGetMaxY(rect)) {
    measurement.bottom = CGRectGetMinY(other) - CGRectGetMaxY(rect);
  } else if (CGRectGetMaxY(other) > CGRectGetMaxY(rect)) {
    measurement.bottom = CGRectGetMaxY(other) - CGRectGetMaxY(rect);
  }

  return measurement;
}

static bool shouldShowMeasurementLabel(CGFloat measurement)
{
  return measurement > kDEMeasurementUnknown;
}

#pragma mark - Drawing Functions

static void drawMeasurementsToParent(const CGContextRef ctx,
                                     const DEMeasurement measurement,
                                     const CGRect &parentBounds,
                                     const CGRect &selectedRect,
                                     CGFloat zoomScale)
{
  NSColor *labelForeground = canvas::measurements::style::labelForeground();
  NSColor *labelBackground = canvas::measurements::style::labelBackground();

  // Draw the measurement lines as a solid line
  // Left
  if (shouldShowMeasurementLabel(measurement.left)) {
    drawHorizontalLineInContext(
      ctx, CGRectGetMinX(parentBounds), measurement.left, CGRectGetMidY(selectedRect), ^(CGPoint m) {
        drawLabelCenteredAtPoint(ctx, measurement.left, m, zoomScale, labelBackground, labelForeground);
      });
  }

  // Right
  if (shouldShowMeasurementLabel(measurement.right)) {
    drawHorizontalLineInContext(
      ctx, CGRectGetMaxX(selectedRect), measurement.right, CGRectGetMidY(selectedRect), ^(CGPoint m) {
        drawLabelCenteredAtPoint(ctx, measurement.right, m, zoomScale, labelBackground, labelForeground);
      });
  }

  // Top
  if (shouldShowMeasurementLabel(measurement.top)) {
    drawVerticalLineInContext(
      ctx, CGRectGetMidX(selectedRect), CGRectGetMinY(parentBounds), measurement.top, ^(CGPoint m) {
        drawLabelCenteredAtPoint(ctx, measurement.top, m, zoomScale, labelBackground, labelForeground);
      });
  }

  // Bottom
  if (shouldShowMeasurementLabel(measurement.bottom)) {
    drawVerticalLineInContext(
      ctx, CGRectGetMidX(selectedRect), CGRectGetMaxY(selectedRect), measurement.bottom, ^(CGPoint m) {
        drawLabelCenteredAtPoint(ctx, measurement.bottom, m, zoomScale, labelBackground, labelForeground);
      });
  }
}

static void drawMeasurementsBetweenRects(const CGContextRef ctx,
                                         const DEMeasurement measurement,
                                         const CGRect &selectedRect,
                                         const CGRect &hoveredRect,
                                         CGFloat zoomScale)
{
  NSColor *labelForeground = canvas::measurements::style::labelForeground();
  NSColor *labelBackground = canvas::measurements::style::labelBackground();

  // Draw the measurement lines as a solid line
  // Left
  if (shouldShowMeasurementLabel(measurement.left)) {
    drawHorizontalLineInContext(
      ctx, CGRectGetMinX(selectedRect) - measurement.left, measurement.left, CGRectGetMidY(selectedRect), ^(CGPoint m) {
        drawLabelCenteredAtPoint(ctx, measurement.left, m, zoomScale, labelBackground, labelForeground);
      });
  }

  // Right
  if (shouldShowMeasurementLabel(measurement.right)) {
    drawHorizontalLineInContext(
      ctx, CGRectGetMaxX(selectedRect), measurement.right, CGRectGetMidY(selectedRect), ^(CGPoint m) {
        drawLabelCenteredAtPoint(ctx, measurement.right, m, zoomScale, labelBackground, labelForeground);
      });
  }

  // Top
  if (shouldShowMeasurementLabel(measurement.top)) {
    drawVerticalLineInContext(
      ctx, CGRectGetMidX(selectedRect), CGRectGetMinY(selectedRect) - measurement.top, measurement.top, ^(CGPoint m) {
        drawLabelCenteredAtPoint(ctx, measurement.top, m, zoomScale, labelBackground, labelForeground);
      });
  }

  // Bottom
  if (shouldShowMeasurementLabel(measurement.bottom)) {
    drawVerticalLineInContext(
      ctx, CGRectGetMidX(selectedRect), CGRectGetMaxY(selectedRect), measurement.bottom, ^(CGPoint m) {
        drawLabelCenteredAtPoint(ctx, measurement.bottom, m, zoomScale, labelBackground, labelForeground);
      });
  }
}

static void drawDottedLinesExtendingFromRectToParentBounds(const CGContextRef ctx,
                                                           CGRect rect,
                                                           CGRect parentBounds,
                                                           CGFloat zoomScale)
{
  CGContextSaveGState(ctx);
  CGContextSetLineDash(ctx, 0, (CGFloat[]) {6.f / zoomScale, 2.f / zoomScale}, 2);

  drawHorizontalLineInContext(ctx, CGRectGetMinX(parentBounds), CGRectGetWidth(parentBounds), CGRectGetMinY(rect), nil);
  drawHorizontalLineInContext(ctx, CGRectGetMinX(parentBounds), CGRectGetWidth(parentBounds), CGRectGetMaxY(rect), nil);
  drawVerticalLineInContext(ctx, CGRectGetMinX(rect), CGRectGetMinY(parentBounds), CGRectGetHeight(parentBounds), nil);
  drawVerticalLineInContext(ctx, CGRectGetMaxX(rect), CGRectGetMinY(parentBounds), CGRectGetHeight(parentBounds), nil);

  CGContextRestoreGState(ctx);
}

static void
drawLabelCenteredAtPoint(const CGContextRef ctx, CGFloat label, CGPoint p, CGFloat zoomScale, NSColor *bg, NSColor *fg)
{
  NSDictionary *attr = canvas::measurements::style::labelAttributes(zoomScale);
  NSNumberFormatter *formatter = [NSNumberFormatter floatFormatter];
  NSString *text = [formatter stringFromNumber:@(label)];
  CGSize size = [text sizeWithAttributes:attr];
  size = CGSizeMake(floor(size.width), floor(size.height));

  CGPoint origin = CGPointMake(p.x - (size.width / 2), p.y - (size.height / 2));

  CGContextSaveGState(ctx);
  CGContextSetFillColorWithColor(ctx, bg.CGColor);
  CGFloat padding = -(2 / zoomScale);
  CGContextFillRect(ctx, CGRectInset(CGRectMake(origin.x, origin.y, size.width, size.height), padding, padding));
  [text drawAtPoint:origin withAttributes:attr];
  CGContextRestoreGState(ctx);
}

static void
drawVerticalLineInContext(const CGContextRef ctx, CGFloat x, CGFloat y1, CGFloat length, DEDrawLabelBlock label)
{
  CGContextBeginPath(ctx);
  CGContextMoveToPoint(ctx, x, y1);
  CGContextAddLineToPoint(ctx, x, y1 + length);
  CGContextStrokePath(ctx);
  if (label) {
    label(CGPointMake(x, y1 + (length / 2)));
  }
}

static void
drawHorizontalLineInContext(const CGContextRef ctx, CGFloat x1, CGFloat length, CGFloat y, DEDrawLabelBlock label)
{
  CGContextBeginPath(ctx);
  CGContextMoveToPoint(ctx, x1, y);
  CGContextAddLineToPoint(ctx, x1 + length, y);
  CGContextStrokePath(ctx);
  if (label) {
    label(CGPointMake(x1 + (length / 2), y));
  }
}

@end
