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

#import "DEInspectorColorPalette.h"

#import <Inspector/DEInspectorColor.h>
#import <OrigamiStyles/NSColor+DEColors.h>

namespace diamond::inspector::palette {
NSColor *bigSurBackground(BOOL bound, BOOL delegated)
{
  if (bound) {
    return [NSColor deCoreBlueWash];
  } else if (delegated) {
    return [NSColor deDelegatedBackground];
  }
  return [NSColor deTextFieldBackground];
}

NSColor *bigSurBorder()
{
  return [NSColor clearColor];
}

NSColor *background(BOOL bound, BOOL delegated)
{
  if (bound) {
    return [NSColor deCoreBlueWash];
  } else if (delegated) {
    return [NSColor deDelegatedBackground];
  }
  return [NSColor dePopupButton];
}

NSColor *border(BOOL bound, BOOL delegated)
{
  if (bound) {
    return [NSColor fbeAccentColor];
  } else if (delegated) {
    return [NSColor deDelegatedPrimary];
  }
  return [NSColor dePopupButtonBorder];
}

NSColor *textFieldBackground(BOOL bound, BOOL delegated)
{
  if (bound) {
    return [NSColor deCoreBlueWash];
  } else if (delegated) {
    return [NSColor deDelegatedBackground];
  }
  return [NSColor deTextFieldBackground];
}

NSColor *anchorViewBorder(BOOL bound, BOOL delegated)
{
  if (bound) {
    return [NSColor fbeBigSurBlueColor];
  } else if (delegated) {
    return [NSColor deDelegatedPrimary];
  }
  return [NSColor deAnchorViewOutline];
}

NSColor *anchorCircleFill(BOOL bound, BOOL delegated)
{
  if (bound) {
    return DEInspectorColor(59, 142, 237);
  } else if (delegated) {
    return [NSColor deDelegatedPrimary];
  }
  return [NSColor deAnchorViewSelectedCircle];
}

NSColor *wellBorder()
{
  return DEInspectorColor(0, 0.2);
}

NSColor *fill(BOOL bound, BOOL delegated)
{
  if (bound) {
    return DEInspectorColor(59, 142, 237);
  } else if (delegated) {
    return [NSColor deDelegatedPrimary];
  }
  return DEInspectorColor(51);
}

NSColor *text(BOOL bound, BOOL delegated, BOOL dependent)
{
  if (bound) {
    return DEInspectorColor(59, 142, 237);
  } else if (delegated) {
    return [NSColor deDelegatedPrimary];
  } else if (dependent) {
    return [NSColor disabledControlTextColor];
  }
  return [NSColor deTextPrimary];
}

NSColor *disabledText()
{
  return [NSColor disabledControlTextColor];
}

NSColor *lightText()
{
  return DEInspectorColor(178);
}

NSColor *dot(BOOL bound, BOOL delegated)
{
  if (bound) {
    return DEInspectorColor(149, 201, 248);
  } else if (delegated) {
    return [NSColor deDelegatedPrimary];
  }
  return DEInspectorColor(178);
}

NSColor *highlighted()
{
  return DEInspectorColor(217);
}

NSColor *shapeFill(BOOL bound, BOOL delegated)
{
  if (bound) {
    return DEInspectorColor(190, 221, 251);
  } else if (delegated) {
    return [NSColor deDelegatedBackground];
  }
  return DEInspectorColor(178);
}

NSColor *shapeBorder(BOOL bound, BOOL delegated)
{
  if (bound) {
    return DEInspectorColor(59, 142, 237);
  } else if (delegated) {
    return [NSColor deDelegatedPrimary];
  }
  return DEInspectorColor(51);
}

NSColor *connectionIcon(BOOL bound, BOOL delegated)
{
  if (bound) {
    return [NSColor fbeBigSurBlueColor];
  } else if (delegated) {
    return [NSColor deDelegatedPrimary];
  }
  return DEInspectorColor(161);
}

NSColor *checkerboard()
{
  return DEInspectorColor(230);
}

NSColor *sliderKnobBorder()
{
  return DEInspectorColor(0, 0.2);
}

NSColor *menuText(BOOL selected)
{
  return selected ? [NSColor selectedMenuItemTextColor] : [NSColor textColor];
}

NSColor *menuBackground(BOOL selected)
{
  return selected ? [NSColor fbeAccentColor] : [NSColor controlBackgroundColor];
}

NSColor *tableStyleMenuBackground(BOOL hover, BOOL pressed, BOOL activated)
{
  if (activated) {
    if (pressed) {
      // Darker blue
      return DEInspectorColor(42, 124, 208, 1);
    } else {
      return [NSColor fbeAccentColor];
    }
  } else if (hover || pressed) {
    if (pressed) {
      return DEInspectorColor(0, 0.15);
    } else {
      return tableControlBackground();
    }
  }
  return [NSColor whiteColor];
}

NSColor *tableStyleMenuTextForeground(BOOL hover, BOOL pressed, BOOL activated)
{
  if (activated) {
    return NSColor.whiteColor;
  } else if (hover || pressed) {
    return NSColor.blackColor;
  }
  return NSColor.blackColor;
}

NSColor *tableControlBackground()
{
  return DEInspectorColor(0, 0.05);
}
} // namespace diamond::inspector::palette
