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

#import <EditorLib/DECollapsibleViewController.h>
#import <EditorLib/DEComponentContextMenu.h>
#import <EditorLib/DELayerEditorSurfaceController.h>
#import <EditorLib/DESplitViewContainedController.h>
#import <Model/DEIdentifier.h>
#import <Utils/DDefines.h>

@class DEEditor;
@class DEEditorShortcutRouter;

NS_ASSUME_NONNULL_BEGIN

D_FINAL_CLASS
@interface DEComponentListViewController : NSViewController <DESplitViewContainedController,
                                                             DELayerEditorSurfaceSupportsPatchInfo,
                                                             DECollapsibleViewControllerProtocol,
                                                             DEComponentContextMenuDelegate>

D_INIT_AND_NEW_UNAVAILABLE

- (instancetype)initWithEditor:(DEEditor *)editor
               editorInterface:(id<DEEditorControllerInterface>)editorInterface
                shortcutRouter:(DEEditorShortcutRouter *)shortcutRouter
      layerContextMenuDelegate:(id<DELayerContextMenuDelegate>)layerContextMenuDelegate
            layerSearchManager:(DELayerSearchManager *)layerSearchManager NS_DESIGNATED_INITIALIZER;
D_INIT_WITH_CODER_AND_NIB_NAME_UNAVAILABLE

@property (nonatomic, readonly, weak) DEEditor *editor;
@property (nonatomic, readonly, weak) id<DEEditorControllerInterface> editorInterface;
@property (nonatomic, readonly, weak) id<DELayerContextMenuDelegate> layerContextMenuDelegate;
@property (nonatomic, readonly, strong) DELayerSearchManager *layerSearchManager;
@property (nonatomic, readwrite, assign) BOOL searchLayersPreferenceEnabled;

@end

NS_ASSUME_NONNULL_END
