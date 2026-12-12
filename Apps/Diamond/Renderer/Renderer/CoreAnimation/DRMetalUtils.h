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
#import <Metal/Metal.h>

#import <diamond/MediaCore/LockedPixelBuffer.h>
#import <diamond/foundation/types.h>
#import <simd/simd.h>

@protocol MTLTexture;

namespace diamond::metal {
struct VerticesDescriptor {
  const void *bufferPtr = nullptr;
  size_t length = 0;
  size_t count = 0;
};

struct ColorMatrixDescriptor {
  const void *bufferPtr = nullptr;
  size_t length = 0;
};

// Enum to get the vertices to position a texture either mirrored, flipped, rotated, or default.
enum class TextureVertices : uint8_t {
  DEFAULT = 0,
  MIRRORED = 1,
  FLIPPED = 2,
  MIRRORED_AND_FLIPPED = 3,
  ROTATE_90_CLOCKWISE = 4,
  MIN = DEFAULT,
  MAX = ROTATE_90_CLOCKWISE,
};

/// Returns a basic vertexShader and samplingShader to handle YCbCr and RGBA Textures.
NSString *shaderYCbCrAndRGBASource();

/// Returns the default color matrix. (BT.601)
const ColorMatrixDescriptor colorMatrix();

/// Returns an empty color matrix.
const ColorMatrixDescriptor emptyColorMatrix();

/// Returns vertices to create a rectangle to position the texture.
const VerticesDescriptor textureVertices(const TextureVertices v);

/// Creates a new Metal Texture from a raw pixel buffer, it needs to specify the YUV Component.
id<MTLTexture> textureFromPixelBuffer(id<MTLDevice> device,
                                      const diamond::media::IPixelBuffer &buffer,
                                      const diamond::media::IPixelBuffer::YUVComponent component);
} // namespace diamond::metal
