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

/*
 * This category is an attempt to use a pseudo-protected methods in Objective-C
 * this methods are going to be implemented in the Base Class, but should only been accessible from it's derived classes
 *
 */

@interface DELayerEditorSurfaceController (DELayerContextMenu)

- (void)contextMenuGroupLayer:(DEPatchModel *)layer fitToContainer:(BOOL)fitToContainer;
- (void)contextMenuUngroupLayer:(DEPatchModel *)layer;
- (BOOL)contextMenuUngroupAvailableForLayer:(DEPatchModel *)layer;
- (void)contextMenuEnterComponent:(DEPatchModel *)layer;
- (void)contextMenuNewComponent:(DEPatchModel *)layer;
- (void)contextMenuExportAsImage:(DEPatchModel *)patch;

- (BOOL)contextMenuCanAddComponentToLibrary:(DEPatchModel *)layer;
- (NSString *)contextMenuTitleForAddComponentToLibrary;
- (void)contextMenuAddComponentToLibrary:(DEPatchModel *)layer;
- (void)contextMenuUnlinkComponentFromLibrary:(DEPatchInstance *)layer;
- (void)contextMenuRelinkComponentFromLibrary:(DEPatchModel *)layer;
- (BOOL)contextIsLayerMasked:(DEPatchModel *)layer;
- (BOOL)contextIsLayerAlreadyMask:(DEPatchModel *)layer;
- (BOOL)contextCanCreateLayerMask:(DEPatchModel *)layer;
- (BOOL)contextCanAddToLayerMask:(DEPatchModel *)layer;
- (void)contextMenuUseLayerAsMask:(DEPatchModel *)layer;
- (void)contextMenuAddLayerToMask:(DEPatchModel *)layer;

@end
