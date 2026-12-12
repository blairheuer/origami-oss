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

#ifndef DE_DECanvasSelection_h
#define DE_DECanvasSelection_h

#import <Cocoa/Cocoa.h>
#import <Model/DEIdentifier.h>

@class DECanvasSelectionModel;
@class DELayer;
@class DEPatchIndexPathModel;
@class DEPatchContainer;

typedef NS_ENUM(NSUInteger, DECanvasSelectionState) {
  DECanvasSelectionStateMouseDown,
  DECanvasSelectionStateMouseDragged,
  DECanvasSelectionStateDragSelectionUpdated,
  DECanvasSelectionStateMouseClicked,
  DECanvasSelectionStateKeyboardPopSelection,
  DECanvasSelectionStateKeyboardPushSelection,
};

NS_ASSUME_NONNULL_BEGIN

@interface DECanvasSelection : NSObject

+ (instancetype)newWithSelectionState:(DEIdentifier)selectionState
                          activeState:(DEIdentifier)activeState
                        modifierFlags:(NSEventModifierFlags)modifierFlags
                     currentSelection:(nullable NSArray<NSNumber *> *)currentSelection
               currentSelectionParent:(DEIdentifier)currentSelectionParent
                     currentContainer:(DEPatchContainer *)currentContainer;

/**
 finds the parent that should be used for the current hit test.
 This is calculated based on whether we should deep select or not

 @return The parent that should be used for the current hit test.
 */
- (DEIdentifier)hitTestParentForSelection;

/**
 Calculates a selection model that should be performed to ensure consistent selection state

 @param state selection state
 @param selectionComesFromRoot if hitTestResults come from root we shall find the lowest common ancestor with the current selecion.
 @param hitTestResultsArray is an array of array of hit results optional and if passed will affect the output selection model
 @return selection model
 */
- (DECanvasSelectionModel *)selectionModelForState:(DECanvasSelectionState)state
                            selectionComesFromRoot:(BOOL)selectionComesFromRoot
                               hitTestResultsArray:
                                 (nullable NSArray<NSArray<DEPatchIndexPathModel *> *> *)hitTestResultsArray;

/**
 Calculates a selection model for Keyboard events.

 @param state selection state
 @param selectedLayer the layer to be selected according to the keyboard command
 @return selection model.
 */
- (DECanvasSelectionModel *)selectionModelForState:(DECanvasSelectionState)state
                                     selectedLayer:(nullable DELayer *)selectedLayer;

/// Note that you can update this after it is applied so that we can check when it is changing.
@property (nonatomic, readwrite, assign) DEIdentifier activeState;

@end

NS_ASSUME_NONNULL_END

#endif // DE_DECanvasSelection_h
