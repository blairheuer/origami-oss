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

#include <string>

#include <Common/DPlatformDefines.h>
#include <Utils/DDefines.h>
#include <diamond/foundation/dmath.h>
#include <diamond/foundation/render_layer.h>

#if TARGET_OS_IPHONE
#define DRFontWeight UIFontWeight
#define DRFontWeightUltraLight UIFontWeightUltraLight
#define DRFontWeightThin UIFontWeightThin
#define DRFontWeightLight UIFontWeightLight
#define DRFontWeightRegular UIFontWeightRegular
#define DRFontWeightMedium UIFontWeightMedium
#define DRFontWeightSemibold UIFontWeightSemibold
#define DRFontWeightBold UIFontWeightBold
#define DRFontWeightHeavy UIFontWeightHeavy
#define DRFontWeightBlack UIFontWeightBlack
#else
#define DRFontWeight NSFontWeight
#define DRFontWeightUltraLight NSFontWeightUltraLight
#define DRFontWeightThin NSFontWeightThin
#define DRFontWeightLight NSFontWeightLight
#define DRFontWeightRegular NSFontWeightRegular
#define DRFontWeightMedium NSFontWeightMedium
#define DRFontWeightSemibold NSFontWeightSemibold
#define DRFontWeightBold NSFontWeightBold
#define DRFontWeightHeavy NSFontWeightHeavy
#define DRFontWeightBlack NSFontWeightBlack
#endif

struct FontTraits {
  DRFontWeight weight;
  BOOL italic;
};

// TODO: make platform-dependent
D_EXTERN NSArray<NSString*>* DTSystemFontGetOptions();

D_EXTERN NSString* DTFontSystemName;

D_EXTERN DRFont*
DTParseFont(NSString* fontName, CGFloat size, NSString* platformName);

// Resolves the base font via DTParseFont, then applies OpenType variation axes
// on top of it. `variationAxes` maps an axis identifier (the OpenType tag's
// FourCharCode) to its value. A nil/empty map returns the base font unchanged.
// Results are cached (keyed on name/size/platform/axes).
D_EXTERN DRFont* DTParseFontWithVariations(
    NSString* fontName,
    CGFloat size,
    NSString* platformName,
    NSDictionary<NSNumber*, NSNumber*>* variationAxes);

// Clears the internal font caches. Call after registering fonts that may have
// already been requested and cached as a system-font fallback before they were
// available — e.g. embedded fonts arriving over the mirroring channel.
D_EXTERN void DTParseFontClearCache(void);

D_EXTERN FontTraits DTFontTraitsFromFontName(NSString* fontName);

D_EXTERN NSString* DTFontFamilyFromFontName(NSString* fontName);

D_EXTERN NSString* DTFontNameWithFontFamilyAndFontTraits(
    NSString* fontFamily,
    const FontTraits& fontTraits);
