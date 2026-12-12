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

#import "DEPatchConnectionContextMenu.h"

#import <EditorLib/DEEditorControllerInterface.h>
#import <EditorLib/DEPatchLibrary.h>
#import <EditorLib/DEPatchLibrary+ReplaceablePrototypes.h>
#import <EditorLib/DEResourceManager.h>
#import <EditorModel/DEModel.h>
#import <EngineBridge/DEEngineBridge.h>
#import <Model/DECommonPatches.h>
#import <Model/DEPatchInstance+TypeVariance.h>
#import <Model/DEPatchModel+Mutations.h>
#import <Model/DEResourceInfo.h>
#import <Model/DEResourceInfo+Utils.h>
#import <Model/DETypeInfo+Factories.h>
#import <diamond/foundation/builtins.h>

#pragma mark - Menu Helper

@interface _DEPatchConnectionContextMenuHelper : NSObject

@property (nonatomic, weak) id<DEPatchConnectionContextMenuDelegate> delegate;
@property (nonatomic, weak) DEConnectionDraggingTarget *target;
@property (nonatomic, weak) NSMenuItem *orMenuItem;
@property (nonatomic, weak) NSMenuItem *andMenuItem;

- (void)replaceExistingConnectionForDraggingTarget:(id)sender;
- (void)createLogicPatchForDraggingTarget:(id)sender;

@end

#pragma mark - DEPatchConnectionContextMenu

@implementation DEPatchConnectionContextMenu

+ (NSMenuItem *)_itemWithTitle:(NSString *)title action:(SEL)action target:(id)target
{
  NSMenuItem *item = [[NSMenuItem alloc] initWithTitle:title action:action keyEquivalent:@""];
  item.target = target;
  item.representedObject = target;
  return item;
}

+ (NSMenu *)menuForDraggingTarget:(DEConnectionDraggingTarget *)target
                         delegate:(id<DEPatchConnectionContextMenuDelegate>)delegate
{
  if (!target) {
    return nil;
  }

  _DEPatchConnectionContextMenuHelper *helper = [_DEPatchConnectionContextMenuHelper new];
  helper.target = target;
  helper.delegate = delegate;

  NSMenu *contextMenu = [[NSMenu alloc] initWithTitle:@""];

  // Replace menu item
  NSMenuItem *replaceMenuItem = [self _itemWithTitle:@"Replace"
                                              action:@selector(replaceExistingConnectionForDraggingTarget:)
                                              target:helper];
  [contextMenu addItem:replaceMenuItem];
  [contextMenu addItem:[NSMenuItem separatorItem]];

  // Or menu item
  NSMenuItem *orMenuItem = [self _itemWithTitle:@"Or"
                                         action:@selector(createLogicPatchForDraggingTarget:)
                                         target:helper];
  helper.orMenuItem = orMenuItem;
  [contextMenu addItem:orMenuItem];

  // And menu item
  NSMenuItem *andMenuItem = [self _itemWithTitle:@"And"
                                          action:@selector(createLogicPatchForDraggingTarget:)
                                          target:helper];
  helper.andMenuItem = andMenuItem;
  [contextMenu addItem:andMenuItem];
  [contextMenu addItem:[NSMenuItem separatorItem]];

  return contextMenu;
}

@end

@implementation _DEPatchConnectionContextMenuHelper

- (void)replaceExistingConnectionForDraggingTarget:(id)sender
{
  [self.delegate contextMenuReplaceExistingConnectionForDraggingTarget:self.target];
}

- (void)createLogicPatchForDraggingTarget:(id)sender
{
  NSMenuItem *menuItem = (NSMenuItem *)sender;
  NSString *prototypeKey = @"";

  if (menuItem == self.orMenuItem) {
    prototypeKey = DEPatchPrototypeOr;
  } else if (menuItem == self.andMenuItem) {
    prototypeKey = DEPatchPrototypeAnd;
  }

  [self.delegate contextMenuCreateLogicPatchForDraggingTarget:self.target withPrototypeKey:prototypeKey];
}

@end
