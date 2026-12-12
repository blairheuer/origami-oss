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

#import <Utils/DDefines.h>

@class DEDocument;

NS_ASSUME_NONNULL_BEGIN

/// Whether a font the prototype uses is embedded, and if not, why.
typedef NS_ENUM(NSInteger, DEFontState) {
  /// Present in the prototype's `fonts/` folder — checkbox ON.
  DEFontStateEmbedded,
  /// Used in the prototype, installed on this computer, embeddable, but not embedded — checkbox OFF.
  DEFontStateAvailable,
  /// Used in the prototype but neither embedded nor installed here — error icon, no checkbox.
  DEFontStateMissing,
  /// Used in the prototype but its file format can't be embedded — warning icon, no checkbox.
  DEFontStateNotEmbeddable,
  /// A system font that ships on every Apple device, so it never needs embedding — gear icon, no checkbox.
  DEFontStateSystem,
};

/// One row in the Fonts drawer: an embedded font file, a used-but-not-embedded font, or a used font
/// that is missing / can't be embedded.
@interface DEFontModelEntry : NSObject
D_INIT_AND_NEW_UNAVAILABLE
/// Family name plus any non-variable face traits needed to distinguish the backing file.
@property (nonatomic, readonly, copy) NSString *displayName;
@property (nonatomic, readonly) DEFontState state;
/// Backing file: the `fonts/` copy for embedded/available-in-folder fonts, the installed source file
/// for a scanned installed font, or nil for a missing font.
@property (nullable, nonatomic, readonly, copy) NSURL *fileURL;
@end

@protocol DEFontModelObserver <NSObject>
- (void)fontModelDidChange;
@end

/// Per-document, in-memory model of a prototype's fonts (one entry per font file).
///
/// It combines the fonts embedded in the prototype's `fonts/` folder with the results of a scan for
/// fonts used in the composition. Toggling `embedded` is reversible during the session: embedding a
/// used installed font copies it into `fonts/`; un-embedding keeps the file so re-checking restores
/// it. The set of files written to the bundle on save is kept in sync via
/// `document.fontFileNamesToEmbed`, and changes participate in Undo/Redo.
@interface DEFontModel : NSObject

D_INIT_AND_NEW_UNAVAILABLE

- (instancetype)initWithDocument:(DEDocument *)document NS_DESIGNATED_INITIALIZER;

@property (nonatomic, weak) id<DEFontModelObserver> observer;

@property (nonatomic, readonly, copy) NSArray<DEFontModelEntry *> *entries;

/// Toggles whether the entry's font is embedded in the prototype.
- (void)setEmbedded:(BOOL)embedded forEntry:(DEFontModelEntry *)entry;

/// Merges the set of font names found by a scan into the list (as available / missing /
/// non-embeddable rows for the ones that aren't already embedded).
- (void)mergeUsedFontNames:(NSSet<NSString *> *)usedFontNames;

/// Imports an external font file: copies it into the prototype's `fonts/` folder, registers it, and
/// adds it as an embedded (checked) row. Returns NO and sets `error` if the file's format can't be
/// embedded or the copy fails.
- (BOOL)importFontFromURL:(NSURL *)fontURL error:(NSError **)error;

@end

NS_ASSUME_NONNULL_END
