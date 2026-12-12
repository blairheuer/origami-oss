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

#import "DEFontModel.h"

#import <CoreText/CoreText.h>

#import <AppKit/AppKit.h>
#import <Common/DFontManager.h>
#import <EditorLib/DEDocument.h>

#import "DEFontFaceDisplayName.h"

NS_ASSUME_NONNULL_BEGIN

static NSString *const kDEFontModelErrorDomain = @"DEFontModel";

typedef NS_ENUM(NSInteger, DEFontModelError) {
  DEFontModelErrorNotEmbeddable = 1,
  DEFontModelErrorCopyFailed = 2,
};

static NSSet<NSString *> *_supportedFontExtensions(void)
{
  static NSSet<NSString *> *extensions;
  static dispatch_once_t onceToken;
  dispatch_once(&onceToken, ^{
    extensions = [NSSet setWithObjects:@"ttf", @"otf", @"ttc", @"dfont", nil];
  });
  return extensions;
}

static BOOL _isSupportedFontURL(NSURL *url)
{
  return [_supportedFontExtensions() containsObject:url.pathExtension.lowercaseString];
}

static NSString *_displayNameAndPostScriptNamesForFontURL(NSURL *url, NSMutableSet<NSString *> *outPostScriptNames)
{
  NSString *displayName = nil;
  NSArray *const descriptors =
    (__bridge_transfer NSArray *)CTFontManagerCreateFontDescriptorsFromURL((__bridge CFURLRef)url);
  for (id const descriptorObject in descriptors) {
    CTFontDescriptorRef const descriptor = (__bridge CTFontDescriptorRef)descriptorObject;
    NSString *const postScriptName =
      (__bridge_transfer NSString *)CTFontDescriptorCopyAttribute(descriptor, kCTFontNameAttribute);
    if (postScriptName.length > 0) {
      [outPostScriptNames addObject:postScriptName];
    }
    if (displayName == nil) {
      NSString *const familyName =
        (__bridge_transfer NSString *)CTFontDescriptorCopyAttribute(descriptor, kCTFontFamilyNameAttribute);
      CTFontRef const font = CTFontCreateWithFontDescriptor(descriptor, 12.0, NULL);
      if (font != NULL) {
        displayName = DEFontFaceDisplayNameForFont(font, familyName ?: url.lastPathComponent);
        CFRelease(font);
      } else {
        displayName = familyName;
      }
    }
  }
  if (displayName.length > 0) {
    return displayName;
  }
  NSString *const lastComponent = url.lastPathComponent;
  if (lastComponent.length > 0) {
    return lastComponent;
  }
  return NSLocalizedString(@"Unknown Font", @"Fallback display name for a font whose name can't be read");
}

static NSSet<NSString *> *_postScriptNamesForFontURL(NSURL *url)
{
  NSMutableSet<NSString *> *const names = [NSMutableSet set];
  NSArray *const descriptors =
    (__bridge_transfer NSArray *)CTFontManagerCreateFontDescriptorsFromURL((__bridge CFURLRef)url);
  for (id const descriptorObject in descriptors) {
    CTFontDescriptorRef const descriptor = (__bridge CTFontDescriptorRef)descriptorObject;
    NSString *const name =
      (__bridge_transfer NSString *)CTFontDescriptorCopyAttribute(descriptor, kCTFontNameAttribute);
    if (name.length > 0) {
      [names addObject:name];
    }
  }
  return names;
}

// File URL of an installed font referenced by PostScript name, or nil if it isn't installed.
static NSURL *_Nullable _installedFontFileURLForName(NSString *name)
{
  NSFont *const font = [NSFont fontWithName:name size:12.0];
  if (font == nil) {
    return nil;
  }
  return (__bridge_transfer NSURL *)CTFontCopyAttribute((__bridge CTFontRef)font, kCTFontURLAttribute);
}

#pragma mark - DEFontModelEntry

@interface DEFontModelEntry ()
@property (nonatomic, readwrite, copy) NSString *displayName;
- (instancetype)initWithDisplayName:(NSString *)displayName state:(DEFontState)state fileURL:(nullable NSURL *)fileURL;
@end

@implementation DEFontModelEntry

- (instancetype)initWithDisplayName:(NSString *)displayName state:(DEFontState)state fileURL:(nullable NSURL *)fileURL
{
  self = [super init];
  if (!self) {
    return nil;
  }
  _displayName = [displayName copy];
  _state = state;
  _fileURL = [fileURL copy];
  return self;
}

@end

#pragma mark - DEFontModel

@interface DEFontModel ()
- (NSArray<DEFontModelEntry *> *)_computeEntries;
@end

@implementation DEFontModel {
  __weak DEDocument *_document;
  // Font names found by the last scan (nil until the user scans).
  NSSet<NSString *> *_Nullable _usedFontNames;
  // Memoized `entries` (directory I/O + CoreText parsing is expensive); nil = needs recompute.
  NSArray<DEFontModelEntry *> *_Nullable _cachedEntries;
}

// The embed state's single source of truth is `document.fontFileNamesToEmbed`: nil means "every font
// file present in `fonts/` is embedded" (the fresh-open default), otherwise exactly the named files
// are embedded. It lives on the document, so it survives this model being rebuilt (e.g. across bottom-
// HUD tab switches) and is exactly what save writes. Un-embedding removes a name from the set but
// keeps the file on disk, so the row stays (unchecked) and is reversible until save prunes it.
- (instancetype)initWithDocument:(DEDocument *)document
{
  self = [super init];
  if (!self) {
    return nil;
  }
  _document = document;
  return self;
}

- (NSArray<NSURL *> *)_fontsFolderURLs
{
  NSArray<NSURL *> *const contents =
    [[NSFileManager defaultManager] contentsOfDirectoryAtURL:_document.fontsDirectoryURL
                                  includingPropertiesForKeys:nil
                                                     options:NSDirectoryEnumerationSkipsHiddenFiles
                                                       error:nil];
  NSMutableArray<NSURL *> *const fontURLs = [NSMutableArray array];
  for (NSURL *const url in contents) {
    if (_isSupportedFontURL(url)) {
      [fontURLs addObject:url];
    }
  }
  return fontURLs;
}

- (BOOL)_isEmbeddedFileName:(NSString *)fileName
{
  NSSet<NSString *> *const embedSet = _document.fontFileNamesToEmbed;
  // nil = every file in `fonts/` is embedded (fresh-open default).
  return embedSet == nil || [embedSet containsObject:fileName];
}

// The set of embedded `fonts/` file names as a mutable set: a concrete copy of
// `document.fontFileNamesToEmbed`, or (when it's nil) every font file currently in `fonts/`.
- (NSMutableSet<NSString *> *)_materializedEmbeddedFileNames
{
  NSSet<NSString *> *const embedSet = _document.fontFileNamesToEmbed;
  if (embedSet != nil) {
    return [embedSet mutableCopy];
  }
  NSMutableSet<NSString *> *const allFileNames = [NSMutableSet set];
  for (NSURL *const url in [self _fontsFolderURLs]) {
    NSString *const fileName = url.lastPathComponent;
    if (fileName != nil) {
      [allFileNames addObject:fileName];
    }
  }
  return allFileNames;
}

- (NSArray<DEFontModelEntry *> *)entries
{
  if (_cachedEntries == nil) {
    _cachedEntries = [self _computeEntries];
  }
  NSArray<DEFontModelEntry *> *const cachedEntries = _cachedEntries;
  if (cachedEntries == nil) {
    return @[];
  }
  return cachedEntries;
}

- (NSArray<DEFontModelEntry *> *)_computeEntries
{
  NSMutableArray<DEFontModelEntry *> *const result = [NSMutableArray array];
  NSMutableSet<NSString *> *const embeddedPostScriptNames = [NSMutableSet set];
  NSMutableSet<NSString *> *const seenFontFilePaths = [NSMutableSet set];

  // 1. Fonts present in the prototype's `fonts/` folder (embedded = in the document's embed set).
  for (NSURL *const url in [self _fontsFolderURLs]) {
    NSString *const fileName = url.lastPathComponent;
    if (fileName == nil) {
      continue;
    }
    const BOOL embedded = [self _isEmbeddedFileName:fileName];
    NSMutableSet<NSString *> *const fontPostScriptNames = [NSMutableSet set];
    NSString *const displayName = _displayNameAndPostScriptNamesForFontURL(url, fontPostScriptNames);
    [result
      addObject:[[DEFontModelEntry alloc] initWithDisplayName:displayName
                                                        state:embedded ? DEFontStateEmbedded : DEFontStateAvailable
                                                      fileURL:url]];
    if (url.path != nil) {
      [seenFontFilePaths addObject:url.path];
    }
    [embeddedPostScriptNames unionSet:fontPostScriptNames];
  }

  // 2. Used fonts (from a scan) that aren't already embedded.
  for (NSString *const name in _usedFontNames) {
    if ([embeddedPostScriptNames containsObject:name]) {
      continue; // already represented by an embedded `fonts/` file
    }
    NSString *displayName = name;
    DEFontState state = DEFontStateMissing;
    NSURL *fileURL = nil;
    if ([name isEqualToString:@"System"]) {
      // Origami's system font resolves to San Francisco on every Apple platform: it's guaranteed
      // present and is not a real file to embed. This is the only font we treat as "System" — a font
      // merely installed under /System/ on this Mac (e.g. Zapfino) is NOT guaranteed on iOS, so the
      // user should be able to embed it.
      state = DEFontStateSystem;
    } else {
      NSFont *const installed = [NSFont fontWithName:name size:12.0];
      if (installed != nil) {
        fileURL = _installedFontFileURLForName(name);
        displayName = DEFontFaceDisplayNameForFont((__bridge CTFontRef)installed, installed.familyName ?: name);
        state = (fileURL != nil && _isSupportedFontURL(fileURL)) ? DEFontStateAvailable : DEFontStateNotEmbeddable;
      }
    }
    NSString *const filePath = fileURL.path;
    if (filePath != nil && [seenFontFilePaths containsObject:filePath]) {
      continue;
    }
    if (filePath != nil) {
      [seenFontFilePaths addObject:filePath];
    }
    [result addObject:[[DEFontModelEntry alloc] initWithDisplayName:displayName state:state fileURL:fileURL]];
  }

  NSMutableArray<NSString *> *const baseDisplayNames = [NSMutableArray arrayWithCapacity:result.count];
  for (DEFontModelEntry *const entry in result) {
    [baseDisplayNames addObject:entry.displayName];
  }
  NSArray<NSString *> *const displayNames = DEDisambiguatedFontDisplayNames(baseDisplayNames);
  for (NSUInteger index = 0; index < result.count; index++) {
    result[index].displayName = displayNames[index];
  }

  [result sortUsingComparator:^NSComparisonResult(DEFontModelEntry *a, DEFontModelEntry *b) {
    return [a.displayName caseInsensitiveCompare:b.displayName];
  }];
  return result;
}

- (void)mergeUsedFontNames:(NSSet<NSString *> *)usedFontNames
{
  _usedFontNames = [usedFontNames copy];
  _cachedEntries = nil;
  [_observer fontModelDidChange];
}

- (void)setEmbedded:(BOOL)embedded forEntry:(DEFontModelEntry *)entry
{
  if (entry.state == DEFontStateMissing || entry.state == DEFontStateNotEmbeddable ||
      entry.state == DEFontStateSystem) {
    return; // not toggleable
  }
  NSURL *const fileURL = entry.fileURL;
  if (fileURL == nil) {
    return;
  }
  if ([self _isURLInFontsFolder:fileURL]) {
    [self _setEmbedded:embedded forFontsFileURL:fileURL];
  } else if (embedded) {
    // A used, installed font: copy it into the prototype's fonts/ folder to embed it.
    [self _copyAndEmbedFontFromURL:fileURL];
  }
}

- (BOOL)importFontFromURL:(NSURL *)fontURL error:(NSError **)error
{
  // Embeddability probe (source of truth): CoreText must be able to read faces from the file. This
  // rejects formats we can't register/embed, e.g. .woff/.woff2.
  if (_postScriptNamesForFontURL(fontURL).count == 0) {
    if (error != NULL) {
      *error =
        [NSError errorWithDomain:kDEFontModelErrorDomain
                            code:DEFontModelErrorNotEmbeddable
                        userInfo:@{
                          NSLocalizedDescriptionKey :
                            NSLocalizedString(@"This font format can't be embedded — convert it to .ttf or .otf.",
                                              @"Fonts drawer error when importing a non-embeddable font file")
                        }];
    }
    return NO;
  }
  if (![self _copyAndEmbedFontFromURL:fontURL]) {
    if (error != NULL) {
      *error = [NSError errorWithDomain:kDEFontModelErrorDomain
                                   code:DEFontModelErrorCopyFailed
                               userInfo:@{
                                 NSLocalizedDescriptionKey :
                                   NSLocalizedString(@"Couldn't copy the font into the prototype.",
                                                     @"Fonts drawer error when a font file can't be copied on import")
                               }];
    }
    return NO;
  }
  return YES;
}

#pragma mark - Helpers

- (BOOL)_isURLInFontsFolder:(NSURL *)url
{
  // Resolve symlinks on both sides before comparing: enumerated file URLs come back canonicalized
  // (e.g. /private/var/folders/…) while the cache directory URL is /var/folders/… (a symlink), so a
  // raw path-prefix check would wrongly report NO and silently turn un-embed into a no-op.
  NSString *const folderPath = _document.fontsDirectoryURL.URLByResolvingSymlinksInPath.path;
  NSString *const filePath = url.URLByResolvingSymlinksInPath.path;
  if (folderPath == nil || filePath == nil) {
    return NO;
  }
  return [filePath hasPrefix:[folderPath stringByAppendingString:@"/"]];
}

- (void)_setEmbedded:(BOOL)embedded forFontsFileURL:(NSURL *)fileURL
{
  NSString *const fileName = fileURL.lastPathComponent;
  if (fileName == nil || [self _isEmbeddedFileName:fileName] == embedded) {
    return; // no-op
  }
  [self _applyEmbedded:embedded forFontsFileURL:fileURL fileName:fileName];

  NSUndoManager *const undoManager = _document.undoManager;
  [undoManager registerUndoWithTarget:self
                              handler:^(DEFontModel *model) {
                                [model _setEmbedded:!embedded forFontsFileURL:fileURL];
                              }];
  [undoManager setActionName:embedded ? NSLocalizedString(@"Embed Font", @"Undo action name for embedding a font")
                                      : NSLocalizedString(@"Remove Font", @"Undo action name for un-embedding a font")];
}

// Adds/removes `fileName` from the document's embed set and refreshes. Font registration lasts
// until the document closes, independently of whether the file is selected for persistence.
- (void)_applyEmbedded:(BOOL)embedded forFontsFileURL:(NSURL *)fileURL fileName:(NSString *)fileName
{
  NSMutableSet<NSString *> *const embedSet = [self _materializedEmbeddedFileNames];
  if (embedded) {
    [embedSet addObject:fileName];
    [_document.fontManager registerFontAtURL:fileURL];
  } else {
    [embedSet removeObject:fileName];
  }
  _document.fontFileNamesToEmbed = embedSet;
  _cachedEntries = nil;
  [_observer fontModelDidChange];
}

- (BOOL)_copyAndEmbedFontFromURL:(NSURL *)sourceURL
{
  NSFileManager *const fileManager = [NSFileManager defaultManager];
  NSURL *const fontsDirectoryURL = _document.fontsDirectoryURL;
  if (fontsDirectoryURL == nil ||
      ![fileManager createDirectoryAtURL:fontsDirectoryURL withIntermediateDirectories:YES attributes:nil error:nil]) {
    return NO;
  }

  NSString *const fileName = sourceURL.lastPathComponent;
  NSURL *const destinationURL = fileName != nil ? [fontsDirectoryURL URLByAppendingPathComponent:fileName] : nil;
  NSString *const destinationPath = destinationURL.path;
  if (destinationURL == nil || fileName == nil || destinationPath == nil) {
    return NO;
  }

  if (![fileManager fileExistsAtPath:destinationPath]) {
    NSError *copyError = nil;
    if (![fileManager copyItemAtURL:sourceURL toURL:destinationURL error:&copyError]) {
      // Surface the failure rather than silently doing nothing after the user asked to embed.
      NSLog(@"[Fonts] Failed to embed font from %@: %@", sourceURL, copyError);
      return NO;
    }
  }

  // Embed the freshly-copied file. `_setEmbedded:YES` would no-op it under a nil (all-embedded) set, so
  // apply directly, then register an Undo that un-embeds it.
  [self _applyEmbedded:YES forFontsFileURL:destinationURL fileName:fileName];

  NSUndoManager *const undoManager = _document.undoManager;
  [undoManager registerUndoWithTarget:self
                              handler:^(DEFontModel *model) {
                                [model _setEmbedded:NO forFontsFileURL:destinationURL];
                              }];
  [undoManager setActionName:NSLocalizedString(@"Embed Font", @"Undo action name for embedding a font")];
  return YES;
}

@end

NS_ASSUME_NONNULL_END
