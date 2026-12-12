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

#import "DEPatchGraphAppearance.h"

#import <DiamondPreferences/DEPreferences.h>

void DEPatchGraphAppearanceSync(id<NSAppearanceCustomization> view)
{
  switch (DEPreferences.patchGraphAppearance) {
    case DEPatchGraphAppearanceLightMode:
      view.appearance = [NSAppearance appearanceNamed:NSAppearanceNameAqua];
      break;
    case DEPatchGraphAppearanceDarkMode:
      view.appearance = [NSAppearance appearanceNamed:NSAppearanceNameDarkAqua];
      break;
    case DEPatchGraphAppearanceSystemDefault:
      view.appearance = nil; // Reset to use system
      break;
    case DEPatchGraphAppearanceUseLegacy:
      view.appearance = nil; // Old colors do not respond to this so just disable.
      break;
    default:
      // Since this comes from a preference, we could get invalid data, so just default to dark mode.
      view.appearance = [NSAppearance appearanceNamed:NSAppearanceNameDarkAqua];
      break;
  }
}
