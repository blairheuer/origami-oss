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

#import "DESemaphoreEnums.h"

#import <EditorLib/DESemaphoreConstants.h>

#pragma mark - Align Items

using diamond::engine::FlexAlignItems;

static const struct {
  NSString *asString;
  CGFloat asEnum;
} AlignItemsLUT[] = {
  {kDESemaphoreLayoutAlignItemsFlexStart, 0.f},
  {kDESemaphoreLayoutAlignItemsCenter, 0.5f},
  {kDESemaphoreLayoutAlignItemsFlexEnd, 1.f},
};

BOOL deSemaphoreLayoutAlignItemsValid(NSString *alignItems)
{
  for (const auto &item : AlignItemsLUT) {
    if ([item.asString isEqualToString:alignItems]) {
      return YES;
    }
  }
  return NO;
}

CGFloat deSemaphoreLayoutAlignItemsRead(NSString *alignItems)
{
  for (const auto &item : AlignItemsLUT) {
    if ([item.asString isEqualToString:alignItems]) {
      return item.asEnum;
    }
  }
  return 0.f; // Default
}

NSString *deSemaphoreLayoutAlignItemsWrite(CGFloat alignItems)
{
  if (alignItems < 1.0 / 3) {
    return kDESemaphoreLayoutAlignItemsFlexStart;
  } else if (alignItems > 2.0 / 3) {
    return kDESemaphoreLayoutAlignItemsFlexEnd;
  } else {
    return kDESemaphoreLayoutAlignItemsCenter;
  }
}

#pragma mark - Align Self

using diamond::engine::FlexAlignSelf;

static const struct {
  NSString *asString;
  FlexAlignSelf asEnum;
} AlignSelfLUT[] = {
  {kDESemaphoreLayoutAlignSelfAuto, FlexAlignSelf::AUTO},
  {kDESemaphoreLayoutAlignSelfFlexStart, FlexAlignSelf::FLEX_START},
  {kDESemaphoreLayoutAlignSelfCenter, FlexAlignSelf::CENTER},
  {kDESemaphoreLayoutAlignSelfFlexEnd, FlexAlignSelf::FLEX_END},
  {kDESemaphoreLayoutAlignSelfStretch, FlexAlignSelf::STRETCH},
};

NSString *deSemaphoreLayoutAlignSelfWrite(FlexAlignSelf alignSelf)
{
  for (const auto &item : AlignSelfLUT) {
    if (item.asEnum == alignSelf) {
      return item.asString;
    }
  }
  return kDESemaphoreLayoutAlignSelfAuto; // Default
}

#pragma mark - Anchor

static const struct {
  NSString *asString;
  CGFloat anchor;
} AnchorLUT[] = {
  {kDESemaphoreLayoutAnchorFlexStart, 0.0},
  {kDESemaphoreLayoutAnchorCenter, 0.5},
  {kDESemaphoreLayoutAnchorFlexEnd, 1.0},
};

BOOL deSemaphoreLayoutAnchorValid(NSString *anchor)
{
  for (const auto &item : AnchorLUT) {
    if ([item.asString isEqualToString:anchor]) {
      return YES;
    }
  }
  return NO;
}

CGFloat deSemaphoreLayoutAnchorRead(NSString *anchor)
{
  for (const auto &item : AnchorLUT) {
    if ([item.asString isEqualToString:anchor]) {
      return item.anchor;
    }
  }
  return 0.0; // Default
}

#pragma mark - Direction

using diamond::engine::FlexDirection;

static const struct {
  NSString *asString;
  FlexDirection asEnum;
} DirectionLUT[] = {
  // NOTE: Semaphore doesn't know anything about reverse directions, so we are just
  // mapping them to their normal direction here. Everything will be backwards!
  {kDESemaphoreLayoutDirectionColumn, FlexDirection::COLUMN},
  {kDESemaphoreLayoutDirectionRow, FlexDirection::ROW},
  {kDESemaphoreLayoutDirectionGrid, FlexDirection::GRID},
};

BOOL deSemaphoreLayoutDirectionValid(NSString *direction)
{
  for (const auto &item : DirectionLUT) {
    if ([item.asString isEqualToString:direction]) {
      return YES;
    }
  }
  return NO;
}

FlexDirection deSemaphoreLayoutDirectionRead(NSString *direction)
{
  for (const auto &item : DirectionLUT) {
    if ([item.asString isEqualToString:direction]) {
      return item.asEnum;
    }
  }
  return FlexDirection::COLUMN; // Default
}

NSString *deSemaphoreLayoutDirectionWrite(FlexDirection direction)
{
  for (const auto &item : DirectionLUT) {
    if (item.asEnum == direction) {
      return item.asString;
    }
  }
  return kDESemaphoreLayoutDirectionColumn; // Default
}

#pragma mark - Justify Content

using diamond::engine::FlexJustifyContent;

static const struct {
  NSString *asString;
  FlexJustifyContent asEnum;
} JustifyContentLUT[] = {
  {kDESemaphoreLayoutJustifyContentFlexStart, FlexJustifyContent::FLEX_START},
  {kDESemaphoreLayoutJustifyContentCenter, FlexJustifyContent::CENTER},
  {kDESemaphoreLayoutJustifyContentFlexEnd, FlexJustifyContent::FLEX_END},
  {kDESemaphoreLayoutJustifyContentSpaceBetween, FlexJustifyContent::SPACE_BETWEEN},
  {kDESemaphoreLayoutJustifyContentSpaceAround, FlexJustifyContent::SPACE_AROUND},
};

NSString *deSemaphoreLayoutJustifyContentWrite(CGFloat justifyContent)
{
  if (justifyContent < 1.0 / 3) {
    return kDESemaphoreLayoutJustifyContentFlexStart;
  } else if (justifyContent > 2.0 / 3) {
    return kDESemaphoreLayoutJustifyContentFlexEnd;
  } else {
    return kDESemaphoreLayoutJustifyContentCenter;
  }
}

#pragma mark - Flex Grow

#pragma mark - Position Absolute

static const struct {
  NSString *asString;
  BOOL absolute;
} PositionLUT[] = {
  {kDESemaphoreLayoutPositionAbsolute, YES},
  {kDESemaphoreLayoutPositionRelative, NO},
};

BOOL deSemaphoreLayoutPositionValid(NSString *position)
{
  for (const auto &item : PositionLUT) {
    if ([item.asString isEqualToString:position]) {
      return YES;
    }
  }
  return NO;
}

BOOL deSemaphoreLayoutPositionRead(NSString *position)
{
  for (const auto &item : PositionLUT) {
    if ([item.asString isEqualToString:position]) {
      return item.absolute;
    }
  }
  return NO; // Default
}

NSString *deSemaphoreLayoutPositionWrite(BOOL absolutePosition)
{
  for (const auto &item : PositionLUT) {
    if (item.absolute == absolutePosition) {
      return item.asString;
    }
  }
  return kDESemaphoreLayoutPositionRelative; // Default
}

#pragma mark - Wrap

static const struct {
  NSString *asString;
  BOOL wrap;
} WrapLUT[] = {
  {kDESemaphoreLayoutWrapOn, YES},
  {kDESemaphoreLayoutWrapOff, NO},
};

NSString *deSemaphoreLayoutWrapWrite(BOOL wrap)
{
  for (const auto &item : WrapLUT) {
    if (item.wrap == wrap) {
      return item.asString;
    }
  }
  return kDESemaphoreLayoutWrapOff; // Default
}

#pragma mark - ContentMode

static const struct {
  NSString *asString;
  diamond::engine::ContentMode asEnum;
} FillBehaviorLUT[] = {
  {kDESemaphoreFillBehaviorFill, diamond::engine::ContentMode::RESIZE_ASPECT_FILL},
  {kDESemaphoreFillBehaviorFit, diamond::engine::ContentMode::RESIZE_ASPECT},
  {kDESemaphoreFillBehaviorStretch, diamond::engine::ContentMode::RESIZE},
  {kDESemaphoreFillBehaviorTile, diamond::engine::ContentMode::TILE},
};

diamond::engine::ContentMode deSemaphoreFillContentModeRead(NSString *fillBehavior)
{
  for (const auto &item : FillBehaviorLUT) {
    if ([item.asString isEqualToString:fillBehavior]) {
      return item.asEnum;
    }
  }
  return diamond::engine::ContentMode::RESIZE_ASPECT_FILL; // Default
}

NSString *deSemaphoreFillContentModeWrite(diamond::engine::ContentMode contentMode)
{
  for (const auto &item : FillBehaviorLUT) {
    if (item.asEnum == contentMode) {
      return item.asString;
    }
  }
  return kDESemaphoreFillBehaviorFill; // Default
}

#pragma mark - Blend Mode

using diamond::engine::BlendMode;

static const struct {
  NSString *asString;
  BlendMode asEnum;
} BlendModeLUT[] = {
  {@"normal", BlendMode::Normal},
  {@"darken", BlendMode::Darken},
  {@"multiply", BlendMode::Multiply},
  {@"colorBurn", BlendMode::ColorBurn},
  {@"lighten", BlendMode::Lighten},
  {@"screen", BlendMode::Screen},
  {@"colorDodge", BlendMode::ColorDodge},
  {@"overlay", BlendMode::Overlay},
  {@"softLight", BlendMode::SoftLight},
  {@"hardLight", BlendMode::HardLight},
  {@"difference", BlendMode::Difference},
  {@"exclusion", BlendMode::Exclusion},
  {@"hue", BlendMode::Hue},
  {@"saturation", BlendMode::Saturation},
  {@"color", BlendMode::Color},
  {@"luminosity", BlendMode::Luminosity},
  {@"plusLighter", BlendMode::PlusLighter},
  {@"plusDarker", BlendMode::PlusDarker},
};

BlendMode deSemaphoreBlendModeRead(NSString *blendMode)
{
  for (const auto &item : BlendModeLUT) {
    if ([item.asString isEqualToString:blendMode]) {
      return item.asEnum;
    }
  }
  return BlendMode::Normal;
}

#pragma mark - SublayerStacking

using diamond::engine::SublayerStacking;

static const struct {
  NSString *asString;
  SublayerStacking asEnum;
} SublayerStackingLUT[] = {
  {kDESemaphoreLayoutStackLastOnTop, SublayerStacking::LastOnTop},
  {kDESemaphoreLayoutStackFirstOnTop, SublayerStacking::FirstOnTop},
};

BOOL deSemaphoreLayoutStackValid(NSString *stack)
{
  for (const auto &item : SublayerStackingLUT) {
    if ([item.asString isEqualToString:stack]) {
      return YES;
    }
  }
  return NO;
}

SublayerStacking deSemaphoreLayoutStackRead(NSString *stack)
{
  for (const auto &item : SublayerStackingLUT) {
    if ([item.asString isEqualToString:stack]) {
      return item.asEnum;
    }
  }
  return SublayerStacking::LastOnTop; // Default for Layout
}
