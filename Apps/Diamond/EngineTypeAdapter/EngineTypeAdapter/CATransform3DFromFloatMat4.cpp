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

#include "CATransform3DFromFloatMat4.h"

namespace diamond::renderer {
CATransform3D CATransform3DFromFloatMat4(const engine::FloatMat4 &mat)
{
  CATransform3D transform;
  transform.m11 = mat.m[0];
  transform.m12 = mat.m[1];
  transform.m13 = mat.m[2];
  transform.m14 = mat.m[3];
  transform.m21 = mat.m[4];
  transform.m22 = mat.m[5];
  transform.m23 = mat.m[6];
  transform.m24 = mat.m[7];
  transform.m31 = mat.m[8];
  transform.m32 = mat.m[9];
  transform.m33 = mat.m[10];
  transform.m34 = mat.m[11];
  transform.m41 = mat.m[12];
  transform.m42 = mat.m[13];
  transform.m43 = mat.m[14];
  transform.m44 = mat.m[15];

  return transform;
}

engine::FloatMat4 FloatMat4FromCATransform3D(const CATransform3D &mat)
{
  engine::FloatMat4 transform;
  transform.m[0] = mat.m11;
  transform.m[1] = mat.m12;
  transform.m[2] = mat.m13;
  transform.m[3] = mat.m14;
  transform.m[4] = mat.m21;
  transform.m[5] = mat.m22;
  transform.m[6] = mat.m23;
  transform.m[7] = mat.m24;
  transform.m[8] = mat.m31;
  transform.m[9] = mat.m32;
  transform.m[10] = mat.m33;
  transform.m[11] = mat.m34;
  transform.m[12] = mat.m41;
  transform.m[13] = mat.m42;
  transform.m[14] = mat.m43;
  transform.m[15] = mat.m44;

  return transform;
}
} // namespace diamond::renderer
