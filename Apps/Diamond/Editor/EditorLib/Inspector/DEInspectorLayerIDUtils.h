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

#import <vector>

#import <AppKit/AppKit.h>
#import <EditorLib/DEDropdownMenu.h>
#import <EditorLib/DEModelController.h>
#import <Model/DEIdentifier.h>

@class DEComposition;
@class DEPatchContainer;

NSString *const kInvalidLayerItemTitle = @"Invalid Layer";

DEDropdownMenu
menuItemsForLayersOfContainer(const std::optional<DEIdentifier> selectedLayerID, // Use -1 for a "mixed" selection
                              const DEPatchContainer *const patchContainer,
                              const DEComposition *const composition,
                              id target,
                              SEL selector);

/// Returns the name for the layerID. First checks the patchContainer and falls back to
/// checking in composition, if provided in cases where the identifier could be from outside
/// the current patch container.
NSString *nameForLayerMenuItem(const DEIdentifier layerID,
                               const DEPatchContainer *const patchContainer,
                               const DEComposition *const composition = nullptr);
