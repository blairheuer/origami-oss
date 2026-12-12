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

#import "NSImage+Color.h"

NS_ASSUME_NONNULL_BEGIN

@interface DETintedImage : NSImage
@property (nonatomic, readwrite, copy) NSColor *tintColor;
@property (nonatomic, readwrite, assign) NSCompositingOperation compositingOperation;
@end

@implementation DETintedImage

- (id)copyWithZone:(nullable NSZone *)zone
{
  DETintedImage *copy = [[DETintedImage alloc] initWithSize:self.size];
  copy.tintColor = _tintColor;
  copy.compositingOperation = _compositingOperation;
  for (NSImageRep *rep in self.representations) {
    [copy addRepresentation:[rep copy]];
  }
  return copy;
}

- (void)_tint:(CGRect)rect
{
  [_tintColor setFill];
  NSRectFillUsingOperation(rect, _compositingOperation);
}

- (void)drawInRect:(NSRect)dstSpacePortionRect
          fromRect:(NSRect)srcSpacePortionRect
         operation:(NSCompositingOperation)op
          fraction:(CGFloat)requestedAlpha
    respectFlipped:(BOOL)respectContextIsFlipped
             hints:(nullable NSDictionary<NSImageHintKey, id> *)hints
{
  [super drawInRect:dstSpacePortionRect
           fromRect:srcSpacePortionRect
          operation:op
           fraction:requestedAlpha
     respectFlipped:respectContextIsFlipped
              hints:hints];
  [self _tint:dstSpacePortionRect];
}

- (void)drawInRect:(NSRect)rect
{
  [super drawInRect:rect];
  [self _tint:rect];
}

- (void)drawInRect:(NSRect)rect fromRect:(NSRect)fromRect operation:(NSCompositingOperation)op fraction:(CGFloat)delta
{
  [super drawInRect:(NSRect)rect fromRect:fromRect operation:op fraction:delta];
  [self _tint:rect];
}

- (void)drawAtPoint:(NSPoint)point
           fromRect:(NSRect)fromRect
          operation:(NSCompositingOperation)op
           fraction:(CGFloat)delta
{
  [super drawAtPoint:point fromRect:fromRect operation:op fraction:delta];
  [self _tint:CGRectMake(0, 0, self.size.width, self.size.height)];
}

static CGBlendMode _compositingOperationToBlendMode(NSCompositingOperation compositingOperation)
{
  switch (compositingOperation) {
    case NSCompositingOperationSourceOver:
      return kCGBlendModeNormal;
    case NSCompositingOperationClear:
      return kCGBlendModeClear;
    case NSCompositingOperationCopy:
      return kCGBlendModeCopy;
    case NSCompositingOperationSourceIn:
      return kCGBlendModeSourceIn;
    case NSCompositingOperationSourceOut:
      return kCGBlendModeSourceOut;
    case NSCompositingOperationSourceAtop:
      return kCGBlendModeSourceAtop;
    case NSCompositingOperationDestinationOver:
      return kCGBlendModeDestinationOver;
    case NSCompositingOperationDestinationIn:
      return kCGBlendModeDestinationIn;
    case NSCompositingOperationDestinationOut:
      return kCGBlendModeDestinationOut;
    case NSCompositingOperationDestinationAtop:
      return kCGBlendModeDestinationAtop;
    case NSCompositingOperationXOR:
      return kCGBlendModeXOR;
    case NSCompositingOperationPlusDarker:
      return kCGBlendModePlusDarker;
    case NSCompositingOperationPlusLighter:
      return kCGBlendModePlusLighter;
    case NSCompositingOperationMultiply:
      return kCGBlendModeMultiply;
    case NSCompositingOperationScreen:
      return kCGBlendModeScreen;
    case NSCompositingOperationOverlay:
      return kCGBlendModeOverlay;
    case NSCompositingOperationDarken:
      return kCGBlendModeDarken;
    case NSCompositingOperationLighten:
      return kCGBlendModeLighten;
    case NSCompositingOperationColorDodge:
      return kCGBlendModeColorDodge;
    case NSCompositingOperationColorBurn:
      return kCGBlendModeColorBurn;
    case NSCompositingOperationSoftLight:
      return kCGBlendModeSoftLight;
    case NSCompositingOperationHardLight:
      return kCGBlendModeHardLight;
    case NSCompositingOperationDifference:
      return kCGBlendModeDifference;
    case NSCompositingOperationExclusion:
      return kCGBlendModeExclusion;
    case NSCompositingOperationHue:
      return kCGBlendModeHue;
    case NSCompositingOperationSaturation:
      return kCGBlendModeSaturation;
    case NSCompositingOperationColor:
      return kCGBlendModeColor;
    case NSCompositingOperationLuminosity:
      return kCGBlendModeLuminosity;
    case NSCompositingOperationHighlight:
    default:
      return kCGBlendModeNormal;
  }
}

/**
 Fun Fact: NSImageView will draw images using -[NSImage drawInRect:...] if you subclass NSImageView and override -drawRect.
 Raw NSImageView will call this instead (so it can shove the CGImage in the contents of NSImageViewBackingLayer.
 So we need to re-implement the tinting in this method too.

 Many Bothans died to bring us this information.
 */
- (nullable CGImageRef)CGImageForProposedRect:(nullable NSRect *)proposedDestRect
                                      context:(nullable NSGraphicsContext *)referenceContext
                                        hints:(nullable NSDictionary<NSImageHintKey, id> *)hints
{
  CGImageRef original = [super CGImageForProposedRect:proposedDestRect context:referenceContext hints:hints];
  if (!original) {
    return NULL;
  }

  CGContextRef context = CGBitmapContextCreate(
    NULL,
    CGImageGetWidth(original),
    CGImageGetHeight(original),
    CGImageGetBitsPerComponent(original),
    CGImageGetBytesPerRow(original),
    CGImageGetColorSpace(original),
    CGBitmapInfoMake(
      kCGImageAlphaPremultipliedFirst, kCGImageComponentInteger, kCGImageByteOrderDefault, kCGImagePixelFormatPacked));
  if (context) {
    const CGRect r = CGRectMake(0, 0, CGImageGetWidth(original), CGImageGetHeight(original));
    CGContextClearRect(context, r);
    CGContextDrawImage(context, r, original);
    CGContextSetFillColorWithColor(context, _tintColor.CGColor);
    CGContextSetBlendMode(context, _compositingOperationToBlendMode(_compositingOperation));
    CGContextFillRect(context, r);
    CGImageRef composited = CGBitmapContextCreateImage(context);
    CGContextRelease(context);
    if (composited) {
      return (CGImageRef)CFAutorelease(composited);
    }
  }
  return original;
}

@end

@implementation NSImage (Color)

- (NSImage *)tintWithColor:(NSColor *)color
{
  return [self compositeOperation:NSCompositingOperationSourceAtop withColor:color];
}

- (NSImage *)replaceWithColor:(NSColor *)color
{
  return [self compositeOperation:NSCompositingOperationSourceIn withColor:color];
}

/**
 If you were to look for "how to tint NSImage", the internet has agreed on the wrong answer.
 NSImages loaded with +imageNamed: have mulitple representations (@1x, @2x, etc).
 If you were to use the conventional wisdom: lockFocus, recomposite, unlockFocus, you blow away
 all but one of the reps. Which means that the single rep will now get scaled up/down when rendered
 on a non-native resolution screen.

 Ideally this would all be in an image view. However there's many views that draw images: buttons, imageViews, layers.
 So it's still convenient to tint the image itself.

 To do this we have to tint on the fly using DETintedImage.
 */
- (NSImage *)compositeOperation:(NSCompositingOperation)operation withColor:(NSColor *)color
{
  DETintedImage *tinted = [[DETintedImage alloc] init];
  tinted.size = self.size;
  tinted.tintColor = color;
  tinted.compositingOperation = operation;
  for (NSImageRep *rep in self.representations) {
    [tinted addRepresentation:[rep copy]];
  }
  return tinted;
}

@end

NS_ASSUME_NONNULL_END
