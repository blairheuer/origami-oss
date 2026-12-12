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

#import "DRCAMetalLayer.h"

#import <mutex>

#import <Metal/Metal.h>

#import <DEReportObjC/DEReportObjC.h>
#import <RendererBase/DRImage.h>
#import <diamond/MediaCore/DRPixelBuffer.h>
#import <diamond/foundation/enum_schema_helpers.h>

NS_ASSUME_NONNULL_BEGIN

using namespace diamond;

@implementation DRCAMetalLayer {
  id<MTLRenderPipelineState> _pipelineState;
  std::array<id<MTLBuffer>, engine::to_underlying(metal::TextureVertices::MAX) + 1> _vertices;
  NSUInteger _verticesCount;

  std::mutex _textureMutex;
  id<MTLTexture> _textureY;
  id<MTLTexture> _textureU;
  id<MTLTexture> _textureV;
  id<MTLTexture> _textureRGBA;
  BOOL _isMirrored;
  CGSize _textureSize;
  diamond::metal::TextureVertices _verticesType;

  id<CAMetalDrawable> _currentDrawable;
}

- (id)init
{
  self = [super init];
  if (!self) {
    return nil;
  }

  [self setDevice:MTLCreateSystemDefaultDevice()];
  [self setOpaque:NO];
  [self setPixelFormat:MTLPixelFormatBGRA8Unorm];
  [self setColorspace:CGColorSpaceCreateWithName(kCGColorSpaceSRGB)];
  [self setFramebufferOnly:NO];
  _isMirrored = NO;
  _textureSize = CGSizeZero;
  _verticesType = metal::TextureVertices::DEFAULT;

  return self;
}

- (BOOL)_setupRenderPipeline
{
  for (uint8_t i = 0; i <= engine::to_underlying(metal::TextureVertices::MAX); i++) {
    const auto v = diamond::metal::textureVertices(static_cast<metal::TextureVertices>(i));
    _vertices[i] = [self.device newBufferWithBytes:v.bufferPtr length:v.length options:MTLResourceStorageModeShared];
    _verticesCount = v.count;
  }

  NSError *error = nil;
  auto library = [self.device newLibraryWithSource:diamond::metal::shaderYCbCrAndRGBASource()
                                           options:[MTLCompileOptions new]
                                             error:&error];

  if (error) {
    DEReportMustFix(@"Error creating the metal shader:\n%@", error);
    return NO;
  }

  auto pipelineStateDescriptor = [MTLRenderPipelineDescriptor new];
  pipelineStateDescriptor.vertexFunction = [library newFunctionWithName:@"vertexShader"];
  pipelineStateDescriptor.fragmentFunction = [library newFunctionWithName:@"samplingShader"];
  pipelineStateDescriptor.colorAttachments[0].pixelFormat = self.pixelFormat;

  _pipelineState = [self.device newRenderPipelineStateWithDescriptor:pipelineStateDescriptor error:&error];
  if (error) {
    DEReportMustFix(@"Error creating Metal Pipeline state:\n%@", error);
    return NO;
  }

  return YES;
}

- (void)updateImageBuffer:(const std::shared_ptr<diamond::media::DRPixelBuffer> &)buffer
{
  auto pixelBuffer = buffer->pixelBuffer();
  const BOOL mirrored = buffer->needsMirroring();
  auto &pixelBufferRef = *pixelBuffer;
  const auto imageMetadata = pixelBuffer->getImageMetadata();

  if (pixelBuffer->getBufferFormat() == diamond::media::PixelBufferFormat::BGRA) {
    auto textureRGBA = diamond::metal::textureFromPixelBuffer(
      self.device, pixelBufferRef, diamond::media::IPixelBuffer::YUVComponent::BGRA);

    if (textureRGBA == nil) {
      DEReportWarning(@"RGBA Texture is empty");
      return;
    }

    {
      std::lock_guard<std::mutex> l(_textureMutex);
      std::swap(_textureRGBA, textureRGBA);
      _isMirrored = mirrored;
      if (imageMetadata.rotation == 90) {
        _verticesType = metal::TextureVertices::ROTATE_90_CLOCKWISE;
      } else if (imageMetadata.flipVertically) {
        _verticesType = mirrored ? metal::TextureVertices::MIRRORED_AND_FLIPPED : metal::TextureVertices::FLIPPED;
      } else {
        _verticesType = mirrored ? metal::TextureVertices::MIRRORED : metal::TextureVertices::DEFAULT;
      }
      _textureY = _textureU = _textureV = nil;
      _textureSize = CGSizeMake(imageMetadata.width, imageMetadata.height);
    }
  } else {
    auto textureY = diamond::metal::textureFromPixelBuffer(
      self.device, pixelBufferRef, diamond::media::IPixelBuffer::YUVComponent::Y);
    auto textureU = diamond::metal::textureFromPixelBuffer(
      self.device, pixelBufferRef, diamond::media::IPixelBuffer::YUVComponent::U);
    auto textureV = diamond::metal::textureFromPixelBuffer(
      self.device, pixelBufferRef, diamond::media::IPixelBuffer::YUVComponent::V);

    if (textureY == nil || textureU == nil || textureV == nil) {
      DEReportWarning(@"YUV textures are empty, this is unexpected");
      return;
    }

    {
      std::lock_guard<std::mutex> l(_textureMutex);
      std::swap(_textureY, textureY);
      std::swap(_textureU, textureU);
      std::swap(_textureV, textureV);
      _isMirrored = mirrored;
      if (imageMetadata.rotation == 90) {
        _verticesType = metal::TextureVertices::ROTATE_90_CLOCKWISE;
      } else {
        _verticesType = mirrored ? metal::TextureVertices::MIRRORED : metal::TextureVertices::DEFAULT;
      }
      _textureRGBA = nil;
      _textureSize = CGSizeMake(imageMetadata.width, imageMetadata.height);
    }
  }

  auto __weak weakSelf = self;
  dispatch_async(dispatch_get_main_queue(), ^{
    [weakSelf setNeedsLayout];
  });
}

- (void)layoutSublayers
{
  [super layoutSublayers];

  // Create the render pipeline if it's not created yet.
  if (nil == _pipelineState) {
    const BOOL success = [self _setupRenderPipeline];
    if (!success) {
      return;
    }
  }

  id<CAMetalDrawable> drawable = [self nextDrawable];
  if (!drawable) {
    return;
  }

  id<MTLTexture> texture = drawable.texture;

  MTLRenderPassDescriptor *passDescriptor = [MTLRenderPassDescriptor renderPassDescriptor];
  passDescriptor.colorAttachments[0].texture = texture;
  passDescriptor.colorAttachments[0].loadAction = MTLLoadActionClear;
  passDescriptor.colorAttachments[0].storeAction = MTLStoreActionStore;
  passDescriptor.colorAttachments[0].clearColor = MTLClearColorMake(0.0, 0.0, 0.0, 0.0);

  id<MTLCommandQueue> commandQueue = [self.device newCommandQueue];
  id<MTLCommandBuffer> commandBuffer = [commandQueue commandBuffer];
  id<MTLRenderCommandEncoder> commandEncoder = [commandBuffer renderCommandEncoderWithDescriptor:passDescriptor];

  id<MTLTexture> textureY;
  id<MTLTexture> textureU;
  id<MTLTexture> textureV;
  id<MTLTexture> textureRGBA;
  BOOL isMirrored = NO;
  diamond::metal::TextureVertices verticesType;
  CGSize textureSize = CGSizeZero;
  {
    std::lock_guard<std::mutex> l(_textureMutex);
    textureY = _textureY;
    textureU = _textureU;
    textureV = _textureV;
    textureRGBA = _textureRGBA;
    isMirrored = _isMirrored;
    verticesType = _verticesType;
    textureSize = _textureSize;
  }

  if (verticesType == metal::TextureVertices::ROTATE_90_CLOCKWISE) {
    // For 90-degree rotation, swap dimensions for the drawable
    self.drawableSize = CGSizeMake(textureSize.height, textureSize.width);
    self.contentsGravity = kCAGravityResizeAspect;
  } else {
    self.drawableSize = textureSize;
  }

  MTLViewport viewport {.originX = 0,
                        .originY = 0,
                        .width = self.drawableSize.width,
                        .height = self.drawableSize.height,
                        .znear = -1.0,
                        .zfar = 1.0};

  // Set the region of the drawable to draw into.
  [commandEncoder setViewport:viewport];
  [commandEncoder setRenderPipelineState:_pipelineState];
  [commandEncoder setVertexBuffer:_vertices[engine::to_underlying(verticesType)] offset:0 atIndex:0];

  [commandEncoder setFragmentTexture:textureY atIndex:0];
  [commandEncoder setFragmentTexture:textureU atIndex:1];
  [commandEncoder setFragmentTexture:textureV atIndex:2];
  [commandEncoder setFragmentTexture:textureRGBA atIndex:3];
  const diamond::metal::ColorMatrixDescriptor colorMatrix =
    textureRGBA ? diamond::metal::emptyColorMatrix() : diamond::metal::colorMatrix();

  [commandEncoder setFragmentBytes:colorMatrix.bufferPtr length:colorMatrix.length atIndex:0];

  [commandEncoder drawPrimitives:MTLPrimitiveTypeTriangleStrip vertexStart:0 vertexCount:_verticesCount];

  [commandEncoder endEncoding];

  auto __weak weakSelf = self;
  [commandBuffer addCompletedHandler:^(id<MTLCommandBuffer> _Nonnull) {
    if (auto strongSelf = weakSelf) {
      strongSelf->_currentDrawable = drawable;
    }
  }];
  [commandBuffer presentDrawable:drawable];
  [commandBuffer commit];
}

- (nullable DRImage *)snapshot
{
  id<MTLTexture> texture = _currentDrawable.texture;
  CGImageRef cgImage = _textureToCGImage(texture);
  if (cgImage) {
    DRImage *img = [DRImage imageWithCGImage:cgImage scale:1.];
    CGImageRelease(cgImage);
    return img;
  }
  return nil;
}

static void _releaseMallocBytes(void *info, const void *data, size_t size)
{
  free(const_cast<void *>(data));
}

static CF_RETURNS_RETAINED _Nullable CGImageRef _textureToCGImage(id<MTLTexture> texture)
{
  if (texture == nil) {
    return nullptr;
  }

  const size_t w = texture.width;
  const size_t h = texture.height;
  const size_t bitsPerComponent = 8;
  const size_t bytesPerRow = 4 * w;
  CGColorSpaceRef space = CGColorSpaceCreateDeviceRGB();
  CGBitmapInfo bitmapInfo = kCGBitmapByteOrder32Little | static_cast<CGBitmapInfo>(kCGImageAlphaNoneSkipFirst);
  void *bytes = malloc(bytesPerRow * h);
  [texture getBytes:bytes bytesPerRow:bytesPerRow fromRegion:MTLRegionMake2D(0, 0, w, h) mipmapLevel:0];

  const CGDataProviderRef dataProvider = CGDataProviderCreateWithData(nil, bytes, bytesPerRow * h, _releaseMallocBytes);
  CGImageRef imageRef = CGImageCreate(
    w, h, bitsPerComponent, 32, bytesPerRow, space, bitmapInfo, dataProvider, nil, true, kCGRenderingIntentDefault);
  CGColorSpaceRelease(space);
  CGDataProviderRelease(dataProvider);
  return imageRef;
}

@end

NS_ASSUME_NONNULL_END
