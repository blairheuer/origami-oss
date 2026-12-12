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

#include "color_utils.h"

#include <algorithm>
#include <array>
#include <iomanip>
#include <sstream>
#include <string_view>

#include <diamond/foundation/dmath.h>
#include <diamond/utils/math.h>

namespace diamond::engine {
#pragma mark - Conversions
// Converted from
hsva RGBATOHSVA(const rgba& color) {
  Float min = fmin(color.r, fmin(color.g, color.b));
  Float max = fmax(color.r, fmax(color.g, color.b));
  Float delta = max - min;

  Float r = color.r;
  Float g = color.g;
  Float b = color.b;
  Float a = color.a;

  Float v = max;

  Float s = 0.0f;
  if (!FloatsEqual(max, Float{0.0f})) {
    s = (delta / max);
  } else {
    return {0.0f, 0.0f, 0.0f, a};
  }

  Float h = 0.0f;
  if (FloatsEqual(max, min)) {
    h = 0.0f;
  } else if (FloatsEqual(max, r)) {
    h = ((g - b) / delta);
  } else if (FloatsEqual(max, g)) {
    h = 2.0f + ((b - r) / delta);
  } else if (FloatsEqual(max, b)) {
    h = 4.0f + ((r - g) / delta);
  } else {
    h = -1.0f / 60.0f;
  }

  h /= 6.0f;

  if (h < 0.0f) {
    h += 1.0f;
  }

  return {h, s, v, a};
}

rgba HSVATORGBA(const hsva& color) {
  Float h = color.h;
  Float s = color.s;
  Float v = color.v;
  Float a = color.a;

  h -= floor(h);
  h *= 6.0f;
  int g = static_cast<int>(floor(h));
  Float f = h - g;

  Float p = v * (1.0f - s);
  Float q = v * (1.0f - (f * s));
  Float t = v * (1.0f - ((1.0f - f) * s));

  switch (g) {
    case 0:
      return {v, t, p, a};
    case 1:
      return {q, v, p, a};
    case 2:
      return {p, v, t, a};
    case 3:
      return {p, q, v, a};
    case 4:
      return {t, p, v, a};
    case 5:
      return {v, p, q, a};
    default:
      return {color.h, color.s, color.v, color.a};
  }
}

laba RGBATOLABA(const rgba& color) {
  // First convert to XYZ.
  std::array<Float, 4> rgb = {color.r, color.g, color.b, color.a};
  for (int i = 0; i < 3; i++) {
    rgb[i] =
        ((rgb[i] > 0.04045f) ? pow(((rgb[i] + 0.055f) / 1.055f), 2.4f)
                             : (rgb[i] / 12.92f));
    rgb[i] *= 100.0f;
  }

  const Float x = (rgb[0] * 0.4124f) + (rgb[1] * 0.3576f) + (rgb[2] * 0.1805f);
  const Float y = (rgb[0] * 0.2126f) + (rgb[1] * 0.7152f) + (rgb[2] * 0.0722f);
  const Float z = (rgb[0] * 0.0193f) + (rgb[1] * 0.1192f) + (rgb[2] * 0.9505f);

  xyza xyz = {x, y, z, color.a};
  xyz.x /= 95.047f;
  xyz.y /= 100.0f;
  xyz.z /= 108.883f;

  // Then convert from XYZ to LAB.
  xyz.x =
      ((xyz.x > 0.008856) ? pow(xyz.x, (1.0f / 3.0f))
                          : (7.787 * xyz.x) + (16.0f / 116.0f));
  xyz.y =
      ((xyz.y > 0.008856) ? pow(xyz.y, (1.0f / 3.0f))
                          : (7.787 * xyz.y) + (16.0f / 116.0f));
  xyz.z =
      ((xyz.z > 0.008856) ? pow(xyz.z, (1.0f / 3.0f))
                          : (7.787 * xyz.z) + (16.0f / 116.0f));

  const Float l = ((116.0f * xyz.y) - 16.0f);
  const Float a = (500.0f * (xyz.x - xyz.y));
  const Float b = (200.0f * (xyz.y - xyz.z));

  return {l, a, b, color.a};
}

// Via http://axonflux.com/handy-rgb-to-hsl-and-rgb-to-hsv-color-model-c
hsla RGBATOHSLA(const rgba& color) {
  const Float max = std::max(std::max(color.r, color.g), color.b);
  const Float min = std::min(std::min(color.r, color.g), color.b);
  const Float l = (max + min) / 2;
  Float h;
  Float s;

  if (max == min) {
    h = s = 0.0; // achromatic
  } else {
    Float d = max - min;
    s = l > 0.5 ? d / (2 - max - min) : d / (max + min);

    if (max == color.r) {
      h = (color.g - color.b) / d + (color.g < color.b ? 6 : 0);
    } else if (max == color.g) {
      h = (color.b - color.r) / d + 2;
    } else {
      h = (color.r - color.g) / d + 4;
    }
    h /= 6;
  }

  return {h, s, l, color.a};
}

rgba HSLATORGBA(const hsla& color) {
  Float r, g, b;

  if (color.s == 0) {
    r = g = b = color.l; // achromatic
  } else {
    auto hue2rgb = [](Float p, Float q, Float t) -> Float {
      if (t < 0.0) {
        t += 1.0;
      }
      if (t > 1.0) {
        t -= 1.0;
      }
      if (t < 1.0 / 6.0) {
        return p + (q - p) * 6.0 * t;
      }
      if (t < 1.0 / 2.0) {
        return q;
      }
      if (t < 2.0 / 3.0) {
        return p + (q - p) * (2.0 / 3.0 - t) * 6.0;
      }
      return p;
    };

    const Float q = color.l < 0.5 ? color.l * (1 + color.s)
                                  : color.l + color.s - color.l * color.s;
    const Float p = 2.0 * color.l - q;
    r = engine::clamp(hue2rgb(p, q, color.h + 1.0 / 3.0), 0., 1.);
    g = engine::clamp(hue2rgb(p, q, color.h), 0., 1.);
    b = engine::clamp(hue2rgb(p, q, color.h - 1.0 / 3.0), 0., 1.);
  }

  return {r, g, b, color.a};
}

rgba HEXTORGBA(const std::string& inHex) {
  static constexpr std::string_view hexCharacters = "1234567890ABCDEFabcdef";
  // There may be a # at the front of the string, so ignore it if there is.
  std::string hex =
      (inHex.empty() || inHex[0] != '#') ? std::string(inHex) : inHex.substr(1);

  Float r = 0.0;
  Float g = 0.0;
  Float b = 0.0;
  Float a = 1.0;

  // Only process if it only contains hex characters.
  if (strspn(hex.c_str(), hexCharacters.data()) == hex.length()) {
    // When you have a hex with three characters, you are supposed to take each
    // and use it twice for the value for that channel, e.g. F is FF.
    if (hex.length() == 3) {
      std::array<char, 7> newHex;
      snprintf(
          newHex.data(),
          newHex.size(),
          "%c%c%c%c%c%c",
          hex.at(0),
          hex.at(0),
          hex.at(1),
          hex.at(1),
          hex.at(2),
          hex.at(2));
      hex = std::string(newHex.data());
    }
    // Only process if this is the size of a hex string.
    if (hex.length() == 6) {
      r = (Float)std::stoi(hex.substr(0, 2), nullptr, 16) / 255.0;
      g = (Float)std::stoi(hex.substr(2, 2), nullptr, 16) / 255.0;
      b = (Float)std::stoi(hex.substr(4, 2), nullptr, 16) / 255.0;
    } else if (hex.length() == 8) {
      r = (Float)std::stoi(hex.substr(0, 2), nullptr, 16) / 255.0;
      g = (Float)std::stoi(hex.substr(2, 2), nullptr, 16) / 255.0;
      b = (Float)std::stoi(hex.substr(4, 2), nullptr, 16) / 255.0;
      a = (Float)std::stoi(hex.substr(6, 2), nullptr, 16) / 255.0;
    }
  }

  return {r, g, b, a};
}

std::string RGBATOHEX(const rgba& color, bool ignoreAlpha) {
  const irgba c = irgba(color);
  std::stringstream sstream;

  sstream << std::setfill('0') << std::setw(2) << std::hex << std::uppercase
          << (c.r | 0);
  sstream << std::setfill('0') << std::setw(2) << std::hex << std::uppercase
          << (c.g | 0);
  sstream << std::setfill('0') << std::setw(2) << std::hex << std::uppercase
          << (c.b | 0);
  if (!ignoreAlpha) {
    u_int8_t a =
        static_cast<u_int8_t>(round((static_cast<float>(c.a) / 100.) * 255.));
    sstream << std::setfill('0') << std::setw(2) << std::hex << std::uppercase
            << (a | 0);
  }
  std::string result = sstream.str();

  return result;
}

#pragma mark - Colors

bool isColorful(const hsva& color) {
  return isColorful(color, COLORFULNESS_MEDIUM);
}

bool isColorful(const hsva& color, const Colorfulness colorfulness) {
  Float saturation = color.s;
  Float brightness = color.v;

  switch (colorfulness) {
    case COLORFULNESS_HIGH:
      return (saturation >= 0.50f) && (brightness >= 0.30f);
    case COLORFULNESS_MEDIUM:
      return (saturation >= 0.30f) && (brightness >= 0.30f);
    case COLORFULNESS_LOW:
      return (saturation >= 0.13f) && (brightness >= 0.13f);
    case COLORFULNESS_NONE:
      return true;
  }
}

bool isBrownOrange(const hsva& color) {
  Float hue = color.h * 360.0f;
  Float saturation = color.s;
  Float brightness = color.v;

  if ((saturation <= 0.60f) && (brightness <= 0.30f)) {
    return true;
  } else if ((hue >= 50.0f) || (hue <= 5.0f)) {
    return false;
  } else {
    return true;
  }
}

Float deltaCIE94(
    const rgba& color1,
    const rgba& color2,
    Float l,
    Float c,
    Float h) {
  const laba color1LAB = RGBATOLABA(color1);
  const laba color2LAB = RGBATOLABA(color2);

  const Float deltaL = color1LAB.l - color2LAB.l;
  const Float deltaA = color1LAB.a - color2LAB.a;
  const Float deltaB = color1LAB.b - color2LAB.b;

  const Float c1 = sqrt(pow(color1LAB.a, 2.0f) + pow(color1LAB.b, 2.0f));
  const Float c2 = sqrt(pow(color2LAB.a, 2.0f) + pow(color2LAB.b, 2.0f));

  const Float deltaC = c1 - c2;

  const Float _deltaH =
      pow(deltaA, 2.0f) + pow(deltaB, 2.0f) - pow(deltaC, 2.0f);
  const Float deltaH = ((_deltaH > 0) ? sqrt(_deltaH) : 0);

  const Float sL = 1.0f;
  const Float sC = 1.0f + (0.045f * c1);
  const Float sH = 1.0f + (0.015f * c1);

  const Float deltaE = sqrt(
      pow((deltaL / (l * sL)), 2.0f) + pow((deltaC / (c * sC)), 2.0f) +
      pow((deltaH / (h * sH)), 2.0f));

  return deltaE;
}

#pragma mark - Contrast

Float relativeLuminanceForColor(const rgba& color) {
  const Float r = (color.r < 0.03928f)
      ? (color.r / 12.92f)
      : pow(((color.r + 0.055f) / 1.055f), 2.4f);
  const Float g = (color.g < 0.03928f)
      ? (color.g / 12.92f)
      : pow(((color.g + 0.055f) / 1.055f), 2.4f);
  const Float b = (color.b < 0.03928f)
      ? (color.b / 12.92f)
      : pow(((color.b + 0.055f) / 1.055f), 2.4f);

  return (0.2126f * r) + (0.7152f * g) + (0.0722f * b);
}

Float contrastRatioForColors(const rgba& color, const rgba& otherColor) {
  Float relativeLuminance1 = relativeLuminanceForColor(color);
  Float relativeLuminance2 = relativeLuminanceForColor(otherColor);

  if (relativeLuminance1 < relativeLuminance2) {
    Float tmp = relativeLuminance2;
    relativeLuminance2 = relativeLuminance1;
    relativeLuminance1 = tmp;
  }

  return (relativeLuminance1 + 0.05f) / (relativeLuminance2 + 0.05f);
}
} // namespace diamond::engine
