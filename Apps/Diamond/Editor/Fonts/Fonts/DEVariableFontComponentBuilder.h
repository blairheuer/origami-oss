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

@class DEComponentAndValues;
@class DEPatchLibrary;
@class DEVariableFontAxis;

NS_ASSUME_NONNULL_BEGIN

/// Builds a hidden local component whose output is a font value for the selected
/// font: a `{"name": …, <axisTag>: …}` Map assembled by an internal chain of
/// `builtin.structure.setObjectForKey` patches.
///
/// The component exposes:
/// - one hidden `UNSTRUCTURED(Font)` input port carrying the PostScript name (the
///   value the embedded-font scanner reads),
/// - one `FLOAT` input port per variation axis (labelled with the axis display
///   name, its `DETypeInfo` carrying the axis min/max and its default value), and
/// - one `UNSTRUCTURED(Font)` output port for the resulting Map.
///
/// It is tagged `hidden` so it stays out of the Patch Picker.
@interface DEVariableFontComponentBuilder : NSObject

D_INIT_AND_NEW_UNAVAILABLE

+ (nullable DEComponentAndValues *)componentAndValuesForFontDisplayName:(NSString *)displayName
                                                         postScriptName:(NSString *)postScriptName
                                                                   axes:(NSArray<DEVariableFontAxis *> *)axes
                                                           patchLibrary:(DEPatchLibrary *)patchLibrary;

@end

NS_ASSUME_NONNULL_END
