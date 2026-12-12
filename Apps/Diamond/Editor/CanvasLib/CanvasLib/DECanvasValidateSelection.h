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

#ifndef DE_DECanvasValidateSelection_h
#define DE_DECanvasValidateSelection_h

#pragma once

#import <Cocoa/Cocoa.h>
#import <Model/DEIdentifier.h>

@class DEPatchContainer;

/**
 Returns a list of valid selected layer ids based on the current Editor Focus.

 A layer id would be removed from the prospective selection when:
 - The layer or any of it's parents is locked.
 - The layer does not belong to the current layer hierarchy.

 @param currentContainer the root to look for layer hierarchy and if layers are locked or not.
 @param prospectiveSelection the list of prospective selected layers from Editor Focus.
 @param selectionAfterDuplicate There's a special case when the selection comes from duplicating the previous layer selection, only layers on the receiving parent that match selection should be valid.
 @param sharingParent Used only with selectionAfterDuplicate, this is the parent that the new selection is sharing.
 @return an Array with the valid layer identifiers on the selection.
 */

NSArray<NSNumber *> *validSelectedLayerIds(const DEPatchContainer *currentContainer,
                                           const NSArray<NSNumber *> *prospectiveSelection,
                                           const BOOL selectionAfterDuplicate,
                                           const DEIdentifier sharingParent);

#endif // DE_DECanvasValidateSelection_h
