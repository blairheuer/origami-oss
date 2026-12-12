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

#pragma once

#include <cstddef>
#include <cstdint>

namespace diamond::media {

/// Splits an interleaved CbCr plane (NV12 chroma) into separate U and V planes.
/// `width` and `height` are in chroma samples.
void splitUVPlane(const uint8_t *uv,
                  size_t uvStride,
                  uint8_t *u,
                  size_t uStride,
                  uint8_t *v,
                  size_t vStride,
                  size_t width,
                  size_t height);

enum class Packed422Order : uint8_t {
  /// Cb Y'0 Cr Y'1
  UYVY,
  /// Y'0 Cb Y'1 Cr
  YUY2,
};

/// Converts packed 4:2:2 Y'CbCr to planar 4:2:0 (I420). Chroma for each output
/// row pair is taken from the first row of the pair. `width` and `height` are
/// in luma pixels; U and V planes must hold ceil(width/2) x ceil(height/2) samples.
void packed422ToI420(const uint8_t *source,
                     size_t sourceStride,
                     Packed422Order order,
                     uint8_t *y,
                     size_t yStride,
                     uint8_t *u,
                     size_t uStride,
                     uint8_t *v,
                     size_t vStride,
                     size_t width,
                     size_t height);

} // namespace diamond::media
