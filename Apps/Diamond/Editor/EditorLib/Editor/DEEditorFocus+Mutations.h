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

NS_ASSUME_NONNULL_BEGIN

@interface DEEditorFocus (Mutations)

// This will keep the same responder but update what patches/layers are selected
- (instancetype)focusWithSelectedPatches:(NSArray<NSNumber *> *)patches;
- (instancetype)focusByAddingPatches:(NSArray<NSNumber *> *)patches;

/*
 This returns the same responder (graph, layers, viewer, variables, etc) but with
 nothing else selected. This is good for getting an empty selection if this one
 is invalid for unknown reasons.
 */
- (instancetype)emptySelectionWithSameResponder;

@end

NS_ASSUME_NONNULL_END
