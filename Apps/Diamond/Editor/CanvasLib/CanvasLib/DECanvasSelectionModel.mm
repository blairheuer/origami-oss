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

#import "DECanvasSelectionModel.h"

@implementation DECanvasSelectionModel

+ (instancetype)newWithShouldPopSelectionParent:(BOOL)shouldPopSelectionParent
                          shouldSelectContainer:(BOOL)shouldSelectContainer
                       ableToStartDragSelecting:(BOOL)ableToStartDragSelecting
                ableToStartMovingSelectedLayers:(BOOL)ableToStartMovingSelectedLayers
                              dragSelectionMode:(DECanvasDragSelectionMode)dragSelectionMode
           layerModelToPromoteToParentSelection:(DEIdentifier)layerModelToPromoteToParentSelection
                                  layersToFocus:(NSArray *)layersToFocus
                                   stateToFocus:(DEIdentifier)stateToFocus
{
  DECanvasSelectionModel *model = [[self alloc] init];
  if (!model) {
    return nil;
  }

  model->_shouldPopSelectionParent = shouldPopSelectionParent;
  model->_shouldSelectContainer = shouldSelectContainer;
  model->_ableToStartDragSelecting = ableToStartDragSelecting;
  model->_ableToStartMovingSelectedLayers = ableToStartMovingSelectedLayers;
  model->_dragSelectionMode = dragSelectionMode;
  model->_layerModelToPromoteToParentSelection = layerModelToPromoteToParentSelection;
  model->_layersToFocus = [layersToFocus copy];
  model->_stateToFocus = stateToFocus;

  return model;
}

@end
