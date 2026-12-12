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

#import <AppKit/AppKit.h>
#import <Utils/DDefines.h>

@class DEVariableFontAxis;
@class DFontManager;

NS_ASSUME_NONNULL_BEGIN

/// A modal font picker for the "Variable Font Selector" patch entry. Lists the
/// prototype's embedded fonts and the installed system fonts with a filter; on
/// selection it reads the font's variation axes and hands the picked font back to
/// its caller, which builds and inserts a local component whose output is that
/// font's value (see DEVariableFontComponentBuilder).
@interface DEVariableFontSelectorController : NSViewController

D_INIT_AND_NEW_UNAVAILABLE

- (instancetype)initWithEmbeddedFontManager:(nullable DFontManager *)fontManager;

/// Called with the picked font's display name, PostScript name, and variation
/// axes (empty for a static font) when the user confirms a font.
@property (nullable, nonatomic, copy) void (^onSelectFont)
  (NSString *displayName, NSString *postScriptName, NSArray<DEVariableFontAxis *> *axes);

@end

NS_ASSUME_NONNULL_END
