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

#import <CoreGraphics/CoreGraphics.h>
#import <Foundation/Foundation.h>

NS_ASSUME_NONNULL_BEGIN

/**
 Writes `<prototype>.png` (the patch node alone, freshly inserted, at 4x) and
 `<prototype>.json` (each visible port row's rect and each hover control's rect
 in PNG pixels) for each prototype into outputURL. A patch with a port count
 handle or a type caret also gets `<prototype>@hover.png`, the same canvas
 hovered. Returns a process exit code.
 */
int DEExportPatchImages(NSArray<NSString *> *prototypes, NSURL *outputURL, BOOL darkAppearance);

/// Every prototype the patch library can insert, except layers.
NSArray<NSString *> *DEAllExportablePatchPrototypes(void);

NS_ASSUME_NONNULL_END
