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

#import "DEEditorFocus+Selection.h"

#import <DEReportObjC/DEReportObjC.h>
#import <EditorLib/DEPatchLibrary.h>
#import <Model/DEComposition.h>
#import <Model/DELayer+Utils.h>
#import <Model/DELayerHierarchy.h>
#import <Model/DEPatchContainer+Selection.h>
#import <Model/DEPatchModel.h>
#import <Model/DEPatchModel+Classifications.h>
#import <Model/DEPatchModel+Search.h>
#import <Model/NSNumber+DEIdentifier.h>
#import <Utils/NSArray+DAdditions.h>

NS_ASSUME_NONNULL_BEGIN

@implementation DEEditorFocus (Selection)

- (BOOL)selectionCanGroupLayersInCurrentContainer:(DEPatchContainer *)currentContainer
{
  return [self selectionTypeInCurrentContainer:currentContainer] == DEPatchSelectionLayerPatches;
}

- (BOOL)selectionCanCreateComponentInCurrentContainer:(DEPatchContainer *)currentContainer
{
  // find if any of the selected patchs are a virtual sublayer
  BOOL isVirtualSublayer = NO;
  for (NSNumber *patch in self.selectedPatches) {
    const DEIdentifier selectedPatchID = patch.deIdentifierValue;
    DEPatchInstance *patchInstance = [currentContainer findPatchWithIdentifier:selectedPatchID];
    if ([patchInstance isVirtualLayer]) {
      isVirtualSublayer = YES;
      break;
    }
  }
  return (self.selectedPatches.count > 0) && (!isVirtualSublayer) &&
    ([currentContainer getAllPatchesToGroupFromSelectedIdentifiers:[NSSet setWithArray:self.selectedPatches]
                                                        groupLayer:nil
                                                        portValues:[DIdentifierDictionary new]]
       .count > 0);
}

- (DEPatchSelectionType)selectionTypeInCurrentContainer:(DEPatchContainer *)currentContainer
{
  return [self.class selectionTypeForPatchSelection:self.selectedPatches inCurrentContainer:currentContainer];
}

+ (DEPatchSelectionType)selectionTypeForPatchSelection:(NSArray<NSNumber *> *)selection
                                    inCurrentContainer:(DEPatchContainer *)currentContainer
{
  NSUInteger selectionCount = selection.count;
  if (selectionCount == 0) {
    return DEPatchSelectionEmpty;
  }

  __block NSUInteger normalCount = 0;
  __block NSUInteger layerCount = 0;

  for (DEPatchInstance *patch in currentContainer.patchGraph.patches) {
    if (![selection containsObject:@(patch.identifier)]) {
      continue;
    }

    switch (patch.type) {
      case DEPatchTypeNormal:
        normalCount++;
        break;
      case DEPatchTypeLayer:
        layerCount++;
        break;
      default:
        DE_SWITCH_UNEXPECTED_VALUE_REPORT(DEPatchType, patch.type);
        break;
    }
  }

  if (normalCount == selectionCount) {
    return DEPatchSelectionNormalPatches;
  } else if (layerCount == selectionCount) {
    return DEPatchSelectionLayerPatches;
  } else if (normalCount + layerCount == 0) {
    return DEPatchSelectionComponents;
  } else {
    return DEPatchSelectionMixed;
  }
}

- (BOOL)selectionCanDetachComponentsInCurrentContainer:(DEPatchContainer *)currentContainer
                                    currentComposition:(DEComposition *)currentComposition
{
  // Precondition
  DEPatchSelectionType selectionType = [self selectionTypeInCurrentContainer:currentContainer];
  if (selectionType != DEPatchSelectionNormalPatches && selectionType != DEPatchSelectionLayerPatches) {
    return NO;
  }

  // Technically, we can expand multiple normal patch groups at once, but they would all be on top of
  // each other, so until we reposition them sensically, let's just not allow it.
  if (self.selectedPatches.count > 1) {
    return NO;
  }

  // We can detach if this is a document component.
  const DEIdentifier selectedPatchID = self.selectedPatches.firstObject.deIdentifierValue;
  DEPatchInstance *patchInstance = [currentContainer findPatchWithIdentifier:selectedPatchID];
  // if patchInstance is a virtualSublayer, cannot detach components
  if ([patchInstance isVirtualLayer]) {
    return NO;
  }
  return [currentComposition hasDocumentComponentWithPrototype:patchInstance.prototype];
}

- (BOOL)selectionCanUngroupLayersInCurrentContainer:(DEPatchContainer *)currentContainer
{
  // Precondition
  DEPatchSelectionType selectionType = [self selectionTypeInCurrentContainer:currentContainer];
  if (selectionType != DEPatchSelectionLayerPatches) {
    return NO;
  }

  // Make sure that every layer in the selection is ungroupable.
  for (NSNumber *layerID in self.selectedPatches) {
    DEPatchInstance *layer = [currentContainer findPatchWithIdentifier:layerID.deIdentifierValue];

    if (!layer) {
      return NO;
    }

    // Every selected layer must be a group or component.
    // Use isReusableComponentContainer so Perspective Group and Reflective containers can also be ungrouped,
    // mirroring canContainChildLayers logic in canvas controller.
    if (!layer.isReusableComponentContainer) {
      return NO;
    }

    // Every selected layer must not have masked layers, since we do not handle them properly.
    DELayer *layerHierarchy = [currentContainer.layerHierarchy find:layerID.deIdentifierValue];
    if (layerHierarchy.maskedLayers.count > 0) {
      return NO;
    }

    // Every selected layer must contain sublayers.
    if (layerHierarchy.sublayers.count == 0) {
      return NO;
    }
  }

  // If we did not already return NO above, then we can ungroup these layers
  return YES;
}

- (nullable DEPatchInstance *)firstSelectedLayerInCurrentContainer:(DEPatchContainer *)currentContainer
{
  const auto selectionType = [self selectionTypeInCurrentContainer:currentContainer];
  if (selectionType == DEPatchSelectionLayerPatches || selectionType == DEPatchSelectionMixed) {
    // Find the first layer patch in the container from the selection
    NSArray<DEPatchInstance *> *const patches = [currentContainer findPatchesWithIdentifiers:self.selectedPatches];
    return [patches de_firstObjectPassingTest:^BOOL(DEPatchInstance *_Nonnull patch, NSUInteger idx, BOOL *stop) {
      return patch.type == DEPatchTypeLayer;
    }];
  }
  return nil;
}

@end

NS_ASSUME_NONNULL_END
