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

#import <EditorRemodel/DEEditorFocus.h>

@class DEComposition;
@class DEPatchContainer;
@class DEPatchInstance;

typedef NS_ENUM(NSUInteger, DEPatchSelectionType) {
  DEPatchSelectionEmpty,
  DEPatchSelectionNormalPatches,
  DEPatchSelectionLayerPatches,
  DEPatchSelectionMixed,
  DEPatchSelectionComponents,
};

NS_ASSUME_NONNULL_BEGIN

@interface DEEditorFocus (Selection)

+ (DEPatchSelectionType)selectionTypeForPatchSelection:(NSArray<NSNumber *> *)selection
                                    inCurrentContainer:(DEPatchContainer *)currentContainer;

- (DEPatchSelectionType)selectionTypeInCurrentContainer:(DEPatchContainer *)currentContainer;

- (BOOL)selectionCanGroupLayersInCurrentContainer:(DEPatchContainer *)currentContainer;

- (BOOL)selectionCanCreateComponentInCurrentContainer:(DEPatchContainer *)currentContainer;

- (BOOL)selectionCanUngroupLayersInCurrentContainer:(DEPatchContainer *)currentContainer;

- (BOOL)selectionCanDetachComponentsInCurrentContainer:(DEPatchContainer *)currentContainer
                                    currentComposition:(DEComposition *)currentComposition;

/// Returns the first selected layer patch in the current container, or nil if no layers are selected
- (nullable DEPatchInstance *)firstSelectedLayerInCurrentContainer:(DEPatchContainer *)currentContainer;

@end

NS_ASSUME_NONNULL_END
