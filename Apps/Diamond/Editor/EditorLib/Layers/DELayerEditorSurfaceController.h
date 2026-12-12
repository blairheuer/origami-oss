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

#import <EditorLib/DEComponentContextMenu.h>
#import <EditorLib/DEEditorConnectionManager.h>
#import <EditorLib/DEEditorSurfaceViewController.h>
#import <EditorLib/DELayerContextMenu.h>
#import <EditorUtils/DECanvasProperty.h>
#import <EditorUtils/DECanvasValues.h>

@class DECanvasLayerModel;
@protocol DELayerScrubbingDelegateProtocol;

@protocol DELayerEditorSurfaceSupportsPatchInfo
- (void)showPatchInfoForLayer;
@end

// This controller handles shared logic for layers/canvas. Things that should work regardless
// of whether canvas view or the layer hierarchy view is the first responder
@interface DELayerEditorSurfaceController : DEEditorSurfaceViewController <DEComponentContextMenuDelegate,
                                                                           DELayerContextMenuDelegate,
                                                                           DECanvasValues,
                                                                           DEEditorConnectionTarget>

@property (nonatomic, weak) id<DELayerScrubbingDelegateProtocol> scrubbingDelegate;

// Canvas has this information so we can override and return an array we've already calculated
// If Canvas is not enabled this method will build up this array and cache it until the focus changes
- (NSArray<DECanvasLayerModel *> *)selectedLayerModelsForKeyEvents;

// Exposing so that extending classes can call this on super to handle common menu items.
- (BOOL)validateUserInterfaceItem:(id<NSValidatedUserInterfaceItem>)item;

@end
