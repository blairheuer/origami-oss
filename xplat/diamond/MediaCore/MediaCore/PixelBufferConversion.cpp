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

#include "PixelBufferConversion.h"

namespace diamond::media {

void splitUVPlane(const uint8_t *uv,
                  size_t uvStride,
                  uint8_t *u,
                  size_t uStride,
                  uint8_t *v,
                  size_t vStride,
                  size_t width,
                  size_t height)
{
  for (size_t row = 0; row < height; ++row) {
    const uint8_t *src = uv + row * uvStride;
    uint8_t *uRow = u + row * uStride;
    uint8_t *vRow = v + row * vStride;
    for (size_t col = 0; col < width; ++col) {
      uRow[col] = src[2 * col];
      vRow[col] = src[2 * col + 1];
    }
  }
}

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
                     size_t height)
{
  const size_t lumaOffset = order == Packed422Order::UYVY ? 1 : 0;
  const size_t cbOffset = order == Packed422Order::UYVY ? 0 : 1;
  const size_t crOffset = cbOffset + 2;
  for (size_t row = 0; row < height; ++row) {
    const uint8_t *src = source + row * sourceStride;
    uint8_t *yRow = y + row * yStride;
    for (size_t col = 0; col < width; ++col) {
      yRow[col] = src[2 * col + lumaOffset];
    }
    if (row % 2 != 0) {
      continue;
    }
    uint8_t *uRow = u + (row / 2) * uStride;
    uint8_t *vRow = v + (row / 2) * vStride;
    for (size_t pair = 0; pair < (width + 1) / 2; ++pair) {
      uRow[pair] = src[4 * pair + cbOffset];
      vRow[pair] = src[4 * pair + crOffset];
    }
  }
}

} // namespace diamond::media
