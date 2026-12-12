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

#include <vector>

#include <diamond/foundation/dmath.h>
#include <diamond/foundation/types.h>
#include <diamond/foundation/value.h>
#include <math.h>

namespace diamond::engine {
#pragma mark - Easing Function Constants

enum EasingFunction : Integer {
  Linear = 0,
  QuadraticIn,
  QuadraticOut,
  QuadraticInOut,
  CubicIn,
  CubicOut,
  CubicInOut,
  ExponentialIn,
  ExponentialOut,
  ExponentialInOut,
  SinusoidalIn,
  SinusoidalOut,
  SinusoidalInOut,
};

std::vector<std::string> easingFunctionNames();

#pragma mark - Easing Functions

// The easing functions below are Robert Penner's easing equations (as listed at
// http://gizma.com/easing/), which are distributed under the following license:
//
// Copyright (c) 2001 Robert Penner
// All rights reserved.
//
// Redistribution and use in source and binary forms, with or without
// modification, are permitted provided that the following conditions are met:
//
// * Redistributions of source code must retain the above copyright notice, this
//   list of conditions and the following disclaimer.
//
// * Redistributions in binary form must reproduce the above copyright notice,
//   this list of conditions and the following disclaimer in the documentation
//   and/or other materials provided with the distribution.
//
// * Neither the name of the author nor the names of contributors may be used to
//   endorse or promote products derived from this software without specific
//   prior written permission.
//
// THIS SOFTWARE IS PROVIDED BY THE COPYRIGHT HOLDERS AND CONTRIBUTORS "AS IS"
// AND ANY EXPRESS OR IMPLIED WARRANTIES, INCLUDING, BUT NOT LIMITED TO, THE
// IMPLIED WARRANTIES OF MERCHANTABILITY AND FITNESS FOR A PARTICULAR PURPOSE
// ARE DISCLAIMED. IN NO EVENT SHALL THE COPYRIGHT OWNER OR CONTRIBUTORS BE
// LIABLE FOR ANY DIRECT, INDIRECT, INCIDENTAL, SPECIAL, EXEMPLARY, OR
// CONSEQUENTIAL DAMAGES (INCLUDING, BUT NOT LIMITED TO, PROCUREMENT OF
// SUBSTITUTE GOODS OR SERVICES; LOSS OF USE, DATA, OR PROFITS; OR BUSINESS
// INTERRUPTION) HOWEVER CAUSED AND ON ANY THEORY OF LIABILITY, WHETHER IN
// CONTRACT, STRICT LIABILITY, OR TORT (INCLUDING NEGLIGENCE OR OTHERWISE)
// ARISING IN ANY WAY OUT OF THE USE OF THIS SOFTWARE, EVEN IF ADVISED OF THE
// POSSIBILITY OF SUCH DAMAGE.

template <typename Type>
Type easeLinear(Type start, Type end, Float percent) {
  Type total = end - start;
  return (total * percent) + start;
}

template <typename Type>
Type easeQuadraticIn(Type start, Type end, Float percent) {
  Type total = end - start;
  return total * percent * percent + start;
}

template <typename Type>
Type easeQuadraticOut(Type start, Type end, Float percent) {
  Type total = end - start;
  return -total * percent * (percent - 2) + start;
}

template <typename Type>
Type easeQuadraticInOut(Type start, Type end, Float percent) {
  Type total = end - start;
  percent *= 2;
  if (percent < 1) {
    return total / 2.0 * pow(percent, 2) + start;
  } else {
    percent--;
    return -total / 2.0 * (percent * (percent - 2) - 1) + start;
  }
}

template <typename Type>
Type easeCubicIn(Type start, Type end, Float percent) {
  Type total = end - start;
  return total * pow(percent, 3) + start;
}

template <typename Type>
Type easeCubicOut(Type start, Type end, Float percent) {
  Type total = end - start;
  return total * (pow(percent - 1, 3) + 1) + start;
}

template <typename Type>
Type easeCubicInOut(Type start, Type end, Float percent) {
  Type total = end - start;
  percent *= 2;
  if (percent < 1) {
    return total / 2.0 * pow(percent, 3) + start;
  } else {
    percent -= 2;
    return total / 2.0 * (pow(percent, 3) + 2) + start;
  }
}

template <typename Type>
Type easeExponentialIn(Type start, Type end, Float percent) {
  if (percent == 0.0) {
    return start;
  }

  // Exponential in does not quite hit 0.0 at the start, so force it.
  const double adjustment = pow(2, -10);

  Type total = end - start;
  Float factor = pow(2, 10 * (percent - 1));
  Float adjusted = (factor - adjustment) * 1.0 / (1 - adjustment);
  return start + total * adjusted;
}

template <typename Type>
Type easeExponentialOut(Type start, Type end, Float percent) {
  if (percent == 1.0) {
    return end;
  }

  // Exponential out does not quite hit 1.0 at the end, so force it.
  const double adjustment = 1.0 / (1 - pow(2.0, -10.0));

  Type total = end - start;
  return start + total * (1 - pow(2, -10 * percent)) * adjustment;
}

template <typename Type>
Type easeExponentialInOut(Type start, Type end, Float percent) {
  // Exponential in/out does not quite hit 0.0/1.0 on the bounds, so force it.
  if (percent == 0.0) {
    return start;
  } else if (percent == 1.0) {
    return end;
  }

  Type total = end - start;
  percent *= 2;
  if (percent < 1) {
    return easeExponentialIn<Type>(start, start + total * 0.5, percent);
  } else {
    percent -= 1.0;
    return easeExponentialOut<Type>(start + 0.5 * total, end, percent);
  }
}

template <typename Type>
Type easeSinusoidalIn(Type start, Type end, Float percent) {
  Type total = end - start;
  return -total * cos(percent * M_PI_2) + total + start;
}

template <typename Type>
Type easeSinusoidalOut(Type start, Type end, Float percent) {
  Type total = end - start;
  return total * sin(percent * M_PI_2) + start;
}

template <typename Type>
Type easeSinusoidalInOut(Type start, Type end, Float percent) {
  Type total = end - start;
  return -total / 2.0 * (cos(M_PI * percent) - 1) + start;
}

#pragma mark - Helpers

Value ease(enum EasingFunction curve, Value start, Value end, Float percent);

template <typename Type>
Type ease(enum EasingFunction curve, Type start, Type end, Float percent) {
  switch (curve) {
    case Linear:
      return easeLinear(start, end, percent);

    case QuadraticIn:
      return easeQuadraticIn(start, end, percent);

    case QuadraticOut:
      return easeQuadraticOut(start, end, percent);

    case QuadraticInOut:
      return easeQuadraticInOut(start, end, percent);

    case CubicIn:
      return easeCubicIn(start, end, percent);

    case CubicOut:
      return easeCubicOut(start, end, percent);

    case CubicInOut:
      return easeCubicInOut(start, end, percent);

    case ExponentialIn:
      return easeExponentialIn(start, end, percent);

    case ExponentialOut:
      return easeExponentialOut(start, end, percent);

    case ExponentialInOut:
      return easeExponentialInOut(start, end, percent);

    case SinusoidalIn:
      return easeSinusoidalIn(start, end, percent);

    case SinusoidalOut:
      return easeSinusoidalOut(start, end, percent);

    case SinusoidalInOut:
      return easeSinusoidalInOut(start, end, percent);

    default:
      return easeLinear(start, end, percent);
  }
}
} // namespace diamond::engine
