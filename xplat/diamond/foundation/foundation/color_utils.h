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

#include <diamond/foundation/types.h>
#include <diamond/utils/math.h>
#include <float.h>
#include <math.h>
#include <stdio.h>

namespace diamond::engine {
using namespace diamond::math;

#define DIM_GENERATE_COLOR_TYPE(NAME, X, Y, Z, A)          \
  struct NAME {                                            \
    Float X, Y, Z, A = 0.0f;                               \
                                                           \
    bool operator==(const NAME& c) const {                 \
      return FloatsEqual(X, c.X) && FloatsEqual(Y, c.Y) && \
          FloatsEqual(Z, c.Z) && FloatsEqual(A, c.A);      \
    }                                                      \
                                                           \
    bool operator>(const NAME& c) const {                  \
      return (X + Y + Z + A) > (c.X + c.Y + c.Z + c.A);    \
    }                                                      \
                                                           \
    bool operator<(const NAME& c) const {                  \
      return (X + Y + Z + A) < (c.X + c.Y + c.Z + c.A);    \
    }                                                      \
                                                           \
    operator FloatVec4() const {                           \
      return {X, Y, Z, A};                                 \
    }                                                      \
  }

DIM_GENERATE_COLOR_TYPE(rgba, r, g, b, a); // [r: (0..1), g: (0..1), b: (0..1),
                                           // a: (0..1)]
DIM_GENERATE_COLOR_TYPE(hsva, h, s, v, a); // [h: (0..1), s: (0..1), v: (0..1),
                                           // a: (0..1)]
DIM_GENERATE_COLOR_TYPE(xyza, x, y, z, a); // [x: (0..1), y: (0..1), z: (0..1),
                                           // a: (0..1)]
DIM_GENERATE_COLOR_TYPE(hsla, h, s, l, a); // [h: (0..1), s: (0..1), l: (0..1),
                                           // a: (0..1)]
DIM_GENERATE_COLOR_TYPE(laba, l, a, b, a_); // not really bound *shrugs*

// Beware this struct would lose information if used to convert back to float
// representation. Preferable avoid conversion or just convert from rgba to
// irgba or irgba to rgba but not back an forth.
struct irgba {
  u_int8_t r, g, b, a = 0;
  irgba(const rgba& color) {
    r = static_cast<u_int8_t>(round(color.r * 255.));
    g = static_cast<u_int8_t>(round(color.g * 255.));
    b = static_cast<u_int8_t>(round(color.b * 255.));
    a = static_cast<u_int8_t>(round(color.a * 100.));
  }

  irgba(
      const u_int8_t pr,
      const u_int8_t pg,
      const u_int8_t pb,
      const u_int8_t pa) {
    r = pr;
    g = pg;
    b = pb;
    a = pa;
  }

  irgba(const u_int8_t c) : irgba(c, c, c, c) {}

  bool operator==(const irgba& other) const {
    return r == other.r && g == other.g && b == other.b && a == other.a;
  }

  bool operator!=(const irgba& other) const {
    return !(*this == other);
  };

  bool operator>(const irgba& other) const {
    return (r + g + b + a) > (other.r + other.g + other.b + other.a);
  }

  bool operator<(const irgba& other) const {
    return (r + g + b + a) < (other.r + other.g + other.b + other.a);
  }
};

extern hsva RGBATOHSVA(const rgba& color);
extern rgba HSVATORGBA(const hsva& color);
extern hsla RGBATOHSLA(const rgba& color);
extern rgba HSLATORGBA(const hsla& color);
extern laba RGBATOLABA(const rgba& color);
extern rgba HEXTORGBA(const std::string& hex);
extern std::string RGBATOHEX(const rgba& color, bool ignoreAlpha = false);

enum Colorfulness {
  COLORFULNESS_HIGH,
  COLORFULNESS_MEDIUM,
  COLORFULNESS_LOW,
  COLORFULNESS_NONE,
};

extern bool isColorful(const hsva& color); // Medium colorfulness
extern bool isColorful(const hsva& color, const Colorfulness colorfulness);

extern bool isBrownOrange(const hsva& color);

extern Float
deltaCIE94(const rgba& color1, const rgba& color2, Float l, Float c, Float h);

extern Float relativeLuminanceForColor(const rgba& color);
extern Float contrastRatioForColors(const rgba& color, const rgba& otherColor);
} // namespace diamond::engine
