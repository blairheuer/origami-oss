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

#ifndef DE_DEGraphComponentLayoutQueries_h
#define DE_DEGraphComponentLayoutQueries_h

#include <vector>

#import <CoreGraphics/CoreGraphics.h>
#import <Foundation/Foundation.h>

#import <Model/DEIdentifier.h>
#import <Utils/DDefines.h>

@class DEPatchContainer;
@class DEPatchInstance;
@class DEPatchView;
@class DEPortModel;

/**
 * Temporary function to return an acceptable graph position to place a patch.
 * Rounds to deGrid in x and 2 * deGrid in y
 */
CGPoint roundPatchPosition(CGPoint position);

typedef NS_ENUM(NSUInteger, DEGraphComponentLayoutAlignment) {
  DEGraphComponentLayoutAlignmentLeft,
  DEGraphComponentLayoutAlignmentRight,
  DEGraphComponentLayoutAlignmentTop,
  DEGraphComponentLayoutAlignmentBottom,
};

/**
 * Given the size of a patch, round to fit cleanly into the grid coordinates.
 */
CGSize roundSizeToGrid(CGSize s, CGSize gridSize);

/**
 * Align the edges of some Patches to the left or right
 * @param patchIdentifiers a list of patches that you want to align
 * @param currentContainer the current container used to lookup subpatches
 * @param currentLayout a valid layout containing those patches
 * @param contentOrigin this will be used to offset the frames of the patches to account for this parameter
 * @param alignment which direction to align
 * @param commentsToContainedPatches identifier of comments to array of identifiers of patches contained in comment
 * @returns NSArray of DEPatches with updated patches to be aligned
 */
NSArray<DEPatchInstance *> *
alignPatches(NSArray<DEPatchView *> *patches,
             DEPatchContainer *currentContainer,
             CGPoint contentOrigin,
             DEGraphComponentLayoutAlignment alignment,
             NSDictionary<NSNumber *, NSArray<DEPatchView *> *> *commentsToContainedPatches);

DEPatchInstance *roundPositionAndGetUpdate(DEPatchInstance *patch, CGPoint position, CGPoint contentOrigin);

/**
 * Determine the size required for a patch component for the given patch model.
 * @returns CGSize for the component for the patch
 */
CGSize sizeForPatchModel(DEPatchInstance *patch);

/**
 * Points in editorData are stored as "contentPoints", which are smaller than
 * graph points because they haven't been multiplied by the graph size. This
 * multiplies them. It is similar to layoutCoordinator convertFromContentPoint,
 * but only does scale and doesn't do an offset.
 */
CGPoint scaleContentPointToGraph(CGPoint contentPoint);

/**
 * Points in editorData are stored as "contentPoints", which are smaller than
 * graph points because they haven't been multiplied by the graph size.
 * This scales down a graph point back to a content point.
 * It is similar to layoutCoordinator convertToContentPoint,
 * but only does scale and doesn't do an offset.
 */
CGPoint scaleGraphPointToContent(CGPoint graphPoint);

/**
 * Hit-test for a port within a layout.
 */

struct DEHitPortResult {
  DEPortModel *port = nil;
  DEPatchInstance *parent = nil;
  BOOL isInput = NO;
};
#endif // DE_DEGraphComponentLayoutQueries_h
