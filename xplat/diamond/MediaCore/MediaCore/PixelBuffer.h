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

#include <chrono>
#include <cstddef>
#include <cstdint>

namespace diamond::media {

/// Vertical field of view assumed for camera and image frames.
inline constexpr float kDefaultFieldOfViewRadians = 50.0f / 180.0f * 3.14159265358979323846f;

enum class CameraFacing : uint8_t {
  Front,
  Back,
  Unspecified,
};

/// Memory layout of a pixel buffer: planar Y'CbCr 4:2:0 or packed BGRA.
enum class PixelBufferFormat : uint8_t {
  I420,
  BGRA,
};

enum class PixelBufferComponent : uint8_t {
  Y,
  U,
  V,
  BGRA,
};

struct ImageMetadata {
  int width = 0;
  int height = 0;
  int rotation = 0;
  float fieldOfViewRadians = 0.0f;
  bool flipVertically = false;
};

/// Presentation time of a frame, in nanoseconds from an arbitrary origin.
class PresentationTime final {
public:
  PresentationTime() = default;
  explicit PresentationTime(long long nanos)
    : nanos_(nanos)
  {
  }

  static PresentationTime fromSeconds(double seconds)
  {
    return PresentationTime(
      std::chrono::duration_cast<std::chrono::nanoseconds>(std::chrono::duration<double>(seconds)).count());
  }

  [[nodiscard]] long long nanos() const
  {
    return nanos_;
  }

  [[nodiscard]] double seconds() const
  {
    return static_cast<double>(nanos_) / 1e9;
  }

  bool operator==(const PresentationTime &other) const
  {
    return nanos_ == other.nanos_;
  }

private:
  long long nanos_ = 0;
};

/// Read-only view of a decoded image or video frame.
class IPixelBuffer {
public:
  using YUVComponent = PixelBufferComponent;

  virtual ~IPixelBuffer() = default;

  [[nodiscard]] virtual PixelBufferFormat getBufferFormat() const = 0;
  [[nodiscard]] virtual const ImageMetadata &getImageMetadata() const = 0;
  [[nodiscard]] virtual PresentationTime getPresentationTime() const = 0;
  /// Start of the component's bytes, or nullptr if this buffer has no such component.
  [[nodiscard]] virtual const uint8_t *getBaseAddressOfComponent(YUVComponent component) const = 0;
  [[nodiscard]] virtual size_t getComponentBufferSize(YUVComponent component) const = 0;
  [[nodiscard]] virtual size_t getComponentBufferStride(YUVComponent component) const = 0;
};

} // namespace diamond::media
