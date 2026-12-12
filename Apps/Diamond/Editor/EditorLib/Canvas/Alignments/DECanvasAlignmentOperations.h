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

#ifndef DE_DECanvasAlignmentOperations_h
#define DE_DECanvasAlignmentOperations_h

#import <vector>

#import <EditorLib/DECanvasLayerModel.h>
#import <Model/DEIdentifier.h>
#import <Model/DEValueType.h>
#import <Utils/DDefines.h>

@class DERendererInspector;

// We define a custom type here so that operations can sort layers before arranging if needed.
// This contains the original rect as a const and the aligned rect, allowing us to map the difference before/after aligning
struct DECanvasAlignmentRectInfo {
  DECanvasAlignmentRectInfo(DECanvasLayerModel *model, CGRect rect, DEFloatVec3 position, CGFloat deviceScale = 1.0)
    : alignedRect(rect)
    , model(model)
    , originalRect(rect)
    , originalPosition(position)
    , deviceScale_(deviceScale)
  {
  }

  // Helper function to get the new position after alignment
  DEFloatVec3 alignedPosition() const;

  DECanvasLayerModel *getModel() const
  {
    return model;
  }

  // This member can be mutated during alignment
  CGRect alignedRect;

private:
  DECanvasLayerModel *model;
  CGRect originalRect;
  DEFloatVec3 originalPosition;
  CGFloat deviceScale_;
};

typedef NS_ENUM(NSUInteger, DECanvasAlignmentOperation) {
  DECanvasAlignmentOperationLeft,
  DECanvasAlignmentOperationCenter,
  DECanvasAlignmentOperationRight,
  DECanvasAlignmentOperationTop,
  DECanvasAlignmentOperationMiddle,
  DECanvasAlignmentOperationBottom,
  DECanvasAlignmentOperationDistributeHorizontally,
  DECanvasAlignmentOperationDistributeVertically,
};

/**
 Performs an alignment on an array of layers.

 @param layers an array of layers to be aligned.
 @param rendererInspector to query the position and size of the passed layers.
 @param currentContainer the current container to find the parent of the selected layer.
 @param operation defines what type of alignment is going to be applied (left, center, top, etc)
 @param deviceScale to round the return values based on the screen scale.
 @param transformFromContent (optional) if we need to apply certain transformation to the layers.
 @return An array of aligned rects that can be re-applied to layers
 */
std::vector<DECanvasAlignmentRectInfo>
DECanvasAlignLayers(NSArray<DECanvasLayerModel *> *layers,
                    DERendererInspector *rendererInspector,
                    DEPatchContainer *currentContainer,
                    DECanvasAlignmentOperation operation,
                    CGFloat deviceScale,
                    CGAffineTransform transformFromContent = CGAffineTransformIdentity);

#endif // DE_DECanvasAlignmentOperations_h
