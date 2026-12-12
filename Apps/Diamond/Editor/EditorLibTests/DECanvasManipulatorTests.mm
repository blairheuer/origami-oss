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

#import <XCTest/XCTest.h>

#import <EditorLib/DECanvasEditingLayerInfo.h>
#import <EditorLib/DECanvasGestureState.h>
#import <EditorLib/DECanvasLayerModel.h>
#import <EditorLib/DECanvasLayerState.h>
#import <EditorLib/DECanvasManipulationInfo.h>
#import <EditorLib/DECanvasManipulator.h>
#import <EditorLib/DECanvasMoveLayerOperation.h>
#import <EditorLib/DECanvasProperty.h>
#import <EditorLib/DECanvasResizeLayerOperation.h>
#import <EditorLib/DELayerHandle.h>
#import <EditorTestInfra/DEPortBindingsState+TestUtils.h>
#import <EditorTestInfra/DERendererTestUtils.h>
#import <EditorTestInfra/DETestEditor.h>
#import <Renderer/DREditingLayerInfo.h>

using namespace diamond::engine;

@interface DECanvasManipulatorTests : XCTestCase

@end

@implementation DECanvasManipulatorTests

// We use this method to run the minimum phases we need on the gesture (begin, change and end)
- (void)runFakeGestureOnManipulator:(DECanvasManipulator *)manipulator
                          spaceDown:(BOOL)spaceDown
                        undoManager:(DEUndoManager *)undoManager
                    withTranslation:(CGPoint)translation
                        andRotation:(CGFloat)rotation
{
  [undoManager beginUndoGroupingWithIdentifier:kDEUndoGroupIdentifierCanvasManipulation];

  auto gestureState = [[DECanvasGestureState alloc] initWithRecognizerState:NSGestureRecognizerStateBegan
                                                                translation:CGPointZero
                                                                   rotation:0.0];

  [manipulator updateWithGestureState:gestureState spaceDown:spaceDown];

  gestureState = [[DECanvasGestureState alloc] initWithRecognizerState:NSGestureRecognizerStateChanged
                                                           translation:translation
                                                              rotation:rotation];

  [manipulator updateWithGestureState:gestureState spaceDown:spaceDown];

  gestureState = [[DECanvasGestureState alloc] initWithRecognizerState:NSGestureRecognizerStateEnded
                                                           translation:CGPointZero
                                                              rotation:0.0];

  [manipulator updateWithGestureState:gestureState spaceDown:spaceDown];

  [undoManager endUndoGroupingWithIdentifier:kDEUndoGroupIdentifierCanvasManipulation];
}

- (void)test_moveLayer
{
  const DEIdentifier manipulatedIdentifier = DEIdentifierCreate();
  DTComposition c = DTComposition().child(DTScreen().child(
    DTRectangle(manipulatedIdentifier).position(DTAbsolute(93.00, 166.00)).size(DTSize(150.00, 150.00))));

  NSError *error = nil;
  auto testEditor = [DETestEditor editorFromTestComposition:c test:self error:&error];
  XCTAssertNil(error, @"error %@", error.description);
  DEEditor *editor = testEditor.editor;

  [testEditor evaluateAndWaitEditorUpdate:self];

  DECanvasLayerModel *manipulatedLayer = [testEditor canvasLayerModelForIdentifier:manipulatedIdentifier];
  DREditingLayerInfo *layerInfo = [testEditor layerInfoForEditingForLayerPatch:manipulatedIdentifier loopIndex:0];
  auto editingInfo = [DECanvasEditingLayerInfo infoWithRendererBoundingRectInfo:layerInfo
                                                           transformFromContent:CGAffineTransformIdentity];
  auto manipulatorInfo = [DECanvasManipulationInfo infoWithLayersToManipulate:@[ manipulatedLayer ]
                                                                  editingInfo:@{@(manipulatedIdentifier) : editingInfo}
                                                   manipulatedLayerIdentifier:manipulatedIdentifier
                                                            unionBoundingRect:CGRectZero];

  auto operation = [DECanvasMoveLayerOperation moveLayerOperationSupportsAxisLock:NO];

  auto manipulator = [DECanvasManipulator newWithManipulationInfo:manipulatorInfo
                                                        operation:operation
                                                           handle:DELayerHandleAny
                                                           values:testEditor
                                                     staticGuides:@[]
                                                      canvasState:DEIdentifierInvalid
                                                capHeightBaseline:NO
                                                        zoomScale:1.0
                                                deviceScreenScale:testEditor.deviceScreenScale];

  // Run the Gesture by moving 10pts on X
  [self runFakeGestureOnManipulator:manipulator
                          spaceDown:NO
                        undoManager:editor.modelController.undoManager
                    withTranslation:{10.0, 0.}
                        andRotation:0.0];

  [testEditor evaluateAndWaitEditorUpdate:self];

  // Get a new renderer info and confirm the layer has moved 10pts
  layerInfo = [testEditor layerInfoForEditingForLayerPatch:manipulatedIdentifier loopIndex:0];
  XCTAssertTrue(CGRectEqualToRect({{103., 166.}, {150., 150.}}, layerInfo.boundingRectInRoot),
                @"Postion and size don't match with the instance");

  // Undo
  [editor.modelController.undoManager undo];
  [testEditor evaluateAndWaitEditorUpdate:self];

  // Check the layer again is back to its original position.
  layerInfo = [testEditor layerInfoForEditingForLayerPatch:manipulatedIdentifier loopIndex:0];
  XCTAssertTrue(CGRectEqualToRect({{93., 166.}, {150., 150.}}, layerInfo.boundingRectInRoot),
                @"Postion and size don't match with the instance");
}

- (void)test_resizeLayerFromBottomRight_topLeftAnchor
{
  const DEIdentifier manipulatedIdentifier = DEIdentifierCreate();
  DTComposition c = DTComposition().child(DTScreen().child(
    DTRectangle(manipulatedIdentifier).position(DTAbsolute(93.00, 166.00)).size(DTSize(150.00, 150.00))));

  NSError *error = nil;
  auto testEditor = [DETestEditor editorFromTestComposition:c test:self error:&error];
  XCTAssertNil(error, @"error %@", error.description);
  DEEditor *editor = testEditor.editor;

  [testEditor evaluateAndWaitEditorUpdate:self];

  DECanvasLayerModel *manipulatedLayer = [testEditor canvasLayerModelForIdentifier:manipulatedIdentifier];
  DREditingLayerInfo *layerInfo = [testEditor layerInfoForEditingForLayerPatch:manipulatedIdentifier loopIndex:0];
  auto editingInfo = [DECanvasEditingLayerInfo infoWithRendererBoundingRectInfo:layerInfo
                                                           transformFromContent:CGAffineTransformIdentity];
  auto manipulatorInfo = [DECanvasManipulationInfo infoWithLayersToManipulate:@[ manipulatedLayer ]
                                                                  editingInfo:@{@(manipulatedIdentifier) : editingInfo}
                                                   manipulatedLayerIdentifier:manipulatedIdentifier
                                                            unionBoundingRect:CGRectZero];

  auto operation = [DECanvasResizeLayerOperation new];

  auto manipulator = [DECanvasManipulator newWithManipulationInfo:manipulatorInfo
                                                        operation:operation
                                                           handle:DELayerHandleBottomRight
                                                           values:testEditor
                                                     staticGuides:@[]
                                                      canvasState:DEIdentifierInvalid
                                                capHeightBaseline:NO
                                                        zoomScale:1.0
                                                deviceScreenScale:testEditor.deviceScreenScale];

  // Run the Gesture by resizing 10pts on both X and Y
  [self runFakeGestureOnManipulator:manipulator
                          spaceDown:NO
                        undoManager:editor.modelController.undoManager
                    withTranslation:{10.0, -10.}
                        andRotation:0.0];

  [testEditor evaluateAndWaitEditorUpdate:self];

  // Get a new renderer info and confirm the layer has grown 10pts each size axis
  layerInfo = [testEditor layerInfoForEditingForLayerPatch:manipulatedIdentifier loopIndex:0];
  XCTAssertTrue(CGRectEqualToRect({{93., 166.}, {160., 160.}}, layerInfo.boundingRectInRoot),
                @"Postion and size don't match with the instance");

  // Undo
  [editor.modelController.undoManager undo];
  [testEditor evaluateAndWaitEditorUpdate:self];

  // Check the layer again is back to its original position.
  layerInfo = [testEditor layerInfoForEditingForLayerPatch:manipulatedIdentifier loopIndex:0];
  XCTAssertTrue(CGRectEqualToRect({{93., 166.}, {150., 150.}}, layerInfo.boundingRectInRoot),
                @"Postion and size don't match with the instance");
}

- (void)test_resizeLayerFromMidLeft_topLeftAnchor
{
  const DEIdentifier manipulatedIdentifier = DEIdentifierCreate();
  DTComposition c = DTComposition().child(DTScreen().child(
    DTRectangle(manipulatedIdentifier).position(DTAbsolute(93.00, 166.00)).size(DTSize(150.00, 150.00))));

  NSError *error = nil;
  auto testEditor = [DETestEditor editorFromTestComposition:c test:self error:&error];
  XCTAssertNil(error, @"error %@", error.description);
  DEEditor *editor = testEditor.editor;

  [testEditor evaluateAndWaitEditorUpdate:self];

  DECanvasLayerModel *manipulatedLayer = [testEditor canvasLayerModelForIdentifier:manipulatedIdentifier];
  DREditingLayerInfo *layerInfo = [testEditor layerInfoForEditingForLayerPatch:manipulatedIdentifier loopIndex:0];
  auto editingInfo = [DECanvasEditingLayerInfo infoWithRendererBoundingRectInfo:layerInfo
                                                           transformFromContent:CGAffineTransformIdentity];
  auto manipulatorInfo = [DECanvasManipulationInfo infoWithLayersToManipulate:@[ manipulatedLayer ]
                                                                  editingInfo:@{@(manipulatedIdentifier) : editingInfo}
                                                   manipulatedLayerIdentifier:manipulatedIdentifier
                                                            unionBoundingRect:CGRectZero];

  auto operation = [DECanvasResizeLayerOperation new];

  auto manipulator = [DECanvasManipulator newWithManipulationInfo:manipulatorInfo
                                                        operation:operation
                                                           handle:DELayerHandleMidLeft
                                                           values:testEditor
                                                     staticGuides:@[]
                                                      canvasState:DEIdentifierInvalid
                                                capHeightBaseline:NO
                                                        zoomScale:1.0
                                                deviceScreenScale:testEditor.deviceScreenScale];

  // Run the Gesture by resizing 10pts on both X and Y
  // Since this is a different handle, The move on X needs to be negative, and will also affect the position
  // and this handle should completely ignore the Y component.
  [self runFakeGestureOnManipulator:manipulator
                          spaceDown:NO
                        undoManager:editor.modelController.undoManager
                    withTranslation:{-10.0, -10.}
                        andRotation:0.0];

  [testEditor evaluateAndWaitEditorUpdate:self];

  // Get a new renderer info and confirm the layer has grown 10pts each size axis
  layerInfo = [testEditor layerInfoForEditingForLayerPatch:manipulatedIdentifier loopIndex:0];
  XCTAssertTrue(CGRectEqualToRect({{83., 166.}, {160., 150.}}, layerInfo.boundingRectInRoot),
                @"Postion and size don't match with the instance");

  // Undo
  [editor.modelController.undoManager undo];
  [testEditor evaluateAndWaitEditorUpdate:self];

  // Check the layer again is back to its original position.
  layerInfo = [testEditor layerInfoForEditingForLayerPatch:manipulatedIdentifier loopIndex:0];
  XCTAssertTrue(CGRectEqualToRect({{93., 166.}, {150., 150.}}, layerInfo.boundingRectInRoot),
                @"Postion and size don't match with the instance");
}

- (void)test_resizeLayerFromBottomRight_centerAnchor
{
  const DEIdentifier manipulatedIdentifier = DEIdentifierCreate();
  DTComposition c = DTComposition().child(DTScreen().child(DTRectangle(manipulatedIdentifier)
                                                             .position(DTAbsolute(-19.50, -92.50))
                                                             .anchor({0.5, 0.5})
                                                             .size(DTSize(150.00, 150.00))));

  NSError *error = nil;
  auto testEditor = [DETestEditor editorFromTestComposition:c test:self error:&error];
  XCTAssertNil(error, @"error %@", error.description);
  DEEditor *editor = testEditor.editor;

  [testEditor evaluateAndWaitEditorUpdate:self];

  DECanvasLayerModel *manipulatedLayer = [testEditor canvasLayerModelForIdentifier:manipulatedIdentifier];
  DREditingLayerInfo *layerInfo = [testEditor layerInfoForEditingForLayerPatch:manipulatedIdentifier loopIndex:0];
  XCTAssertTrue(CGRectEqualToRect({{93., 166.}, {150., 150.}}, layerInfo.boundingRectInRoot),
                @"Postion and size don't match with the instance");

  auto editingInfo = [DECanvasEditingLayerInfo infoWithRendererBoundingRectInfo:layerInfo
                                                           transformFromContent:CGAffineTransformIdentity];
  auto manipulatorInfo = [DECanvasManipulationInfo infoWithLayersToManipulate:@[ manipulatedLayer ]
                                                                  editingInfo:@{@(manipulatedIdentifier) : editingInfo}
                                                   manipulatedLayerIdentifier:manipulatedIdentifier
                                                            unionBoundingRect:CGRectZero];

  auto operation = [DECanvasResizeLayerOperation new];

  auto manipulator = [DECanvasManipulator newWithManipulationInfo:manipulatorInfo
                                                        operation:operation
                                                           handle:DELayerHandleBottomRight
                                                           values:testEditor
                                                     staticGuides:@[]
                                                      canvasState:DEIdentifierInvalid
                                                capHeightBaseline:NO
                                                        zoomScale:1.0
                                                deviceScreenScale:testEditor.deviceScreenScale];

  // Run the Gesture by resizing 10pts on both X and Y
  [self runFakeGestureOnManipulator:manipulator
                          spaceDown:NO
                        undoManager:editor.modelController.undoManager
                    withTranslation:{-10.0, 10.}
                        andRotation:0.0];

  [testEditor evaluateAndWaitEditorUpdate:self];

  // Get a new renderer info and confirm the layer has shrink 10pts each size axis
  // There's a bit of movement on the positioning due to the fractional difference of being centered on the anchor point
  layerInfo = [testEditor layerInfoForEditingForLayerPatch:manipulatedIdentifier loopIndex:0];
  XCTAssertTrue(CGRectEqualToRect({{92.5, 165.5}, {140., 140.}}, layerInfo.boundingRectInRoot),
                @"Postion and size don't match with the instance");

  // Undo
  [editor.modelController.undoManager undo];
  [testEditor evaluateAndWaitEditorUpdate:self];

  // Check the layer again is back to its original position.
  layerInfo = [testEditor layerInfoForEditingForLayerPatch:manipulatedIdentifier loopIndex:0];
  XCTAssertTrue(CGRectEqualToRect({{93., 166.}, {150., 150.}}, layerInfo.boundingRectInRoot),
                @"Postion and size don't match with the instance");
}

- (void)test_moveLayerWithAPartialBinding
{
  const DEIdentifier manipulatedIdentifier = DEIdentifierCreate();

  // Create a composition with a layer binded to only Y component on position
  DTComposition c =
    DTComposition()
      .child(DTScreen().child(DTRectangle(manipulatedIdentifier).size(DTSize(150.00, 150.00))))
      .child(DTBinding({.patch = manipulatedIdentifier, .port = "Position", .componentIndex = 1}).input(Value(100.0)));

  NSError *error = nil;
  auto testEditor = [DETestEditor editorFromTestComposition:c test:self error:&error];
  XCTAssertNil(error, @"error %@", error.description);
  DEEditor *editor = testEditor.editor;

  [testEditor evaluateAndWaitEditorUpdate:self];

  DECanvasLayerModel *manipulatedLayer = [testEditor canvasLayerModelForIdentifier:manipulatedIdentifier];
  DREditingLayerInfo *layerInfo = [testEditor layerInfoForEditingForLayerPatch:manipulatedIdentifier loopIndex:0];
  auto editingInfo = [DECanvasEditingLayerInfo infoWithRendererBoundingRectInfo:layerInfo
                                                           transformFromContent:CGAffineTransformIdentity];
  auto manipulatorInfo = [DECanvasManipulationInfo infoWithLayersToManipulate:@[ manipulatedLayer ]
                                                                  editingInfo:@{@(manipulatedIdentifier) : editingInfo}
                                                   manipulatedLayerIdentifier:manipulatedIdentifier
                                                            unionBoundingRect:CGRectZero];

  auto operation = [DECanvasMoveLayerOperation moveLayerOperationSupportsAxisLock:NO];

  auto manipulator = [DECanvasManipulator newWithManipulationInfo:manipulatorInfo
                                                        operation:operation
                                                           handle:DELayerHandleAny
                                                           values:testEditor
                                                     staticGuides:@[]
                                                      canvasState:DEIdentifierInvalid
                                                capHeightBaseline:NO
                                                        zoomScale:1.0
                                                deviceScreenScale:testEditor.deviceScreenScale];

  // Run the Gesture by moving 10pts on X and Y
  [self runFakeGestureOnManipulator:manipulator
                          spaceDown:NO
                        undoManager:editor.modelController.undoManager
                    withTranslation:{50.0, -30.}
                        andRotation:0.0];

  [testEditor evaluateAndWaitEditorUpdate:self];

  // Get a new renderer info and confirm the layer has moved 10pts but only on X, Y should stay the same as it has a binding
  layerInfo = [testEditor layerInfoForEditingForLayerPatch:manipulatedIdentifier loopIndex:0];
  XCTAssertTrue(CGRectEqualToRect({{50., 100.}, {150., 150.}}, layerInfo.boundingRectInRoot),
                @"Postion and size don't match with the instance");

  // Undo
  [editor.modelController.undoManager undo];
  [testEditor evaluateAndWaitEditorUpdate:self];

  // Check the layer again is back to its original position.
  layerInfo = [testEditor layerInfoForEditingForLayerPatch:manipulatedIdentifier loopIndex:0];
  XCTAssertTrue(CGRectEqualToRect({{0., 100.}, {150., 150.}}, layerInfo.boundingRectInRoot),
                @"Postion and size don't match with the instance");
}

@end
