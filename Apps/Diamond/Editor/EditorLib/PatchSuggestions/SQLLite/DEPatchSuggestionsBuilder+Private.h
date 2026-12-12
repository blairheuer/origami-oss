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

@class DEPatchLibrary;
@class DEPatchSuggestionModel;

@interface DEPatchSuggestionsBuilder (Private)

/**
 * Loads an array of default patches
 *
 * This loads the Interaction, Switch, Animation and Transition patches (hereafter referred to as the ISAT patches) as a fallback, if no other suggested patches could be loaded.
 *
 * Also, these patches should be used if no patches/ports are currently selected
 *
 * @return an array of patch suggestion models
 */
- (NSArray<DEPatchSuggestionModel *> *)loadDefaultPatchSuggestionsUsingLibrary:(DEPatchLibrary *)library;

@end
