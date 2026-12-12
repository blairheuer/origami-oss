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

#import "DEScrubbing.h"

#import <DEReportObjC/DEReportObjC.h>
#import <Model/DETypeInfo.h>
#import <Utils/NSEvent+DAdditions.h>
#import <folly/container/F14Map.h>

using namespace diamond;

using CommandMap = folly::F14FastMap<SEL, ScrubCommand>;

#pragma mark - Event Based Scrubbing

NS_INLINE ScrubDirection scrubDirectionForEvent(const NSEvent *event)
{
  // Check if any of the arrow keys are pressed in this event
  NSString *const character = event.charactersIgnoringModifiers;
  const unichar code = [character characterAtIndex:0];
  switch (code) {
    case NSUpArrowFunctionKey:
      return ScrubDirection::Up;
    case NSDownArrowFunctionKey:
      return ScrubDirection::Down;
    case NSLeftArrowFunctionKey:
      return ScrubDirection::Left;
    case NSRightArrowFunctionKey:
      return ScrubDirection::Right;
    default:
      return ScrubDirection::None;
  }
}

NS_INLINE ScrubSize scrubSizeForEvent(const NSEvent *event)
{
  if (event.optionIsDown && event.controlIsDown) {
    // Return none if option and control are down. That is the shortcut for entering / exiting a component
    // and we don't want to nudge the component at the same time.
    return ScrubSize::None;
  } else if (event.shiftIsDown) {
    // Return large if shift is down
    return ScrubSize::Large;
  } else {
    return ScrubSize::Normal;
  }
}

NS_INLINE ScrubProperty scrubPropertyForEvent(const NSEvent *event)
{
  // Adjust size if CMD is down
  if (event.commandIsDown) {
    return ScrubProperty::Size;
  }
  return ScrubProperty::Position;
}

ScrubCommand scrubCommandForEvent(const NSEvent *event)
{
  return {scrubSizeForEvent(event), scrubDirectionForEvent(event), scrubPropertyForEvent(event)};
}

#pragma mark - SEL Based Scrubbing

ScrubCommand scrubCommandForSelector(SEL selector, BOOL allowHorizontal)
{
  static const CommandMap vertical = {
    // Up arrow
    {@selector(moveUp:), ScrubCommand(ScrubSize::Normal, ScrubDirection::Up, ScrubProperty::Position)},
    {@selector(moveDown:), ScrubCommand(ScrubSize::Normal, ScrubDirection::Down, ScrubProperty::Position)},
    // Shift + Up arrow
    {@selector(moveUpAndModifySelection:), ScrubCommand(ScrubSize::Large, ScrubDirection::Up, ScrubProperty::Position)},
    {@selector(moveDownAndModifySelection:),
     ScrubCommand(ScrubSize::Large, ScrubDirection::Down, ScrubProperty::Position)},
    // Command + Up arrow
    {@selector(moveToBeginningOfDocument:), ScrubCommand(ScrubSize::Normal, ScrubDirection::Up, ScrubProperty::Size)},
    {@selector(moveToEndOfDocument:), ScrubCommand(ScrubSize::Normal, ScrubDirection::Down, ScrubProperty::Size)},
    // Command + Shift + Up arrow
    {@selector(moveToBeginningOfDocumentAndModifySelection:),
     ScrubCommand(ScrubSize::Large, ScrubDirection::Up, ScrubProperty::Size)},
    {@selector(moveToEndOfDocumentAndModifySelection:),
     ScrubCommand(ScrubSize::Large, ScrubDirection::Down, ScrubProperty::Size)},
  };

  static const CommandMap horizontal = {
    // Left arrow
    {@selector(moveLeft:), ScrubCommand(ScrubSize::Normal, ScrubDirection::Left, ScrubProperty::Position)},
    {@selector(moveRight:), ScrubCommand(ScrubSize::Normal, ScrubDirection::Right, ScrubProperty::Position)},
    // Shift + Left arrow
    {@selector(moveLeftAndModifySelection:),
     ScrubCommand(ScrubSize::Large, ScrubDirection::Left, ScrubProperty::Position)},
    {@selector(moveRightAndModifySelection:),
     ScrubCommand(ScrubSize::Large, ScrubDirection::Right, ScrubProperty::Position)},
    // Command + Left arrow
    {@selector(moveToBeginningOfLine:), ScrubCommand(ScrubSize::Normal, ScrubDirection::Left, ScrubProperty::Size)},
    {@selector(moveToEndOfLine:), ScrubCommand(ScrubSize::Normal, ScrubDirection::Right, ScrubProperty::Size)},
    // Command + Shift + Left arrow
    {@selector(moveToBeginningOfLineAndModifySelection:),
     ScrubCommand(ScrubSize::Large, ScrubDirection::Left, ScrubProperty::Size)},
    {@selector(moveToEndOfLineAndModifySelection:),
     ScrubCommand(ScrubSize::Large, ScrubDirection::Right, ScrubProperty::Size)},
  };

  // Only respect scrubbing if option key is not down.
  if (!NSApp.currentEvent.optionIsDown) {
    auto it = vertical.find(selector);
    if (it != vertical.end()) {
      return it->second;
    }
    if (allowHorizontal) {
      it = horizontal.find(selector);
      if (it != horizontal.end()) {
        return it->second;
      }
    }
  }

  return {ScrubSize::None, ScrubDirection::Up, ScrubProperty::Position};
}

BOOL scrubIsFromNonZeroAutoSentinel(DEFloat number, DEValue *autoSentinelValue)
{
  if (autoSentinelValue == nil) {
    return NO;
  }

  DEFloat autoSentinel = autoSentinelValue.floatValue;
  return autoSentinel != 0.0 && autoSentinel == number;
}

DEFloat scrubFloat(DEFloat number, ScrubSize size, ScrubDirection direction, DEValue *autoSentinelValue)
{
  if (scrubIsFromNonZeroAutoSentinel(number, autoSentinelValue)) {
    return 0.0;
  }

  DEFloat increment = 0.0;
  switch (size) {
    case ScrubSize::Normal:
      increment = 1.0;
      break;
    case ScrubSize::Large:
      increment = 10.0;
      break;
    case ScrubSize::None:
      increment = 0.0;
      break;
    default:
      DE_SWITCH_UNEXPECTED_VALUE_REPORT(ScrubSize, size);
      break;
  }
  DEFloat sign = 0;
  if (direction == ScrubDirection::Up) {
    sign = 1;
  } else if (direction == ScrubDirection::Down) {
    sign = -1;
  }
  return number += increment * sign;
}

DEFloat scrubPercent(DEFloat number, ScrubSize size, ScrubDirection direction, DEValue *autoSentinelValue)
{
  if (scrubIsFromNonZeroAutoSentinel(number, autoSentinelValue)) {
    return 0.0;
  }

  DEFloat increment = 0.0;
  switch (size) {
    case ScrubSize::Normal:
      increment = 0.01;
      break;
    case ScrubSize::Large:
      increment = 0.1;
      break;
    case ScrubSize::None:
      increment = 0.0;
      break;
    default:
      DE_SWITCH_UNEXPECTED_VALUE_REPORT(ScrubSize, size);
      break;
  }
  DEFloat sign = 0;
  if (direction == ScrubDirection::Up) {
    sign = 1;
  } else if (direction == ScrubDirection::Down) {
    sign = -1;
  }
  return number += increment * sign;
}

DEInteger scrubInteger(DEInteger number, ScrubSize size, ScrubDirection direction, DEValue *autoSentinelValue)
{
  if (scrubIsFromNonZeroAutoSentinel(number, autoSentinelValue)) {
    return 0;
  }

  DEInteger increment = 0;
  switch (size) {
    case ScrubSize::Normal:
      increment = 1;
      break;
    case ScrubSize::Large:
      increment = 10;
      break;
    case ScrubSize::None:
      increment = 0;
      break;
    default:
      DE_SWITCH_UNEXPECTED_VALUE_REPORT(ScrubSize, size);
      break;
  }
  DEInteger sign = 0;
  if (direction == ScrubDirection::Up) {
    sign = 1;
  } else if (direction == ScrubDirection::Down) {
    sign = -1;
  }
  return number += increment * sign;
}

DEFloatVec2 scrubPoint(DEFloatVec2 point, ScrubSize size, ScrubDirection direction, DEValue *autoSentinelValue)
{
  switch (direction) {
    case ScrubDirection::Up:
    case ScrubDirection::Down:
      point.y = scrubFloat(point.y, size, direction, autoSentinelValue);
      break;

    case ScrubDirection::Left:
      point.x = scrubFloat(point.x, size, ScrubDirection::Down, autoSentinelValue);
      break;
    case ScrubDirection::Right:
      point.x = scrubFloat(point.x, size, ScrubDirection::Up, autoSentinelValue);
      break;
    case ScrubDirection::None:
      // no-op
      break;
    default:
      DE_SWITCH_UNEXPECTED_VALUE_REPORT(ScrubDirection, direction);
      break;
  }
  return point;
}

DEFloat multiplierForInteractiveScrubOfType(DETypeInfo *typeInfo, NSEventModifierFlags flags)
{
  DEFloat multiplier = 1.0;
  DEValue *minimumValue = typeInfo.minimumValue;
  DEValue *maximumValue = typeInfo.maximumValue;

  // Logic from FBPatchView.m in Origami
  if (flags & NSEventModifierFlagOption) {
    multiplier *= 0.1;
  } else if (flags & NSEventModifierFlagShift) {
    multiplier *= 10;
  }

  if (typeInfo.type == DEValueType::FLOAT) {
    BOOL isRangedSlider = (minimumValue.floatValue > -0.001 && minimumValue.floatValue < 0.001) &&
      (maximumValue.floatValue > 0.999 && maximumValue.floatValue < 1.001);

    BOOL isProgress = typeInfo.subtype.floatSubtype == DEValueSubtypeFloat::Percent;
    BOOL isCharacterSpacing = typeInfo.subtype.floatSubtype == DEValueSubtypeFloat::CharacterSpacing;

    if (isRangedSlider || isProgress || isCharacterSpacing) {
      multiplier *= 0.01;
    }
  } else if (typeInfo.type == DEValueType::INTEGER) {
    if (typeInfo.subtype.integerSubtype == DEValueSubtypeInteger::Enum) {
      multiplier *= 0.05;
    } else {
      multiplier *= 1.0;
    }
  } else if (typeInfo.type == DEValueType::VEC2 || typeInfo.type == DEValueType::VEC3) {
    if (typeInfo.subtype.floatSubtype == DEValueSubtypeFloat::Percent ||
        typeInfo.subtype.floatSubtype == DEValueSubtypeFloat::Anchor) {
      multiplier *= 0.01;
    }
  } else if (typeInfo.type == DEValueType::VEC4) {
    // Padding/margin should scrub as whole numbers
    if (typeInfo.subtype.floatSubtype == DEValueSubtypeFloat::Edges ||
        typeInfo.subtype.floatSubtype == DEValueSubtypeFloat::CornerRadius) {
      multiplier = 1.0;
    } else if (typeInfo.subtype.floatSubtype == DEValueSubtypeFloat::Position) {
      // Position should work as usual.
    } else {
      multiplier *= 0.01;
    }
  }

  return multiplier;
}
