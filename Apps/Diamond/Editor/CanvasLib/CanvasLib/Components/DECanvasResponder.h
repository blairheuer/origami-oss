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

#ifndef DE_DECanvasResponder_h
#define DE_DECanvasResponder_h

#import <AppKit/AppKit.h>
#import <CanvasLib/DECanvasEditingLayerInfo.h>
#import <CanvasLib/DELayerHandle.h>
#import <Model/DEIdentifier.h>
#import <Model/DEValueType.h>

@class DECanvasTextEditingController;
@class DEPanGestureRecognizer;
@class DRRenderer;

NS_ASSUME_NONNULL_BEGIN

@protocol DECanvasResponder <NSObject>

/*
 Selection / editing of Canvas States
 */
- (void)selectCanvasState:(DEIdentifier)state;

- (void)resizedCanvasState:(DEIdentifier)state withSize:(CGSize)size gesture:(NSGestureRecognizer *)gesture;

- (void)movedCanvasState:(DEIdentifier)state
         withTranslation:(CGPoint)translation
                 gesture:(NSGestureRecognizer *)gesture;

- (void)canvasBeginRenamingState:(DEIdentifier)ident;
- (void)canvasChangedName:(NSString *)text forState:(DEIdentifier)stateID;

/*
 Drag and drop of resources to canvas
 */
- (void)canvasState:(DEIdentifier)state
  addedResourceFiles:(NSArray *)filePaths
                type:(DEValueType)type
            position:(CGPoint)position;

/*
 Selection and manipulation of layers within a state
 */

- (void)mouseClickedInState:(DEIdentifier)state
                   renderer:(DRRenderer *)renderer
                  withPoint:(const CGPoint)point
                    gesture:(NSGestureRecognizer *)gesture;

- (void)mouseDoubleClickedInState:(DEIdentifier)artboard
                         renderer:(DRRenderer *)renderer
                        withPoint:(CGPoint)point
                          gesture:(NSGestureRecognizer *)gesture;

- (void)draggingUpdatedInState:(DEIdentifier)state
                     withPoint:(CGPoint)point
                      renderer:(DRRenderer *)renderer
                       gesture:(DEPanGestureRecognizer *)gesture;

- (void)resizedLayer:(DEIdentifier)layerPatchId
            withRect:(CGRect)rect
             gesture:(NSGestureRecognizer *)gesture
              handle:(DELayerHandle)handle;

- (void)rotatedLayer:(DEIdentifier)layerPatchId
        withRotation:(CGFloat)scale
             gesture:(NSGestureRecognizer *)gesture
              handle:(DELayerHandle)handle;

- (void)addInteractionClicked:(DEIdentifier)layerPatchId
                      gesture:(NSGestureRecognizer *)gesture
                       handle:(DELayerHandle)handle;

- (void)changedText:(DECanvasTextEditingController *)textController;
- (void)endTextEditing:(DECanvasTextEditingController *)textController;
- (void)updatedTextSelection:(DECanvasTextEditingController *)textController;

- (BOOL)canvasIsPanningOrZoomingToSelection;

- (void)canvasUpdatedRenderer:(DRRenderer *)renderer frameNumber:(int64_t)frame forState:(DEIdentifier)identifier;

- (nullable NSMenu *)contextualMenuInState:(DEIdentifier)state
                                  renderer:(DRRenderer *)renderer
                                 withPoint:(CGPoint)point
                                   gesture:(NSGestureRecognizer *)gesture;

@end

NS_ASSUME_NONNULL_END

#endif // DE_DECanvasResponder_h
