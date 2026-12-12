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

#import "DTParseFont.h"

#import <CoreText/CoreText.h>

#import <Common/DPlatforms.h>
#import <EngineTypeAdapter/objc_interop.h>

#import "DTFontLineHeight.h"

// If we want to make an iOS-based editor, we would need to change the
// definition here
#if TARGET_OS_IPHONE
#define DR_IS_EDITOR 0
#else
#define DR_IS_EDITOR 1
#endif

struct DTFontAttributes {
  bool useSystemFont = false;
  bool isNativeSystemFont = false;
  NSString* fontFamily = nil;
  FontTraits fontTraits{};
};

NSString* DTFontSystemName = @"System";
NSString* DTSystemFontFamilyName = ^NSString* {
  // Here we pull out the family name from the default system font to use as a
  // baseline. i.e. .SFUI-Regular would become SFUI.
  return [[[[DRFont systemFontOfSize:12].fontName
      stringByReplacingOccurrencesOfString:@"."
                                withString:@""]
      componentsSeparatedByString:@"-"] firstObject];
}();

static const struct {
  NSString* name;
  DRFontWeight weight;
  bool italic;
} DRFontLUT[] = {
    {@"UltraLight", DRFontWeightUltraLight, false},
    {@"Thin", DRFontWeightThin, false},
    {@"Light", DRFontWeightLight, false},
    {@"Regular", DRFontWeightRegular, false},
    {@"Medium", DRFontWeightMedium, false},
    {@"Semibold", DRFontWeightSemibold, false},
    {@"Bold", DRFontWeightBold, false},
    {@"Heavy", DRFontWeightHeavy, false},
    {@"Black", DRFontWeightBlack, false},

    {@"UltraLightItalic", DRFontWeightUltraLight, true},
    {@"ThinItalic", DRFontWeightThin, true},
    {@"LightItalic", DRFontWeightLight, true},
    {@"RegularItalic", DRFontWeightRegular, true},
    {@"MediumItalic", DRFontWeightMedium, true},
    {@"SemiboldItalic", DRFontWeightSemibold, true},
    {@"BoldItalic", DRFontWeightBold, true},
    {@"HeavyItalic", DRFontWeightHeavy, true},
    {@"BlackItalic", DRFontWeightBlack, true},
};

static FontTraits extractFontTraitsFromName(NSString* name) {
  for (const auto& item : DRFontLUT) {
    if ([item.name caseInsensitiveCompare:name] == NSOrderedSame) {
      return {item.weight, item.italic};
    }
  }
  return {DRFontWeightRegular, false};
}

static NSString* stringifyFontTraits(const FontTraits& fontTraits) {
  for (const auto& item : DRFontLUT) {
    if (item.weight == fontTraits.weight && item.italic == fontTraits.italic) {
      return item.name;
    }
  }
  return @"Regular";
}

NSArray<NSString*>* DTSystemFontGetOptions() {
  NSMutableArray<NSString*>* outArr = [NSMutableArray array];
  for (const auto& item : DRFontLUT) {
    [outArr addObject:item.name];
  }
  return outArr;
}

static DRFont* DRNativeSystemFont(
    CGFloat fontSize,
    const FontTraits& fontTraits);

static DRFont* DRCustomFontOrFallback(
    NSString* fontNameString,
    CGFloat fontSize,
    const FontTraits& fallbackFontTraits) {
  DRFont* f = [DRFont fontWithName:fontNameString size:fontSize];
  if (!f) {
    // Fonts usually don't contain whitespaces, check if this is a mistake and
    // try to find the font again without any whitespaces.
    NSRange whiteSpaceRange = [fontNameString
        rangeOfCharacterFromSet:[NSCharacterSet whitespaceCharacterSet]];
    if (whiteSpaceRange.location != NSNotFound) {
      f = [DRFont
          fontWithName:[fontNameString stringByReplacingOccurrencesOfString:@" "
                                                                 withString:@""]
                  size:fontSize];
      if (f) {
        return f;
      }
    }

    // Some system fonts have a "." before their name, maybe to make them
    // private or maybe so they don't conflict with bundled fonts. For example,
    // we get nil for "SFUIDisplay-Medium" but we get the correct font for
    // ".SFUIDisplay-Medium"

    // NB: As of iOS 13, loading private font files (i.e. .SFUIText-Regular), is
    // not allowed and will return Times New Roman.

    // We will just fallback to use systemFontOfSize:weight: below to query the
    // system font.
  }
  // Fall back to system font if none found
  return f ?: DRNativeSystemFont(fontSize, fallbackFontTraits);
};

#if DR_IS_EDITOR
static DRFont* DRAndroidSystemFont(
    CGFloat fontSize,
    const FontTraits& fontTraits) {
  for (const auto& item : DRFontLUT) {
    // Assume here that fontTraits only come about with these exact weight
    // constants
    if (item.italic == fontTraits.italic && item.weight == fontTraits.weight) {
      return [DRFont
          fontWithName:[NSString stringWithFormat:@"Roboto-%@", item.name]
                  size:fontSize];
    }
  }
  return [DRFont fontWithName:@"Roboto-Medium" size:fontSize];
}

#endif

#if TARGET_OS_IPHONE
static DRFont* DRiOSSFUIFont(CGFloat fontSize, const FontTraits& fontTraits) {
  DRFont* f = [DRFont systemFontOfSize:fontSize weight:fontTraits.weight];

  // Update to include italic, if required.
  if (fontTraits.italic) {
    UIFontDescriptor* d = [f.fontDescriptor
        fontDescriptorWithSymbolicTraits:f.fontDescriptor.symbolicTraits |
        UIFontDescriptorTraitItalic];
    if (d) {
      d = [d fontDescriptorByAddingAttributes:@{
        UIFontDescriptorTraitsAttribute : @{
          UIFontWeightTrait : @(fontTraits.weight),
          UIFontSymbolicTrait : @(d.symbolicTraits),
        },
      }];
      f = [UIFont fontWithDescriptor:d size:fontSize];
    }
  }

  return f;
}

#endif

static DRFont* DRNativeSystemFont(
    CGFloat fontSize,
    const FontTraits& fontTraits) {
#if TARGET_OS_IPHONE
  return DRiOSSFUIFont(fontSize, fontTraits);
#elif TARGET_OS_OSX
  DRFont* f = [DRFont systemFontOfSize:fontSize weight:fontTraits.weight];

  // Update to include italic, if required.
  if (fontTraits.italic) {
    NSFontDescriptorSymbolicTraits symbolicTraits = NSFontDescriptorTraitItalic;

    // Weight will not be persisted when updating the descriptor with italic,
    // despite the API claiming this to be the case, so be sure to specify it
    // when it should be on.
    if (fontTraits.weight != DRFontWeightRegular) {
      symbolicTraits |= NSFontDescriptorTraitBold;
    }

    NSFontDescriptor* d =
        [f.fontDescriptor fontDescriptorWithSymbolicTraits:symbolicTraits];
    f = [NSFont fontWithDescriptor:d size:fontSize];
  }

  return f;
#endif
};

#if TARGET_OS_OSX

static NSString* DRVariantNameFromFontTraits(const FontTraits& fontTraits) {
  for (const auto& item : DRFontLUT) {
    if (fontTraits.italic == item.italic && fontTraits.weight == item.weight) {
      return item.name;
    }
  }
  return nil;
}

static DRFont* DRiOSSFUIFont(CGFloat fontSize, const FontTraits& fontTraits) {
  // Assume that our system font is an OK iOS system font
  if (NSAppKitVersionNumber > NSAppKitVersionNumber10_10_Max) {
    return DRNativeSystemFont(fontSize, fontTraits);
  } else {
    NSString* variantName = DRVariantNameFromFontTraits(fontTraits);
    NSString* baseName;
    if (fontSize >= 20.0) {
      baseName = @"SFUIDisplay";
    } else {
      baseName = @"SFUIText";
    }
    NSString* fontNameString =
        [NSString stringWithFormat:@"%@-%@", baseName, variantName];
    return DRCustomFontOrFallback(fontNameString, fontSize, fontTraits);
  }
}

#endif

static DTFontAttributes fontAttributesFromFontName(
    NSString* fontName,
    NSString* platformName) {
  DTFontAttributes fontAttributes{
      .useSystemFont = false,
      .isNativeSystemFont = false,
      .fontFamily = nil,
  };

  NSArray<NSString*>* components = [fontName componentsSeparatedByString:@"-"];

  if (components.count == 2) {
    fontAttributes.fontFamily = components[0];
#if !DR_IS_EDITOR
    // NB: As of iOS 13, loading private font files (i.e. .SFUIText-Regular), is
    // not allowed and will return Times New Roman. To fix this, we check to see
    // if the requested font's font family is that of the systems, and then use
    // -systemFontOfSize:... to query for the system font.
    fontAttributes.useSystemFont =
        ([fontAttributes.fontFamily isEqualToString:DTFontSystemName] ||
         [fontAttributes.fontFamily isEqualToString:@"SFProDisplay"] ||
         [fontAttributes.fontFamily isEqualToString:@"SFProText"] ||
         [fontAttributes.fontFamily isEqualToString:@"SFPro"] ||
         [fontAttributes.fontFamily containsString:DTSystemFontFamilyName]);
#else
    fontAttributes.useSystemFont =
        [fontAttributes.fontFamily isEqualToString:DTFontSystemName];
#endif
    fontAttributes.isNativeSystemFont =
        [platformName isEqualToString:DNativePlatform()];
    fontAttributes.fontTraits = extractFontTraitsFromName(components[1]);
  }
  return fontAttributes;
}

// File-scope so DTParseFontClearCache() can flush them when fonts are
// registered after text has already been resolved (e.g. embedded fonts arriving
// over the mirroring channel after the first frames have rendered). Text can be
// laid out off the main thread, so the caches are created once via
// dispatch_once to keep initialization thread-safe (NSCache itself is
// thread-safe thereafter).
static NSCache* _DTFontCache;
static NSCache* _DTVariationFontCache;

static void _DTEnsureFontCaches(void) {
  static dispatch_once_t onceToken;
  dispatch_once(&onceToken, ^{
    _DTFontCache = [[NSCache alloc] init];
    _DTFontCache.countLimit = 512;
    _DTVariationFontCache = [[NSCache alloc] init];
    _DTVariationFontCache.countLimit = 512;
  });
}

void DTParseFontClearCache(void) {
  _DTEnsureFontCaches();
  [_DTFontCache removeAllObjects];
  [_DTVariationFontCache removeAllObjects];
}

DRFont* DTParseFont(
    NSString* fontNameString,
    CGFloat fontSize,
    NSString* platformName) {
  _DTEnsureFontCaches();
  NSCache* cache = _DTFontCache;

  id key = @[ fontNameString, @(fontSize), platformName ];
  DRFont* font = [cache objectForKey:key];
  if (font) {
    return font;
  }

  /*
   * We probably can't render android prototypes on iOS / Android
   * so, only apply logic assuming font installation on OS X.
   * Support "ComicSansMS", "System-Light", "SFUIText-Medium", @"System"
   */

  DTFontAttributes fontAttributes =
      fontAttributesFromFontName(fontNameString, platformName);

#if DR_IS_EDITOR
  if (fontAttributes.useSystemFont && fontAttributes.isNativeSystemFont) {
    font = DRNativeSystemFont(fontSize, fontAttributes.fontTraits);
  } else if (fontAttributes.useSystemFont) {
    // Here we must synthesize the correct platform font :(
    if ([platformName isEqualToString:@"iOS"]) {
      font = DRiOSSFUIFont(fontSize, fontAttributes.fontTraits);
    } else if ([platformName isEqualToString:@"Android"]) {
      font = DRAndroidSystemFont(fontSize, fontAttributes.fontTraits);
    } else {
      // Don't expect to hit this (editor but not OS X)
      font = [DRFont systemFontOfSize:fontSize];
    }
  } else {
    font = DRCustomFontOrFallback(
        fontNameString, fontSize, fontAttributes.fontTraits);
  }
#else
  if (fontAttributes.useSystemFont) {
    font = DRNativeSystemFont(fontSize, fontAttributes.fontTraits);
  } else {
    font = DRCustomFontOrFallback(
        fontNameString, fontSize, fontAttributes.fontTraits);
  }
#endif
  [cache setObject:font forKey:key];
  return font;
}

DRFont* DTParseFontWithVariations(
    NSString* fontNameString,
    CGFloat fontSize,
    NSString* platformName,
    NSDictionary<NSNumber*, NSNumber*>* variationAxes) {
  if (variationAxes.count == 0) {
    return DTParseFont(fontNameString, fontSize, platformName);
  }

  _DTEnsureFontCaches();
  NSCache* cache = _DTVariationFontCache;

  id key = @[ fontNameString, @(fontSize), platformName, variationAxes ];
  DRFont* cached = [cache objectForKey:key];
  if (cached) {
    return cached;
  }

  DRFont* baseFont = DTParseFont(fontNameString, fontSize, platformName);
  if (!baseFont) {
    return baseFont;
  }

  // NSFont/UIFont are toll-free bridged with CTFontRef, so we can vary the base
  // font by applying the variation axes through a font descriptor.
  CTFontDescriptorRef descriptor = CTFontDescriptorCreateWithAttributes(
      (__bridge CFDictionaryRef)
          @{(__bridge NSString*)kCTFontVariationAttribute : variationAxes});
  CTFontRef variedFont = CTFontCreateCopyWithAttributes(
      (__bridge CTFontRef)baseFont, fontSize, NULL, descriptor);
  CFRelease(descriptor);

  DRFont* font = variedFont ? (__bridge_transfer DRFont*)variedFont : baseFont;
  [cache setObject:font forKey:key];
  return font;
}

FontTraits DTFontTraitsFromFontName(NSString* fontName) {
  DTFontAttributes fontAttributes =
      fontAttributesFromFontName(fontName, DNativePlatform());
  return fontAttributes.fontTraits;
}

NSString* DTFontFamilyFromFontName(NSString* fontName) {
  DTFontAttributes fontAttributes =
      fontAttributesFromFontName(fontName, DNativePlatform());
  return fontAttributes.fontFamily;
}

NSString* DTFontNameWithFontFamilyAndFontTraits(
    NSString* fontFamily,
    const FontTraits& fontTraits) {
  if (fontFamily && ![fontFamily isEqualToString:@""]) {
    NSString* fontTraitsAsString = stringifyFontTraits(fontTraits);
    return [NSString stringWithFormat:@"%@-%@", fontFamily, fontTraitsAsString];
  }
  return @"";
}
