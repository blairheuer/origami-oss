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

#import <Cocoa/Cocoa.h>
#import <Utils/DDefines.h>
#import <ViewUtils/DEControlState.h>
#import <folly/container/F14Map.h>

namespace diamond {
template <typename T> using state_map = folly::F14FastMap<DEControlState, T>;

template <typename T> static T _valueForState(const state_map<T> &map, DEControlState state)
{
  auto it = map.find(state);
  if (it != map.end()) {
    return it->second;
  }
  return nil;
}

template <typename T> T valueForState(const state_map<T> &map, DEControlState state)
{
  auto value = _valueForState(map, state);
  if (value) {
    return value;
  }
  // We've not found an exact match, we might have a fallback.
  const DEControlState masks[3] = {DEControlStateDisabled, DEControlStateHighlighted, DEControlStateSelected};
  for (NSUInteger i = 0; i < ARRAY_COUNT(masks); i++) {
    DEControlState mask = masks[i];
    state &= ~mask;
    value = _valueForState(map, state);
    if (value) {
      return value;
    }
  }
  return nil;
}

template <typename T> bool setValueForState(state_map<T> &map, T value, DEControlState state)
{
  const auto it = map.find(state);
  bool mutated = false;
  if (it != map.end()) {
    mutated = (value != nil) ? static_cast<bool>(![value isEqual:it->second]) : true;
  }
  if (value != nil) {
    map[state] = [value copy];
  } else {
    map.erase(state);
  }
  return mutated;
}

using state_color_map = state_map<NSColor *>;

NSColor *colorForState(const state_color_map &map, DEControlState state);

/**
   Stores colors in the map using the given state mask as a key.
   A nil color will remove the entry from the map (if it exists)
   Returns true if the map was mutated. False otherwise. Colors that are -isEqual: do no count as mutations.
   */
bool setColorForState(state_color_map &map, NSColor *color, DEControlState state);

using state_image_map = state_map<NSImage *>;

NSImage *imageForState(const state_image_map &map, DEControlState state);

bool setImageForState(state_image_map &map, NSImage *image, DEControlState state);
}
