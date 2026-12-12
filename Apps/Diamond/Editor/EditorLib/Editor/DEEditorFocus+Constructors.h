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

@interface DEEditorFocus (Constructors)

+ (instancetype)graph;
+ (instancetype)graphPatch:(DEIdentifier)patch;
+ (instancetype)graphPatches:(NSArray<NSNumber *> *)patches;
+ (instancetype)graphPatchTitle:(DEIdentifier)patch;
+ (instancetype)graphPort:(DEIdentifier)port onPatch:(DEIdentifier)patch isInput:(BOOL)isInput;
+ (instancetype)graphPortValue:(DEIdentifier)port onPatch:(DEIdentifier)patch;
+ (instancetype)graphSubportValue:(NSUInteger)subport port:(DEIdentifier)port onPatch:(DEIdentifier)patch;
+ (instancetype)graphSearch;

+ (instancetype)layers;
// We also associate the patch with a state focus so we can show it in the inspector in certain contexts.
+ (instancetype)canvasState:(DEIdentifier)state patchID:(DEIdentifier)patchID;
+ (instancetype)canvasStateTitle:(DEIdentifier)state patchID:(DEIdentifier)patchID context:(_Nullable id)context;

+ (instancetype)layerPatch:(DEIdentifier)patch;
+ (instancetype)layerPatches:(NSArray<NSNumber *> *)patches;
+ (instancetype)layerPatchTitle:(DEIdentifier)patch context:(id)context;
+ (instancetype)layerPortValue:(DEIdentifier)port onPatch:(DEIdentifier)patch;
+ (instancetype)layerSubportValue:(NSUInteger)subport port:(DEIdentifier)port onPatch:(DEIdentifier)patch;
+ (instancetype)textSelection:(NSRange)selectionRange onPatch:(DEIdentifier)patch;
+ (instancetype)layerSearchWithSelectedLayerPatch:(DEIdentifier)patch;

+ (instancetype)viewer;

@end

NS_ASSUME_NONNULL_END
