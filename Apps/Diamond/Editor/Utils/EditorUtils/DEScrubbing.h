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

#import <Model/DEValue.h>

@class DETypeInfo;

namespace diamond {
enum class ScrubSize {
  None,
  Normal,
  Large,
};

enum class ScrubDirection {
  None,
  Up,
  Down,
  Left,
  Right,
};

enum class ScrubProperty {
  Position,
  Size,
};

struct ScrubCommand {
  ScrubSize size = ScrubSize::None;
  ScrubDirection direction = ScrubDirection::Up;
  ScrubProperty property = ScrubProperty::Position;

  ScrubCommand(ScrubSize size, ScrubDirection direction, ScrubProperty property)
    : size(size)
    , direction(direction)
    , property(property)
  {
  }
};
}

// This can be used for generic scrubbing with a keyDown: method
diamond::ScrubCommand scrubCommandForEvent(const NSEvent *event);
// We still need this mapping for text field scrubbing
diamond::ScrubCommand scrubCommandForSelector(SEL selector, BOOL allowHorizontal);

BOOL scrubIsFromNonZeroAutoSentinel(DEFloat number, DEValue *autoSentinelValue);

DEFloat
scrubFloat(DEFloat number, diamond::ScrubSize size, diamond::ScrubDirection direction, DEValue *autoSentinelValue);
DEFloat
scrubPercent(DEFloat number, diamond::ScrubSize size, diamond::ScrubDirection direction, DEValue *autoSentinelValue);
DEInteger
scrubInteger(DEInteger number, diamond::ScrubSize size, diamond::ScrubDirection direction, DEValue *autoSentinelValue);
DEFloatVec2
scrubPoint(DEFloatVec2 point, diamond::ScrubSize size, diamond::ScrubDirection direction, DEValue *autoSentinelValue);

DEFloat multiplierForInteractiveScrubOfType(DETypeInfo *typeInfo, NSEventModifierFlags flags);
