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

#import "DEGraphComponentLayoutQueries.h"

#import <DEReportObjC/DEReportObjC.h>
#import <EditorLib/DEPatchViewLayout.h>
#import <EditorRemodel/DEEditorFocus.h>
#import <GraphLib/DEPatchView.h>
#import <Model/DECommonPatches.h>
#import <Model/DEPatchEditorData.h>
#import <Model/DEPatchModel.h>
#import <Model/DEPatchModel+Classifications.h>
#import <Model/DEPatchModel+Mutations.h>
#import <Model/DEPatchModel+Search.h>

CGPoint roundPatchPosition(CGPoint position)
{
  CGFloat x = round(position.x);
  CGFloat y = round(position.y);

  return CGPointMake(x, y);
}

CGSize roundSizeToGrid(CGSize s, CGSize gridSize)
{
  return {ceil(s.width / gridSize.width) * gridSize.width, ceil(s.height / gridSize.height) * gridSize.height};
}

// TODO: use patch view layouts
NSArray<DEPatchInstance *> *alignPatches(NSArray<DEPatchView *> *patchViews,
                                         DEPatchContainer *currentContainer,
                                         CGPoint contentOrigin,
                                         DEGraphComponentLayoutAlignment alignment,
                                         NSDictionary<NSNumber *, NSArray<DEPatchView *> *> *commentsToContainedPatches)
{
  // Left align = Find the smallest x position and update all patches to have that x position.
  // Right align = Find the largest (x + width) and update all patches (x + width) to be that.
  // Top align = Find the smallest y position and update all patches to have that y position.
  // Bottom align = Find the largest (y + height) and update all patches (y + height) to be that.

  // Find the min/max X or Y for all of the selected patches, in content space.
  CGFloat x = 0;
  CGFloat y = 0;
  switch (alignment) {
    case DEGraphComponentLayoutAlignmentLeft:
      x = HUGE_VALF;
      break;
    case DEGraphComponentLayoutAlignmentRight:
      x = -HUGE_VALF;
      break;
    case DEGraphComponentLayoutAlignmentTop:
      y = HUGE_VALF;
      break;
    case DEGraphComponentLayoutAlignmentBottom:
      y = -HUGE_VALF;
      break;
    default:
      DE_SWITCH_UNEXPECTED_VALUE_REPORT(DEGraphComponentLayoutAlignment, alignment);
      break;
  }

  // First find the alignment position.
  for (DEPatchView *patchView in patchViews) {
    CGRect frame = patchView.frame;
    switch (alignment) {
      case DEGraphComponentLayoutAlignmentLeft:
        x = std::min(x, CGRectGetMinX(frame));
        break;
      case DEGraphComponentLayoutAlignmentRight:
        x = std::max(x, CGRectGetMaxX(frame));
        break;
      case DEGraphComponentLayoutAlignmentTop:
        y = std::min(y, CGRectGetMinY(frame));
        break;
      case DEGraphComponentLayoutAlignmentBottom:
        y = std::max(y, CGRectGetMaxY(frame));
        break;
      default:
        DE_SWITCH_UNEXPECTED_VALUE_REPORT(DEGraphComponentLayoutAlignment, alignment);
        break;
    }
  }

  // Then align all the patches to that point
  NSMutableArray<DEPatchInstance *> *updates = [NSMutableArray array];
  for (DEPatchView *patchView in patchViews) {
    BOOL isCommentPatch = commentsToContainedPatches[@(patchView.patchID)] != nil;
    DEPatchInstance *patch = patchView.patch;
    CGRect frame = patchView.frame;
    CGPoint position = frame.origin;

    switch (alignment) {
      case DEGraphComponentLayoutAlignmentLeft:
        if (isCommentPatch) {
          CGFloat deltaX = x - position.x;
          for (DEPatchView *containedPatch in commentsToContainedPatches[@(patchView.patchID)]) {
            CGPoint containedPatchPosition = containedPatch.frame.origin;
            containedPatchPosition.x += deltaX;
            if (DEPatchInstance *update =
                  roundPositionAndGetUpdate(containedPatch.patch, containedPatchPosition, contentOrigin)) {
              [updates addObject:update];
            }
          }
        }
        position.x = x;
        break;
      case DEGraphComponentLayoutAlignmentRight:
        if (isCommentPatch) {
          CGFloat deltaX = x - frame.size.width - position.x;
          for (DEPatchView *containedPatch in commentsToContainedPatches[@(patchView.patchID)]) {
            CGPoint containedPatchPosition = containedPatch.frame.origin;
            containedPatchPosition.x += deltaX;
            if (DEPatchInstance *update =
                  roundPositionAndGetUpdate(containedPatch.patch, containedPatchPosition, contentOrigin)) {
              [updates addObject:update];
            }
          }
        }
        position.x = x - frame.size.width;
        break;
      case DEGraphComponentLayoutAlignmentTop:
        if (isCommentPatch) {
          CGFloat deltaY = y - position.y;
          for (DEPatchView *containedPatch in commentsToContainedPatches[@(patchView.patchID)]) {
            CGPoint containedPatchPosition = containedPatch.frame.origin;
            containedPatchPosition.y += deltaY;
            if (DEPatchInstance *update =
                  roundPositionAndGetUpdate(containedPatch.patch, containedPatchPosition, contentOrigin)) {
              [updates addObject:update];
            }
          }
        }
        position.y = y;
        break;
      case DEGraphComponentLayoutAlignmentBottom:
        if (isCommentPatch) {
          CGFloat deltaY = y - frame.size.height - position.y;
          for (DEPatchView *containedPatch in commentsToContainedPatches[@(patchView.patchID)]) {
            CGPoint containedPatchPosition = containedPatch.frame.origin;
            containedPatchPosition.y += deltaY;
            if (DEPatchInstance *update =
                  roundPositionAndGetUpdate(containedPatch.patch, containedPatchPosition, contentOrigin)) {
              [updates addObject:update];
            }
          }
        }
        position.y = y - frame.size.height;
        break;
      default:
        DE_SWITCH_UNEXPECTED_VALUE_REPORT(DEGraphComponentLayoutAlignment, alignment);
        break;
    }

    // Convert to abstract coordinates
    if (DEPatchInstance *update = roundPositionAndGetUpdate(patch, position, contentOrigin)) {
      [updates addObject:update];
    }
  }

  return updates;
}

DEPatchInstance *roundPositionAndGetUpdate(DEPatchInstance *patch, CGPoint position, CGPoint contentOrigin)
{
  position.x += contentOrigin.x;
  position.y += contentOrigin.y;
  position.x /= DEGraphGrid.width;
  position.y /= DEGraphGrid.height;
  CGPoint roundedPosition = roundPatchPosition(position);

  // Look up model from current container rather than getting it off the component as memoization doesn't care about position
  // and the components model may be stale.
  if (!CGPointEqualToPoint(roundedPosition, patch.editorData.position)) {
    DEPatchInstance *update = [patch modelWithPosition:roundedPosition];
    return update;
  } else {
    return nil;
  }
}

CGSize sizeForPatchModel(DEPatchInstance *patch)
{
  DEPatchViewLayout *layout = [[DEPatchViewLayout alloc] initWithPatch:patch
                                                                origin:NSZeroPoint
                                                                  size:CGSizeZero
                                                                 title:nil
                                                              subtitle:nil
                                                              typeName:nil
                                                         prototypeName:nil
                                                        layoutDelegate:nil];
  return layout.frame.size;
}

CGPoint scaleContentPointToGraph(CGPoint contentPoint)
{
  return CGPointMake(contentPoint.x * DEGraphGrid.width, contentPoint.y * DEGraphGrid.height);
}

CGPoint scaleGraphPointToContent(CGPoint graphPoint)
{
  return CGPointMake(graphPoint.x / DEGraphGrid.width, graphPoint.y / DEGraphGrid.height);
}
