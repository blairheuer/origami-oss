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

#import "DFontManager.h"

#import <CoreText/CoreText.h>

#import <DEReportObjC/DEReportObjC.h>

NS_ASSUME_NONNULL_BEGIN

// Font container formats CoreText can register. WOFF/WOFF2 are intentionally excluded (they are not
// registrable on Apple platforms); font import/scan reject them before they ever reach this store.
static NSSet<NSString *> *_supportedFontExtensions(void)
{
  static NSSet<NSString *> *extensions;
  static dispatch_once_t onceToken;
  dispatch_once(&onceToken, ^{
    extensions = [NSSet setWithObjects:@"ttf", @"otf", @"ttc", @"dfont", nil];
  });
  return extensions;
}

static NSArray<NSURL *> *_fontURLsInDirectory(NSURL *directoryURL)
{
  NSArray<NSURL *> *const contents =
    [[NSFileManager defaultManager] contentsOfDirectoryAtURL:directoryURL
                                  includingPropertiesForKeys:nil
                                                     options:NSDirectoryEnumerationSkipsHiddenFiles
                                                       error:nil];
  NSMutableArray<NSURL *> *const fontURLs = [NSMutableArray array];
  for (NSURL *const url in contents) {
    if ([_supportedFontExtensions() containsObject:url.pathExtension.lowercaseString]) {
      [fontURLs addObject:url];
    }
  }
  return fontURLs;
}

static NSArray *_fontDescriptorsAtURL(NSURL *fontURL)
{
  return (__bridge_transfer NSArray *)CTFontManagerCreateFontDescriptorsFromURL((__bridge CFURLRef)fontURL);
}

static NSString *_Nullable _fontDescriptorStringAttribute(CTFontDescriptorRef descriptor, CFStringRef attribute)
{
  return (__bridge_transfer NSString *)CTFontDescriptorCopyAttribute(descriptor, attribute);
}

@implementation DFontManager {
  NSURL *_fontsDirectoryURL;
  NSMutableDictionary<NSString *, NSURL *> *_registeredURLsByPath;
}

- (instancetype)initWithFontsDirectoryURL:(NSURL *)fontsDirectoryURL
{
  self = [super init];
  if (!self) {
    return nil;
  }
  _fontsDirectoryURL = [fontsDirectoryURL copy];
  _registeredURLsByPath = [NSMutableDictionary dictionary];
  return self;
}

- (void)dealloc
{
  [self unregisterEmbeddedFonts];
}

- (void)registerEmbeddedFonts
{
  NSArray<NSURL *> *const contents =
    [[NSFileManager defaultManager] contentsOfDirectoryAtURL:_fontsDirectoryURL
                                  includingPropertiesForKeys:nil
                                                     options:NSDirectoryEnumerationSkipsHiddenFiles
                                                       error:nil];
  for (NSURL *const fontURL in contents) {
    if (![_supportedFontExtensions() containsObject:fontURL.pathExtension.lowercaseString]) {
      continue;
    }
    [self registerFontAtURL:fontURL];
  }
}

- (BOOL)registerFontAtURL:(NSURL *)fontURL
{
  NSString *const path = fontURL.path;
  if (path == nil || _registeredURLsByPath[path] != nil) {
    return NO;
  }

  CFErrorRef error = NULL;
  if (!CTFontManagerRegisterFontsForURL((__bridge CFURLRef)fontURL, kCTFontManagerScopeProcess, &error)) {
    NSError *const nsError = (__bridge_transfer NSError *)error;
    DECReportWarning(@"Failed to register embedded font %@: %@", fontURL.lastPathComponent, nsError);
    return NO;
  }

  _registeredURLsByPath[path] = fontURL;

  return YES;
}

- (void)unregisterEmbeddedFonts
{
  for (NSURL *const fontURL in _registeredURLsByPath.allValues) {
    CFErrorRef error = NULL;
    if (!CTFontManagerUnregisterFontsForURL((__bridge CFURLRef)fontURL, kCTFontManagerScopeProcess, &error)) {
      NSError *const nsError = (__bridge_transfer NSError *)error;
      DECReportWarning(@"Failed to unregister embedded font %@: %@", fontURL.lastPathComponent, nsError);
    }
  }
  [_registeredURLsByPath removeAllObjects];
}

- (NSSet<NSString *> *)embeddedPostScriptNames
{
  NSMutableSet<NSString *> *const names = [NSMutableSet set];
  for (NSURL *const fontURL in _fontURLsInDirectory(_fontsDirectoryURL)) {
    for (id const descriptorObject in _fontDescriptorsAtURL(fontURL)) {
      CTFontDescriptorRef const descriptor = (__bridge CTFontDescriptorRef)descriptorObject;
      NSString *const name = _fontDescriptorStringAttribute(descriptor, kCTFontNameAttribute);
      if (name.length > 0) {
        [names addObject:name];
      }
    }
  }
  return names;
}

- (nullable NSURL *)fileURLForPostScriptName:(NSString *)postScriptName
{
  for (NSURL *const fontURL in _fontURLsInDirectory(_fontsDirectoryURL)) {
    for (id const descriptorObject in _fontDescriptorsAtURL(fontURL)) {
      CTFontDescriptorRef const descriptor = (__bridge CTFontDescriptorRef)descriptorObject;
      NSString *const name = _fontDescriptorStringAttribute(descriptor, kCTFontNameAttribute);
      if ([name isEqualToString:postScriptName]) {
        return fontURL;
      }
    }
  }
  return nil;
}

- (NSArray<DRFont *> *)availableFonts
{
#if TARGET_OS_OSX
  NSArray<NSURL *> *const documentFontURLs = _fontURLsInDirectory(_fontsDirectoryURL);
  NSFontManager *const systemFontManager = [NSFontManager sharedFontManager];
  NSMutableOrderedSet<NSString *> *const availableNames =
    [NSMutableOrderedSet orderedSetWithArray:[systemFontManager.availableFontFamilies
                                               sortedArrayUsingSelector:@selector(caseInsensitiveCompare:)]];
  [availableNames
    addObjectsFromArray:[systemFontManager.availableFonts sortedArrayUsingSelector:@selector(caseInsensitiveCompare:)]];

  NSMutableArray<DRFont *> *const result = [NSMutableArray arrayWithCapacity:availableNames.count];
  for (NSString *const name in availableNames) {
    DRFont *const font = [DRFont fontWithName:name size:12.0];
    if (font == nil) {
      continue;
    }
    NSURL *const fileURL =
      (__bridge_transfer NSURL *)CTFontCopyAttribute((__bridge CTFontRef)font, kCTFontURLAttribute);
    if (fileURL.isFileURL && ![[NSFileManager defaultManager] fileExistsAtPath:fileURL.path]) {
      continue;
    }
    const CTFontManagerScope scope =
      fileURL != nil ? CTFontManagerGetScopeForURL((__bridge CFURLRef)fileURL) : kCTFontManagerScopeNone;
    if (scope != kCTFontManagerScopeProcess) {
      [result addObject:font];
    }
  }

  for (NSURL *const fontURL in documentFontURLs) {
    for (id const descriptorObject in _fontDescriptorsAtURL(fontURL)) {
      CTFontRef const font = CTFontCreateWithFontDescriptor((__bridge CTFontDescriptorRef)descriptorObject, 12.0, NULL);
      if (font != NULL) {
        [result addObject:(__bridge_transfer DRFont *)font];
      }
    }
  }
  return result;
#else
  return @[];
#endif
}

@end

NS_ASSUME_NONNULL_END
