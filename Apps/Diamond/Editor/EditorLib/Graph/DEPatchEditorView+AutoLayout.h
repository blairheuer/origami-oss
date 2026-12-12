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

#ifndef DE_DEPatchEditorView_AutoLayout_h
#define DE_DEPatchEditorView_AutoLayout_h

#import <EditorUtils/DEPatchLayoutCoordinator.h>

#import "DEPatchEditorView.h"

@class DEInsertionModel;

@interface DEPatchEditorView (AutoLayout) <DEPatchLayoutCoordinator>

// runs autolayout and inserts the resulting insertionModel
- (void)autoLayoutPatches:(NSArray<NSNumber *> *)selection;

// runs autolayout and returns the insertionModel to be inserted later
- (nullable DEInsertionModel *)insertionModelForAutoLayout:(DEInsertionModel *)insertionModel
                                                 selection:(NSArray<NSNumber *> *)selection;

- (void)moveOverlappingPatchesAfterPatch:(DEIdentifier)currentPatchID;
- (void)moveOverlappingPatchesBeforePatch:(DEIdentifier)currentPatchID;

@end
#endif // DE_DEPatchEditorView_AutoLayout_h
