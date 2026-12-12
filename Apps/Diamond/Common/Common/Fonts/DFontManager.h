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

#import <Foundation/Foundation.h>

#import <Common/DPlatformDefines.h>
#import <Utils/DDefines.h>

NS_ASSUME_NONNULL_BEGIN

/**
 Registers a single prototype's embedded font files with CoreText so they resolve by PostScript name
 while the prototype is open, and unregisters them when this instance is deallocated.

 One instance per open prototype (intentionally NOT a singleton). CoreText font registration is
 process-global, so if two open prototypes embed fonts that share a PostScript name, both stay
 registered while both are open; callers that must disambiguate should resolve via the specific file
 URL (-fileURLForPostScriptName:) rather than by name.
 */
@interface DFontManager : NSObject

D_INIT_AND_NEW_UNAVAILABLE;

/// @param fontsDirectoryURL on-disk folder holding the prototype's embedded font files (typically
///        the `fonts/` subfolder of the document's resource cache directory). It need not exist yet.
- (instancetype)initWithFontsDirectoryURL:(NSURL *)fontsDirectoryURL NS_DESIGNATED_INITIALIZER;

/// Registers every supported font file currently present in the fonts directory. Safe to call
/// repeatedly: files already registered by this instance are skipped, newly-added ones are picked up.
- (void)registerEmbeddedFonts;

/// Registers a single font file (e.g. one just imported/embedded). Returns YES on success. Skips
/// files this instance has already registered.
- (BOOL)registerFontAtURL:(NSURL *)fontURL;

/// Unregisters all fonts this instance registered. Called automatically on dealloc.
- (void)unregisterEmbeddedFonts;

/// PostScript names provided by font files currently present in this document's fonts directory.
/// This is derived from the directory whenever queried and includes files not selected for embedding.
@property (nonatomic, readonly, copy) NSSet<NSString *> *embeddedPostScriptNames;

/// File URL in this document's fonts directory that provides @c postScriptName, or nil if none exists.
- (nullable NSURL *)fileURLForPostScriptName:(NSString *)postScriptName;

/// Fonts available to this document, derived whenever queried: installed fonts plus fonts physically
/// present in this document, excluding process-registered fonts belonging to other documents.
@property (nonatomic, readonly, copy) NSArray<DRFont *> *availableFonts;

@end

NS_ASSUME_NONNULL_END
