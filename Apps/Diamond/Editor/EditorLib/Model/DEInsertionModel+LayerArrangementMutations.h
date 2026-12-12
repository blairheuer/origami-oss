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

#import <EditorModel/DEInsertionModel.h>
#import <Model/DELayerArrangeOperation.h>

@class DELayer;
@class DELayerHierarchy;

@interface DEInsertionModel (LayerArrangementMutations)

/** Creates an insertion model which mutates layers with the specified operation
 *  such as bringing layers to front or sending layers to back
 */
- (DEInsertionModel *)arrangeLayers:(NSArray<NSNumber *> *)patchIDs operation:(DELayerArrangeOperation)operation;

/**
 * The layer above this layer will be masked to this layer, if possible. Returns nil on failure.
 */
- (DEInsertionModel *)createLayerMaskWithLayerId:(DEIdentifier)layerID;

// Turns a layer into a mask and masks given layers to it.
- (DEInsertionModel *)maskLayerID:(DEIdentifier)maskLayerID withMaskedLayerIDs:(NSArray *)maskedLayerIds;

- (DEInsertionModel *)unsetAsMaskWithLayerId:(DEIdentifier)maskLayerID;

/**
 * The layer will be added to a run of layers being masked that are adjacent
 */
- (DEInsertionModel *)addToAdjacentMaskWithLayerId:(DEIdentifier)newlyMaskedLayer;

- (DEInsertionModel *)removeFromMaskedLayers:(DEIdentifier)currentlyMaskedLayer;

DELayer *findLayerOffsetFromLayer(DELayerHierarchy *lh, DEIdentifier layerId, NSInteger offset, DELayer **outLayer);

@end
