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

#import <CoreGraphics/CoreGraphics.h>

static inline CGFloat fromQCFriction(CGFloat qcFriction)
{
  return (25.0 + (((qcFriction - 8.0) / 2.0) * (25.0 - 19.0)));
}

static inline CGFloat fromQCTension(CGFloat qcTension)
{
  return (194.0 + (((qcTension - 30.0) / 50.0) * (375.0 - 194.0)));
}
