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

#import "DRCompositedLayerImage.h"

#import <cmath>

#import <Metal/Metal.h>
#import <QuartzCore/CARenderer.h>

#import <Common/DRMainColorSpace.h>
#import <Utils/DESafeAccess.h>

NS_ASSUME_NONNULL_BEGIN

static id<MTLCommandQueue> _Nullable _commandQueue(void)
{
  static id<MTLCommandQueue> queue;
  static dispatch_once_t onceToken;
  dispatch_once(&onceToken, ^{
    queue = [MTLCreateSystemDefaultDevice() newCommandQueue];
  });
  return queue;
}

static id<MTLTexture> _Nullable _renderTarget(id<MTLDevice> device, NSUInteger width, NSUInteger height)
{
  MTLTextureDescriptor *const descriptor =
    [MTLTextureDescriptor texture2DDescriptorWithPixelFormat:MTLPixelFormatBGRA8Unorm
                                                       width:width
                                                      height:height
                                                   mipmapped:NO];
  descriptor.usage = MTLTextureUsageRenderTarget | MTLTextureUsageShaderRead;
  descriptor.storageMode = MTLStorageModePrivate;
  return [device newTextureWithDescriptor:descriptor];
}

static void _clear(id<MTLTexture> texture, id<MTLCommandQueue> queue)
{
  MTLRenderPassDescriptor *const pass = [MTLRenderPassDescriptor renderPassDescriptor];
  pass.colorAttachments[0].texture = texture;
  pass.colorAttachments[0].loadAction = MTLLoadActionClear;
  pass.colorAttachments[0].storeAction = MTLStoreActionStore;
  pass.colorAttachments[0].clearColor = MTLClearColorMake(0, 0, 0, 0);
  id<MTLCommandBuffer> const commandBuffer = [queue commandBuffer];
  [[commandBuffer renderCommandEncoderWithDescriptor:pass] endEncoding];
  [commandBuffer commit];
}

/// Metal layers present their frames on their own; draw each now and have its frame go with this transaction, so the
/// capture has it (DRShaderLayer draws on layout).
static void _drawMetalLayersWithTransaction(CALayer *layer)
{
  if (CAMetalLayer *const metalLayer = DESafeCastToClass(layer, CAMetalLayer)) {
    metalLayer.presentsWithTransaction = YES;
    [metalLayer setNeedsLayout];
    [metalLayer layoutIfNeeded];
  }
  for (CALayer *sublayer in layer.sublayers) {
    _drawMetalLayersWithTransaction(sublayer);
  }
}

/// Renders `layer` into `texture`, `layer`'s frame origin at the texture's origin and `scale` pixels per point.
static void
_render(CALayer *layer, CGFloat scale, id<MTLTexture> texture, id<MTLCommandQueue> queue, CGColorSpaceRef colorSpace)
{
  const CGRect pixelBounds = CGRectMake(0, 0, texture.width, texture.height);
  CARenderer *const renderer = [CARenderer rendererWithMTLTexture:texture
                                                          options:@ {
                                                            kCARendererMetalCommandQueue : queue,
                                                            kCARendererColorSpace : (__bridge id)colorSpace,
                                                          }];
  CALayer *const captureRoot = [CALayer layer];
  CALayer *const superlayer = layer.superlayer;
  const NSUInteger index = superlayer ? [superlayer.sublayers indexOfObjectIdenticalTo:layer] : NSNotFound;
  const CGRect frame = layer.frame;

  [CATransaction begin];
  [CATransaction setDisableActions:YES];
  // As the window's flipped views present the tree, so layer contents (Metal and shader layers) keep their orientation.
  captureRoot.geometryFlipped = YES;
  captureRoot.anchorPoint = CGPointZero;
  captureRoot.position = CGPointZero;
  captureRoot.bounds = pixelBounds;
  captureRoot.sublayerTransform =
    CATransform3DTranslate(CATransform3DMakeScale(scale, scale, 1), -frame.origin.x, -frame.origin.y, 0);
  [captureRoot addSublayer:layer];
  _drawMetalLayersWithTransaction(layer);
  renderer.layer = captureRoot;
  renderer.bounds = pixelBounds;
  [CATransaction commit];
  [CATransaction flush];

  _clear(texture, queue);
  [renderer beginFrameAtTime:CACurrentMediaTime() timeStamp:nil];
  [renderer addUpdateRect:pixelBounds];
  [renderer render];
  [renderer endFrame];

  [CATransaction begin];
  [CATransaction setDisableActions:YES];
  renderer.layer = nil;
  [layer removeFromSuperlayer];
  if (index != NSNotFound) {
    [superlayer insertSublayer:layer atIndex:static_cast<unsigned>(index)];
  }
  [CATransaction commit];
}

static CGImageRef _Nullable _copyImage(id<MTLTexture> texture, id<MTLCommandQueue> queue, CGColorSpaceRef colorSpace)
{
  const NSUInteger bytesPerRow = texture.width * 4;
  id<MTLBuffer> const pixels = [queue.device newBufferWithLength:bytesPerRow * texture.height
                                                         options:MTLResourceStorageModeShared];
  id<MTLCommandBuffer> const commandBuffer = [queue commandBuffer];
  id<MTLBlitCommandEncoder> const blit = [commandBuffer blitCommandEncoder];
  if (!pixels || !blit) {
    return nil;
  }
  [blit copyFromTexture:texture
                 sourceSlice:0
                 sourceLevel:0
                sourceOrigin:MTLOriginMake(0, 0, 0)
                  sourceSize:MTLSizeMake(texture.width, texture.height, 1)
                    toBuffer:pixels
           destinationOffset:0
      destinationBytesPerRow:bytesPerRow
    destinationBytesPerImage:bytesPerRow * texture.height];
  [blit endEncoding];
  [commandBuffer commit];
  [commandBuffer waitUntilCompleted];
  // Core Animation renders bottom-up under the flipped capture root; images go top-down.
  NSMutableData *const data = [NSMutableData dataWithLength:pixels.length];
  const uint8_t *const source = static_cast<const uint8_t *>(pixels.contents);
  uint8_t *const destination = static_cast<uint8_t *>(data.mutableBytes);
  for (NSUInteger row = 0; row < texture.height; row++) {
    memcpy(destination + row * bytesPerRow, source + (texture.height - 1 - row) * bytesPerRow, bytesPerRow);
  }
  CGDataProviderRef const provider = CGDataProviderCreateWithCFData((__bridge CFDataRef)data);
  CGImageRef const image =
    CGImageCreate(texture.width,
                  texture.height,
                  8,
                  32,
                  bytesPerRow,
                  colorSpace,
                  kCGBitmapByteOrder32Little | static_cast<CGBitmapInfo>(kCGImageAlphaPremultipliedFirst),
                  provider,
                  NULL,
                  false,
                  kCGRenderingIntentDefault);
  CGDataProviderRelease(provider);
  return image;
}

DRImage *_Nullable DRCompositedLayerImage(CALayer *layer, CGFloat scale)
{
  const CGSize size = layer.frame.size;
  const NSUInteger width = static_cast<NSUInteger>(std::ceil(size.width * scale));
  const NSUInteger height = static_cast<NSUInteger>(std::ceil(size.height * scale));
  id<MTLCommandQueue> const queue = _commandQueue();
  id<MTLTexture> const texture = width > 0 && height > 0 && queue ? _renderTarget(queue.device, width, height) : nil;
  if (!texture) {
    return nil;
  }
#if TARGET_OS_OSX
  CGColorSpaceRef const colorSpace = CGColorSpaceRetain([[DRMainColorSpace deviceColorSpace] colorSpace].CGColorSpace);
#else
  CGColorSpaceRef const colorSpace = CGColorSpaceCreateWithName(kCGColorSpaceSRGB);
#endif
  _render(layer, scale, texture, queue, colorSpace);
  CGImageRef const image = _copyImage(texture, queue, colorSpace);
  CGColorSpaceRelease(colorSpace);
  if (!image) {
    return nil;
  }
  DRImage *const result = [DRImage imageWithCGImage:image scale:scale];
  CGImageRelease(image);
  return result;
}

NS_ASSUME_NONNULL_END
