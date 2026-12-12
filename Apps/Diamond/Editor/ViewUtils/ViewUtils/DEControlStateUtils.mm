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

#import "DEControlStateUtils.h"

#import <array>

namespace diamond {
NSColor *colorForState(const state_color_map &map, DEControlState state)
{
  return valueForState<NSColor *>(map, state);
}

bool setColorForState(state_color_map &map, NSColor *color, DEControlState state)
{
  return setValueForState<NSColor *>(map, color, state);
}

NSImage *imageForState(const state_image_map &map, DEControlState state)
{
  return valueForState<NSImage *>(map, state);
}

bool setImageForState(state_image_map &map, NSImage *image, DEControlState state)
{
  return setValueForState<NSImage *>(map, image, state);
}
}
