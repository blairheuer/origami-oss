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

#ifndef DE_DEPatchEditorViewController_h
#define DE_DEPatchEditorViewController_h

#import <EditorLib/DEEditorConnectionManager.h>
#import <EditorLib/DEEditorFeatureBindings.h>
#import <EditorLib/DEEditorSurfaceViewController.h>
#import <EditorLib/DEFloatingViewerContainer.h>
#import <EditorLib/DEInsertionControllerInterface.h>
#import <EditorLib/DESplitViewContainedController.h>
#import <EditorLib/DESplitViewItem.h>
#import <EditorUtils/DEDrawingToolReceiverProtocol.h>

@protocol DEInsertionControllerInterface;
@protocol DEPatchLayoutCoordinator;
@class DEPatchEditorView;

static NSString *const kAnalyticsReplaceTypePatch = @"Patch";
static NSString *const kAnalyticsReplaceTypeLayer = @"Layer";

// Patch editor (or Graph) is the controller that manages all the interactions/UI of patches and connections
@interface DEPatchEditorViewController : DEEditorSurfaceViewController <DEDrawingToolReceiverProtocol,
                                                                        DEEditorFeatureBindings,
                                                                        DEGraphPatchPickerControllerDelegate,
                                                                        DEInsertionControllerAdditionalSectionDelegate,
                                                                        DESplitViewItemObserver,
                                                                        DESplitViewContainedController,
                                                                        DEFloatingViewerContainer>

// Patch insertion
@property (nonatomic, readwrite, weak) id<DEInsertionControllerInterface> patchPickerController;
- (void)setInvertedZoomDirection:(BOOL)invertedZoomDirection;
@property (nonatomic, readonly, strong) NSMenuItem *patchInsertionMenuItem;
@property (nonatomic, readonly, strong) DEPatchEditorView *patchEditorView;
@property (nonatomic, readonly, strong) id<DEPatchLayoutCoordinator> patchLayoutCoordinator;

// Convert abstract patch coordinates to real points and back
- (CGPoint)convertToContentPoint:(CGPoint)p;
- (CGPoint)convertFromContentPoint:(CGPoint)p;

// Insertion point helpers
- (CGPoint)centerInsertionPoint;
- (CGPoint)insertionPointForOutputPort:(DEIdentifier)portId;
- (CGPoint)insertionPointForInputPort:(DEIdentifier)portId;
- (CGPoint)suggestPatchPosition:(CGPoint)point;

// Patch insertions
- (void)updateCompositionToEnableDeviceRotation;
- (void)insertNewPatch:(id)sender;
- (void)insertNewPatchCentered:(id)sender;
- (void)showPatchEditor:(id)sender;

// Bounce and center a patch
- (void)bounceAndCenterPatchWithId:(DEIdentifier)patchId;

// Used for global variables when changing the name or type of a global broadcaster
- (NSUInteger)presentAlertToUpdateGlobalVariablesWithMessageText:(NSString *)messageText
                                              andInformativeText:(NSString *)informativeText;
@end
#endif // DE_DEPatchEditorViewController_h
