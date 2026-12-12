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

#import "DRMetalUtils.h"

#import <MetalKit/MetalKit.h>

#import <DEReportObjC/DEReportObjC.h>

#if !defined(_STRINGIFY)
#define __STRINGIFY(_x) #_x
#define _STRINGIFY(_x) __STRINGIFY(_x)
#endif

namespace diamond::metal {
struct PixelBufferDescriptor {
  const uint8_t *_Nullable bufferPtr = nullptr;
  size_t width = 0;
  size_t height = 0;
  size_t bytesPerRow = 0;
  MTLPixelFormat pixelFormat = MTLPixelFormatR8Unorm;
};

NSString *shaderYCbCrAndRGBASource()
{
  return [NSString
    stringWithFormat:@"#include <metal_stdlib>\n#include <simd/simd.h>\n#line 0\n%s",
                     _STRINGIFY(
                       using namespace metal;

                       typedef struct {
                         float4 position [[position]];
                         float2 textureCoordinate;
                       } RasterizerData;

                       typedef struct {
                         vector_float2 position;
                         vector_float2 textureCoordinate;
                       } Vertex;

                       vertex RasterizerData vertexShader(uint vertexID [[vertex_id]],
                                                          constant Vertex * vertexArray [[buffer(0)]])

                       {
                         RasterizerData out;
                         out.position =
                           vector_float4(vertexArray[vertexID].position.x, vertexArray[vertexID].position.y, 0.0, 1.0);
                         out.textureCoordinate = vertexArray[vertexID].textureCoordinate;
                         return out;
                       }

                       fragment float4 samplingShader(RasterizerData in [[stage_in]],
                                                      texture2d<float> textureY [[texture(0)]],
                                                      texture2d<float> textureCb [[texture(1)]],
                                                      texture2d<float> textureCr [[texture(2)]],
                                                      texture2d<float> textureRGBA [[texture(3)]],
                                                      constant matrix_float4x4 & colorConversion [[buffer(0)]]
                       ) {
                         constexpr sampler textureSampler(mag_filter::linear, min_filter::linear);

                         const float4 yCbCrSample = float4(textureY.sample(textureSampler, in.textureCoordinate).r,
                                                           textureCb.sample(textureSampler, in.textureCoordinate).r,
                                                           textureCr.sample(textureSampler, in.textureCoordinate).r,
                                                           1.0);

                         const float4 yuv = yCbCrSample * colorConversion;
                         const float4 colorSample = textureRGBA.sample(textureSampler, in.textureCoordinate);

                         // In reality we should only get either yCbCr textures or rgba. Instead of branching, we're just adding the colors which for one of them should be 0 meanining no-op
                         return float4(
                           colorSample.r + yuv.r, colorSample.g + yuv.g, colorSample.b + yuv.b, colorSample.a + yuv.a);
                       })];
}

const ColorMatrixDescriptor colorMatrix()
{
  // default BT.601
  static constexpr const float matrix[16] = {
    1.164383562f,
    6.31935E-17f,
    1.596026786f,
    -0.874202218f,
    1.164383562f,
    -0.39176229f,
    -0.812967647f,
    0.531667823f,
    1.164383562f,
    2.017232143f,
    1.11979E-16f,
    -1.085630789f,
    .0f,
    .0f,
    .0f,
    1.0f,
  };
  return {
    .bufferPtr = &matrix,
    .length = sizeof(matrix),
  };
}

const ColorMatrixDescriptor emptyColorMatrix()
{
  static constexpr const float matrix[16] = {
    0.f,
    0.f,
    0.f,
    0.f,
    0.f,
    0.f,
    0.f,
    0.f,
    0.f,
    0.f,
    0.f,
    0.f,
    0.f,
    0.f,
    0.f,
    0.f,
  };

  return {
    .bufferPtr = &matrix,
    .length = sizeof(matrix),
  };
}

const VerticesDescriptor textureVertices(const TextureVertices v)
{
  struct Vertex {
    vector_float2 position;
    vector_float2 coordinate;
  };

  static constexpr const Vertex defaultVertices[] = {
    // Pixel positions, Texture coordinates
    Vertex {vector_float2 {1, -1}, vector_float2 {1.f, 1.f}},
    Vertex {vector_float2 {-1, -1}, vector_float2 {.0f, 1.f}},
    Vertex {vector_float2 {1, 1}, vector_float2 {1.f, .0f}},
    Vertex {vector_float2 {-1, 1}, vector_float2 {.0f, .0f}},
  };

  static constexpr const Vertex mirroredVertices[] = {
    // Pixel positions, Texture coordinates
    Vertex {vector_float2 {1, -1}, vector_float2 {0.f, 1.f}},
    Vertex {vector_float2 {-1, -1}, vector_float2 {1.0f, 1.f}},
    Vertex {vector_float2 {1, 1}, vector_float2 {0.f, .0f}},
    Vertex {vector_float2 {-1, 1}, vector_float2 {1.0f, .0f}},
  };

  static constexpr const Vertex flippedVertices[] = {
    // Pixel positions, Texture coordinates
    Vertex {vector_float2 {1, -1}, vector_float2 {1.f, 0.f}},
    Vertex {vector_float2 {-1, -1}, vector_float2 {.0f, 0.f}},
    Vertex {vector_float2 {1, 1}, vector_float2 {1.f, 1.f}},
    Vertex {vector_float2 {-1, 1}, vector_float2 {.0f, 1.0f}},
  };

  static constexpr const Vertex flippedMirroredVertices[] = {
    // Pixel positions, Texture coordinates
    Vertex {vector_float2 {1, -1}, vector_float2 {0.f, 0.f}},
    Vertex {vector_float2 {-1, -1}, vector_float2 {1.0f, 0.f}},
    Vertex {vector_float2 {1, 1}, vector_float2 {0.f, 1.0f}},
    Vertex {vector_float2 {-1, 1}, vector_float2 {1.0f, 1.0f}},
  };

  // 90° clockwise rotation: rotates landscape-left (sensor native) to portrait display
  // For 90° CW rotation:
  // - Screen top-right (1,1) samples from texture top-left (0, 0)
  // - Screen top-left (-1,1) samples from texture bottom-left (0, 1)
  // - Screen bottom-right (1,-1) samples from texture top-right (1, 0)
  // - Screen bottom-left (-1,-1) samples from texture bottom-right (1, 1)
  static constexpr const Vertex rotated90CWVertices[] = {
    // Pixel positions, Texture coordinates (rotated 90° CW)
    Vertex {vector_float2 {1, -1}, vector_float2 {1.f, 0.f}}, // bottom-right -> texture top-right
    Vertex {vector_float2 {-1, -1}, vector_float2 {1.f, 1.f}}, // bottom-left -> texture bottom-right
    Vertex {vector_float2 {1, 1}, vector_float2 {0.f, 0.f}}, // top-right -> texture top-left
    Vertex {vector_float2 {-1, 1}, vector_float2 {0.f, 1.f}}, // top-left -> texture bottom-left
  };

  switch (v) {
    case TextureVertices::DEFAULT:
      return {
        .bufferPtr = &defaultVertices,
        .length = sizeof(defaultVertices),
        .count = sizeof(defaultVertices) / sizeof(defaultVertices[0]),
      };
    case TextureVertices::MIRRORED:
      return {
        .bufferPtr = &mirroredVertices,
        .length = sizeof(mirroredVertices),
        .count = sizeof(mirroredVertices) / sizeof(mirroredVertices[0]),
      };
    case TextureVertices::FLIPPED:
      return {
        .bufferPtr = &flippedVertices,
        .length = sizeof(flippedVertices),
        .count = sizeof(flippedVertices) / sizeof(flippedVertices[0]),
      };
    case TextureVertices::MIRRORED_AND_FLIPPED:
      return {
        .bufferPtr = &flippedMirroredVertices,
        .length = sizeof(flippedMirroredVertices),
        .count = sizeof(flippedMirroredVertices) / sizeof(flippedMirroredVertices[0]),
      };
    case TextureVertices::ROTATE_90_CLOCKWISE:
      return {
        .bufferPtr = &rotated90CWVertices,
        .length = sizeof(rotated90CWVertices),
        .count = sizeof(rotated90CWVertices) / sizeof(rotated90CWVertices[0]),
      };
    default:
      DE_SWITCH_UNEXPECTED_VALUE_REPORT_AND_ABORT(TextureVertices, v);
  }
}

static id<MTLTexture>
newTexture(id<MTLDevice> device, const MTLPixelFormat pixelFormat, const size_t width, const size_t height)
{
  const auto textureDescriptor = [MTLTextureDescriptor new];
  textureDescriptor.pixelFormat = pixelFormat;
  textureDescriptor.width = width;
  textureDescriptor.height = height;
  return [device newTextureWithDescriptor:textureDescriptor];
}

static id<MTLTexture> textureFromPixelBufferDescriptor(id<MTLDevice> device, const PixelBufferDescriptor &pixelBuffer)
{
  auto texture = newTexture(device, pixelBuffer.pixelFormat, pixelBuffer.width, pixelBuffer.height);
  const auto region = MTLRegionMake2D(0, 0, pixelBuffer.width, pixelBuffer.height);
  if (const auto *bufferPtr = pixelBuffer.bufferPtr) {
    [texture replaceRegion:region mipmapLevel:0 withBytes:bufferPtr bytesPerRow:pixelBuffer.bytesPerRow];
  }
  return texture;
}

static diamond::metal::PixelBufferDescriptor
pixelBufferDescriptorForPixelBufferComponent(const diamond::media::IPixelBuffer &buffer,
                                             const diamond::media::IPixelBuffer::YUVComponent component)
{
  diamond::metal::PixelBufferDescriptor descriptor;
  descriptor.bufferPtr = buffer.getBaseAddressOfComponent(component);

  size_t width = buffer.getImageMetadata().width;
  size_t height = buffer.getImageMetadata().height;
  // If it's U or V, it's subsampled and is half the size.
  if (component == diamond::media::IPixelBuffer::YUVComponent::U ||
      component == diamond::media::IPixelBuffer::YUVComponent::V) {
    width = (width + 1) / 2;
    height = (height + 1) / 2;
  }
  descriptor.width = width;
  descriptor.height = height;

  descriptor.bytesPerRow = buffer.getComponentBufferStride(component);
  // For BGRA we need a texture that supports all 4 color channels, for other formats we just need one color channel per texture.
  descriptor.pixelFormat = component == diamond::media::IPixelBuffer::YUVComponent::BGRA
    ? MTLPixelFormatRGBA8Unorm
    : MTLPixelFormatR8Unorm;
  return descriptor;
}

id<MTLTexture> textureFromPixelBuffer(id<MTLDevice> device,
                                      const diamond::media::IPixelBuffer &buffer,
                                      const diamond::media::IPixelBuffer::YUVComponent component)
{
  auto pixelDescriptor = diamond::metal::pixelBufferDescriptorForPixelBufferComponent(buffer, component);
  if (pixelDescriptor.bufferPtr == nullptr) {
    return nil;
  }
  return textureFromPixelBufferDescriptor(device, pixelDescriptor);
}
} // namespace diamond::metal
