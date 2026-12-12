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

#import "DEInspectorColor.h"

NSColor *DEInspectorColor(uint8_t r, uint8_t g, uint8_t b, CGFloat alpha)
{
  return [NSColor colorWithRed:(r / 255.0) green:(g / 255.0) blue:(b / 255.0) alpha:alpha];
}

NSColor *DEInspectorColor(uint8_t r, uint8_t g, uint8_t b)
{
  return DEInspectorColor(r, g, b, 1);
}

NSColor *DEInspectorColor(uint8_t gray, CGFloat alpha)
{
  return [NSColor colorWithWhite:(gray / 255.0) alpha:alpha];
}

NSColor *DEInspectorColor(uint8_t gray)
{
  return DEInspectorColor(gray, 1);
}
