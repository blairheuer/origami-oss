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

#ifndef DE_DECanvasSelectionModel_h
#define DE_DECanvasSelectionModel_h

#import <Cocoa/Cocoa.h>
#import <Model/DEIdentifier.h>

typedef NS_ENUM(NSUInteger, DECanvasDragSelectionMode) {
  /* The selection should reset and add everything */
  DECanvasDragSelectionModeDefault,

  /*
     Usually occurs when CMD is pressed
     The selection should not add anything and only remove already selected items*/
  DECanvasDragSelectionModeSubtract,

  /*
     Usually occurs when SHIFT is pressed
     The selection should toggle the selection, adding new items and removing existing items*/
  DECanvasDragSelectionModeToggle,
};

@interface DECanvasSelectionModel : NSObject

@property (nonatomic, readonly) BOOL shouldPopSelectionParent;

@property (nonatomic, readonly) BOOL shouldSelectContainer;

@property (nonatomic, readonly) BOOL ableToStartDragSelecting;

@property (nonatomic, readonly) BOOL ableToStartMovingSelectedLayers;

@property (nonatomic, readonly) DECanvasDragSelectionMode dragSelectionMode;

@property (nonatomic, readonly) DEIdentifier layerModelToPromoteToParentSelection;

@property (nonatomic, readonly, copy) NSArray *layersToFocus;

@property (nonatomic, readonly) DEIdentifier stateToFocus;

+ (instancetype)newWithShouldPopSelectionParent:(BOOL)shouldPopSelectionParent
                          shouldSelectContainer:(BOOL)shouldSelectContainer
                       ableToStartDragSelecting:(BOOL)ableToStartDragSelecting
                ableToStartMovingSelectedLayers:(BOOL)ableToStartMovingSelectedLayers
                              dragSelectionMode:(DECanvasDragSelectionMode)dragSelectionMode
           layerModelToPromoteToParentSelection:(DEIdentifier)layerModelToPromoteToParentSelection
                                  layersToFocus:(NSArray *)layersToFocus
                                   stateToFocus:(DEIdentifier)stateToFocus;

@end

#endif // DE_DECanvasSelectionModel_h
