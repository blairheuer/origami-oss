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

#import "DRTextLayer.h"

#import <string>

#import <CoreText/CoreText.h>

#import <Utils/DSetterDefines.h>
#import <diamond/foundation/text_settings.h>
#import <diamond/text/DTTextBuilder.h>

@interface DRTextLayer () <DTTextBuilderDelegate>

@property (nonatomic, readonly, copy) NSAttributedString *attributedString;

@end

@implementation DRTextLayer {
  diamond::engine::TextSettings _previousTextSettings;

  DTTextBuilder *_textBuilder;
}

@synthesize attributedString = _attributedString;

- (instancetype)init
{
  self = [super init];
  if (!self) {
    return nil;
  }

  _textBuilder = [DTTextBuilder new];
  _textBuilder.delegate = self;

  // The engine drives all animation explicitly, so suppress Core Animation's
  // implicit cross-fade when -drawInContext: replaces `contents` on redraw.
  // During rapid variable-font axis changes that fade briefly shows the old and
  // new glyphs at once ("ghosting").
  self.actions = @{@"contents" : [NSNull null]};

  return self;
}

- (void)setTextSettings:(diamond::engine::TextSettings)textSettings
{
  if (_previousTextSettings == textSettings) {
    return;
  }

  [_textBuilder applyTextSettings:textSettings];

  if (textSettings.verticalAlignment == diamond::engine::VerticalAlignment::BOTTOM) {
    _verticalAlignment = DRTextVerticalAlignmentBottom;
  } else if (textSettings.verticalAlignment == diamond::engine::VerticalAlignment::MIDDLE) {
    _verticalAlignment = DRTextVerticalAlignmentMiddle;
  } else {
    _verticalAlignment = DRTextVerticalAlignmentTop;
  }

  // Some properties may require us to display so mark as dirty
  [self setNeedsDisplay];

  _previousTextSettings = textSettings;
}

- (void)setFontName:(NSString *)fontName
{
  _textBuilder.fontName = fontName;
}

- (void)setFontSize:(CGFloat)fontSize
{
  _textBuilder.fontSize = fontSize;
}

- (void)setCharacterSpacing:(CGFloat)characterSpacing
{
  _textBuilder.characterSpacing = characterSpacing;
}

- (CGFloat)characterSpacing
{
  return _textBuilder.characterSpacing;
}

- (void)setLineHeight:(CGFloat)lineHeight
{
  _textBuilder.lineHeight = lineHeight;
}

- (CGFloat)lineHeight
{
  return _textBuilder.lineHeight;
}

- (void)setText:(const std::string &)text
{
  [_textBuilder setText:text];
}

- (void)setPlatformName:(NSString *)platformName
{
  _textBuilder.platformName = platformName;
}

- (void)setColor:(DRColor *)color
{
  _textBuilder.color = color;
}

- (void)setBgColor:(DRColor *)bgColor
{
  _textBuilder.bgColor = bgColor;
}

- (void)setStrokeColor:(DRColor *)strokeColor
{
  _textBuilder.strokeColor = strokeColor;
}

- (void)setStrokeWidth:(CGFloat)strokeWidth
{
  _textBuilder.strokeWidth = strokeWidth;
}

- (void)setAlignment:(NSTextAlignment)alignment
{
  _textBuilder.alignment = alignment;
}

- (void)setVerticalAlignment:(DRTextVerticalAlignment)verticalAlignment
{
  DSetterReturnIfSameValue(_verticalAlignment, verticalAlignment);
  _verticalAlignment = verticalAlignment;
  [self setNeedsDisplay];
}

- (void)setBounds:(CGRect)bounds
{
  if (!CGRectEqualToRect(bounds, self.bounds)) {
    [self setNeedsDisplay];
  }

  [super setBounds:bounds];
}

__unused NS_INLINE void _drawStrikeThrough(CTFrameRef frame, CGContextRef ctx)
{
  // Restart the text position in case it has been modified.
  CGContextSetTextPosition(ctx, 0, 0);

  // Get all the individual lines from the frame.
  NSArray<id> *lines = (__bridge NSArray<id> *)CTFrameGetLines(frame);
  if (0 == lines.count) {
    return;
  }

  CGPoint *origins = (CGPoint *)malloc(sizeof(CGPoint) * [lines count]);
  CTFrameGetLineOrigins(frame, CFRangeMake(0, 0), origins);
  NSInteger lineIndex = 0;

  for (id line in lines) {
    CFArrayRef runs = CTLineGetGlyphRuns((CTLineRef)line);

    CGFloat ascent = 0; // Ascent is misleading. It is actually cap height to descender
    CGFloat descent = 0;
    CGFloat ctLineWidth = CTLineGetTypographicBounds((CTLineRef)line, &ascent, &descent, NULL);
    CGRect lineBounds = {origins[lineIndex], CGSizeMake(ctLineWidth, ascent - descent)};

    lineIndex++;
    CGFloat offset = 0;

    for (id run in (__bridge NSArray<id> *)runs) {
      CGFloat width = CTRunGetTypographicBounds((CTRunRef)run, CFRangeMake(0, 0), &ascent, &descent, NULL);

      NSDictionary<NSString *, id> *attributes = (NSDictionary<NSString *, id> *)CTRunGetAttributes((CTRunRef)run);
      NSUnderlineStyle strikeThrough =
        (NSUnderlineStyle)[[attributes objectForKey:DEStrikethroughStyleAttributeName] integerValue];

      if (strikeThrough == NSUnderlineStyleSingle || strikeThrough == NSUnderlineStyleDouble) {
        CGRect bounds = CGRectMake(lineBounds.origin.x + offset, lineBounds.origin.y - descent, width, ascent);

        // The imageBounds are tighter than the typographic bounds. The height changes depending
        // on the text, "xxx" is shorter than "Hy". We only use it to figure out the exact width.
        CGRect runImageBounds = CTRunGetImageBounds((CTRunRef)run, ctx, CFRangeMake(0, 0));
        runImageBounds.origin.x += lineBounds.origin.x;
        runImageBounds.origin.y += lineBounds.origin.y;

        // The strikethrough is a bit to the left of the actual character. We want it to
        // also go a bit to right by the same amount. Without this it draws the line
        // much too far to the right.
        CGFloat leadingExtra = CGRectGetMinX(runImageBounds) - CGRectGetMinX(bounds);
        bounds.size.width = runImageBounds.size.width + 2 * leadingExtra;

        DRColor *color = [attributes objectForKey:NSForegroundColorAttributeName];
        if (!color) {
          continue;
        }
        CGContextSetStrokeColorWithColor(ctx, color.CGColor);

        CGFloat linePosition = round(bounds.size.height / 2.0 + CGRectGetMinY(bounds));

        // The line width for the strike through changes with the size of the font, not the weight.
        // This factor is a bit arbitrary but has produced pleasant results at calculating the correct line width.
        const CGFloat strikeWidthFactor = 16.0;
        CGFloat lineWidth = round(lineBounds.size.height / strikeWidthFactor);

        // Finally we take the line width itself for the line position.
        linePosition -= lineWidth / 2.;

        if (strikeThrough == NSUnderlineStyleSingle) {
          CGContextMoveToPoint(ctx, bounds.origin.x, linePosition);
          CGContextAddLineToPoint(ctx, bounds.origin.x + bounds.size.width, linePosition);
        } else if (strikeThrough == NSUnderlineStyleDouble) {
          // Drawing the double strike just moves the line the length of the line width top and bottom.
          CGContextMoveToPoint(ctx, bounds.origin.x, linePosition - lineWidth);
          CGContextAddLineToPoint(ctx, bounds.origin.x + bounds.size.width, linePosition - lineWidth);

          CGContextMoveToPoint(ctx, bounds.origin.x, linePosition + lineWidth);
          CGContextAddLineToPoint(ctx, bounds.origin.x + bounds.size.width, linePosition + lineWidth);
        }

        CGContextSetLineWidth(ctx, lineWidth);
        CGContextStrokePath(ctx);
      } // end strike through if

      offset += width;
    } // end runs loop
  } // end lines loop

  // cleanup
  free(origins);
}

// For Canvas we want to change the contents scale based on the zoom level.
// CALayer doesn't seem to re-draw custom drawing without returng YES for
// this key here.
#if TARGET_OS_OSX
+ (BOOL)needsDisplayForKey:(NSString *)key
{
  if ([key isEqualToString:@"contentsScale"]) {
    return YES;
  }
  return [super needsDisplayForKey:key];
}

#endif

- (void)renderInContext:(CGContextRef)ctx
{
  [self drawInContext:ctx];
}

- (void)drawInContext:(CGContextRef)ctx
{
  if (!_textBuilder.attributedString) {
    return;
  }

  // In gradient mode, all rendering (background, fill, stroke) is handled by sublayers.
  // drawInContext is a no-op — nothing to draw here.
  if (_gradientMode) {
    return;
  }

  CGRect bounds = self.bounds;

  // Setup
  CGContextSaveGState(ctx);
  CGContextSetShouldSmoothFonts(ctx, false);

  // Flip the coordinate system
  CGContextSetTextMatrix(ctx, CGAffineTransformIdentity);
  CGContextTranslateCTM(ctx, 0, self.bounds.size.height);
  CGContextScaleCTM(ctx, 1.0, -1.0);

  DTTextSizingResult sizing = [_textBuilder layoutWithSize:CGSizeMake(bounds.size.width, bounds.size.height)];

  CGFloat y = [self yOffsetForTextRendering:sizing];
  CGFloat heightSizingDifference = sizing.inputRectUsedForSizing.size.height - self.bounds.size.height;
  CGContextTranslateCTM(ctx, 0, y - heightSizingDifference);

  // This adjustment should be done for the drawing text, but not for drawing the strikethrough
  CGContextSaveGState(ctx);
  CGFloat xOffset = 0;
  if (_textBuilder.alignment == NSTextAlignmentLeft) {
    xOffset = CGRectGetMinX(self.bounds) - CGRectGetMinX(sizing.inputRectUsedForSizing);
  } else if (_textBuilder.alignment == NSTextAlignmentRight) {
    xOffset = CGRectGetMaxX(self.bounds) - CGRectGetMaxX(sizing.inputRectUsedForSizing);
  } else if (_textBuilder.alignment == NSTextAlignmentCenter) {
    xOffset = CGRectGetMidX(self.bounds) - CGRectGetMidX(sizing.inputRectUsedForSizing);
  }
  CGContextTranslateCTM(ctx, xOffset, -sizing.inputRectUsedForSizing.origin.y);

  CTFrameRef frame = (__bridge CTFrameRef)sizing.coreTextFrame;
  CTFrameDraw(frame, ctx);
  CGContextRestoreGState(ctx);

  _drawStrikeThrough(frame, ctx);

  // Cleanup
  CGContextRestoreGState(ctx);
}

- (CGFloat)yOffsetForTextRendering:(DTTextSizingResult)sizing
{
  CGFloat verticalMultiplier = 0;
  if (_verticalAlignment == DRTextVerticalAlignmentMiddle) {
    verticalMultiplier = .5f;
  } else if (_verticalAlignment == DRTextVerticalAlignmentBottom) {
    verticalMultiplier = 1.f;
  }

  CGFloat originY = -(self.bounds.size.height - sizing.boundingRect.size.height) * verticalMultiplier;

  return originY - sizing.boundingRect.origin.y;
}

- (void)textBuilderDidInvalidate:(DTTextBuilder *)textBuilder
{
  [self setNeedsDisplay];
}

- (CGRect)boundingRectWithSize:(CGSize)size
{
  // Treat 0 as automatic or unlimited sizing
  size = {
    .width = size.width == 0 ? CGFLOAT_MAX : size.width,
    .height = size.height == 0 ? CGFLOAT_MAX : size.height,
  };
  CGRect boundingRect = [_textBuilder boundingRectWithSize:size];

  CGFloat scale = self.contentsScale;
  boundingRect.size.height = MIN(size.height, ceil(boundingRect.size.height * scale) / scale);
  boundingRect.size.width = MIN(size.width, ceil(boundingRect.size.width * scale) / scale);

  return boundingRect;
}

- (DEEdgeInsets)insetsToCapHeightAndBaseline
{
  DTTextSizingResult sizing = [_textBuilder layoutWithSize:self.bounds.size];

  CGFloat yOffset = [self yOffsetForTextRendering:sizing];

  CGFloat capHeight = sizing.insetFromTopToCapHeight - yOffset;
  CGFloat baseline = sizing.insetFromTopToBaseline - yOffset;

  return {
    capHeight, // top
    0, // left
    self.bounds.size.height - baseline, // bottom
    0 // right
  };
}

#pragma mark - Gradient Text Support

/// Render mode for text image creation.
typedef NS_ENUM(NSInteger, DRTextRenderMode) {
  // White fill with no stroke (for gradient fill masking)
  DRTextRenderModeFillMask,
  // Fill with actual color and no stroke (for solid fill with gradient stroke)
  DRTextRenderModeFill,
  // Stroke with actual color and transparent fill (for gradient fill with solid stroke)
  DRTextRenderModeStroke,
  // Renders white stroke with no fill (for gradient stroke masking)
  DRTextRenderModeStrokeMask
};

/// Creates a bitmap image of the text with the specified render mode.
- (CGImageRef)_createTextImageWithSize:(CGSize)size scale:(CGFloat)scale mode:(DRTextRenderMode)mode CF_RETURNS_RETAINED
{
  if (!_textBuilder.attributedString || size.width <= 0 || size.height <= 0) {
    return NULL;
  }

  if ((mode == DRTextRenderModeStroke || mode == DRTextRenderModeStrokeMask) && _textBuilder.strokeWidth <= 0) {
    return NULL;
  }

  // Save current state
  DRColor *savedColor = _textBuilder.color;
  DRColor *savedBgColor = _textBuilder.bgColor;
  DRColor *savedStrokeColor = _textBuilder.strokeColor;
  CGFloat savedStrokeWidth = _textBuilder.strokeWidth;
  CGRect savedBounds = self.bounds;
  BOOL savedGradientMode = _gradientMode;

  _textBuilder.bgColor = nil;

  switch (mode) {
    case DRTextRenderModeFillMask:
      _textBuilder.color = [DRColor whiteColor];
      _textBuilder.strokeWidth = 0;
      break;
    case DRTextRenderModeFill:
      _textBuilder.strokeWidth = 0;
      break;
    case DRTextRenderModeStroke:
      _textBuilder.color = [DRColor clearColor];
      break;
    case DRTextRenderModeStrokeMask:
      _textBuilder.color = [DRColor clearColor];
      _textBuilder.strokeColor = [DRColor whiteColor];
      break;
    default:
      break;
  }

  self.bounds = CGRectMake(0, 0, size.width, size.height);

  size_t pixelWidth = static_cast<size_t>(size.width * scale);
  size_t pixelHeight = static_cast<size_t>(size.height * scale);
  size_t bitsPerComponent = 8;
  size_t bytesPerRow = 4 * pixelWidth;

  // Set up bitmap context
  CGColorSpaceRef colorSpace = CGColorSpaceCreateDeviceRGB();
  CGContextRef ctx = CGBitmapContextCreate(
    NULL, pixelWidth, pixelHeight, bitsPerComponent, bytesPerRow, colorSpace, kCGImageAlphaPremultipliedLast);

  CGColorSpaceRelease(colorSpace);

  if (!ctx) {
    // Restore state and return
    _textBuilder.color = savedColor;
    _textBuilder.bgColor = savedBgColor;
    _textBuilder.strokeColor = savedStrokeColor;
    _textBuilder.strokeWidth = savedStrokeWidth;
    self.bounds = savedBounds;
    _gradientMode = savedGradientMode;
    return NULL;
  }

  // Scale from pixels to points
  CGContextScaleCTM(ctx, scale, scale);
  CGContextClearRect(ctx, CGRectMake(0, 0, size.width, size.height));

  // Flip the context since drawInContext flips the context as well
  CGContextTranslateCTM(ctx, 0, size.height);
  CGContextScaleCTM(ctx, 1.0, -1.0);

  // Temporarily disable gradient mode so drawInContext actually renders
  _gradientMode = NO;
  [self drawInContext:ctx];

  // Create the image
  CGImageRef image = CGBitmapContextCreateImage(ctx);
  CGContextRelease(ctx);

  // Restore original state
  _gradientMode = savedGradientMode;
  _textBuilder.color = savedColor;
  _textBuilder.bgColor = savedBgColor;
  _textBuilder.strokeColor = savedStrokeColor;
  _textBuilder.strokeWidth = savedStrokeWidth;
  self.bounds = savedBounds;

  return image;
}

- (CGImageRef)createTextMaskImageWithSize:(CGSize)size scale:(CGFloat)scale
{
  return [self _createTextImageWithSize:size scale:scale mode:DRTextRenderModeFillMask];
}

- (CGImageRef)createTextStrokeImageWithSize:(CGSize)size scale:(CGFloat)scale
{
  return [self _createTextImageWithSize:size scale:scale mode:DRTextRenderModeStroke];
}

- (CGImageRef)createTextStrokeMaskImageWithSize:(CGSize)size scale:(CGFloat)scale
{
  return [self _createTextImageWithSize:size scale:scale mode:DRTextRenderModeStrokeMask];
}

- (CGImageRef)createTextFillImageWithSize:(CGSize)size scale:(CGFloat)scale
{
  return [self _createTextImageWithSize:size scale:scale mode:DRTextRenderModeFill];
}

@end
