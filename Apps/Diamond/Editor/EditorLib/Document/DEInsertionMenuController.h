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

#import <AppKit/AppKit.h>
#import <Utils/DDefines.h>

@class DECanvasDrawingToolbarItem;
@class DEEditorFocus;
@protocol DEEditorControllerToolbarInterface;
@protocol DECanvasDrawingToolSubscriber;
@protocol DEInsertionMenuControllerDelegate;

NS_ASSUME_NONNULL_BEGIN

@class DEInsertionMenuController;
@protocol DEInsertionMenuControllerDelegate <NSObject>

- (BOOL)insertionMenuControllerShouldEnableArtboardInsertion:(DEInsertionMenuController *)controller;

- (BOOL)canEditCurrentContainer;

@end

/**
 * Controller managing behaviour of the insertion menu
 */
D_FINAL_CLASS
@interface DEInsertionMenuController : NSObject <NSMenuItemValidation>

- (instancetype)initWithEditorInterface:
  (id<DEEditorControllerToolbarInterface, DECanvasDrawingToolSubscriber, DEInsertionMenuControllerDelegate>)
    editorInterface;

@property (nonatomic, readonly, strong) NSMenu *menu;

@property (nonatomic, strong) DEEditorFocus *focus;

@property (nonatomic, strong) DECanvasDrawingToolbarItem *selectedTool;

@property (nonatomic, weak) id<DEInsertionMenuControllerDelegate> delegate;

D_INIT_AND_NEW_UNAVAILABLE
@end

NS_ASSUME_NONNULL_END
