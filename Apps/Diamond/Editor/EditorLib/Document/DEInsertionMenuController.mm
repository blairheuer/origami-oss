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

#import "DEInsertionMenuController.h"

#import <AppKit/AppKit.h>
#import <DesktopUIUtils/NSImage+Color.h>
#import <EditorLib/DECanvasDefaultToolbarItems.h>
#import <EditorLib/DECanvasDrawingToolbarItem.h>
#import <EditorLib/DECanvasToolbarItem.h>
#import <EditorLib/DEEditorControllerToolbarInterface.h>
#import <EditorLib/DEKeyboardHelper.h>
#import <EditorLib/DEPatchEditorViewController.h>
#import <EditorRemodel/DEEditorFocus.h>
#import <EditorUtils/NSBundle+ImageLoading.h>
#import <OrigamiStyles/NSColor+DEColors.h>
#import <Utils/NSArray+DAdditions.h>
#import <Utils/NSImage+DEAdditions.h>

#import "NSImage+LayerIcons.h"

@protocol DEInsertionResponder
- (void)insertionMenuControllerDidAddArtboard;
@end

@interface DEInsertionMenuController () <NSMenuDelegate>
@end

@implementation DEInsertionMenuController {
  NSImage *_defaultInsertionImage;

  NSMenuItem *_rootMenu;
  NSMenuItem *_addArtboardItem;
}

static NSMenuItem *addArtboardMenuItem(id menuTarget)
{
  const auto item = [NSMenuItem new];
  item.title = @"Artboard";
  item.target = menuTarget;
  item.image = [[NSImage de_layerIconFromBundleWithName:@"ToolbarArtboard"] withTemplate:YES];
  item.action = @selector(addArtboardHandler:);
  return item;
}

static NSMenuItem *menuItemFromTool(id<DECanvasToolbarItem> tool, id menuTarget)
{
  NSMenuItem *item = [NSMenuItem new];
  item.title = tool.name;
  item.representedObject = tool;

  if (tool.shortcut) {
    const auto shortcut = [DEKeyboardHelper shortcutFromString:tool.shortcut];
    item.keyEquivalent = shortcut.key;
    item.keyEquivalentModifierMask = shortcut.flags;
  }
  item.image = [tool.icon withTemplate:YES];
  item.toolTip = tool.tooltip;
  item.action = @selector(onMenuSelected:);
  item.target = menuTarget;
  return item;
}

- (instancetype)initWithEditorInterface:
  (id<DEEditorControllerToolbarInterface, DECanvasDrawingToolSubscriber, DEInsertionMenuControllerDelegate>)
    editorInterface
{
  if (self = [super init]) {
    _menu = [NSMenu new];
    _menu.delegate = self;

    // in Big Sur, NSMenuItem new allocates with title "NSMenuItem", so use the proper initializer for no title
    _rootMenu = [[NSMenuItem alloc] initWithTitle:@"" action:nil keyEquivalent:@""];
    _defaultInsertionImage = [[self.class bundleImageNamed:@"LayerPickerPlus"] withTemplate:YES];
    _rootMenu.image = _defaultInsertionImage;
    [_menu addItem:_rootMenu];

    _addArtboardItem = addArtboardMenuItem(self);
    [_menu addItem:_addArtboardItem];
    [_menu addItem:[NSMenuItem separatorItem]];

    const auto canvasTools = @[
      groupToolbarItem(),
      rectangleToolbarItem(),
      ellipseToolbarItem(),
      textToolbarItem(),
      hitAreaToolbarItem(),
    ];
    for (id<DECanvasToolbarItem> tool in canvasTools) {
      [_menu addItem:menuItemFromTool(tool, self)];
    }

    [_menu addItem:[NSMenuItem separatorItem]];

    if (@available(macOS 14.0, *)) {
      [_menu addItem:[NSMenuItem sectionHeaderWithTitle:NSLocalizedString(@"Libraries", nil)]];
    }

    [_menu addItem:editorInterface.layerPickerController.layerInsertionMenuItem];
    [_menu addItem:editorInterface.layerPickerController.alternatingLayerInsertionMenuItem];
    [_menu addItem:editorInterface.patchEditorController.patchInsertionMenuItem];
  }
  return self;
}

- (void)onMenuSelected:(NSMenuItem *)menuItem
{
  if ([menuItem.representedObject conformsToProtocol:@protocol(DECanvasToolbarItem)]) {
    // toolbar item
    id<DECanvasToolbarItem> item = menuItem.representedObject;
    [NSApp sendAction:item.action to:nil from:item];
  }
}

- (void)addArtboardHandler:(id)sender
{
  [NSApp sendAction:@selector(insertionMenuControllerDidAddArtboard) to:nil from:nil];
}

#pragma mark - NSMenuDelegate

- (BOOL)validateMenuItem:(NSMenuItem *)menuItem
{
  if (![self.delegate canEditCurrentContainer]) {
    return NO;
  }
  if (self.focus.responder == DEEditorResponderViewer) {
    return NO;
  }
  if (menuItem == _addArtboardItem) {
    return [self.delegate insertionMenuControllerShouldEnableArtboardInsertion:self];
  }
  return YES;
}

#pragma mark - Selected tool

- (void)setSelectedTool:(DECanvasDrawingToolbarItem *)selectedTool
{
  _selectedTool = selectedTool;

  if (const auto menuItemForTool = [self menuItemForSelectedTool:selectedTool]) {
    _rootMenu.image = [menuItemForTool.image tintWithColor:[NSColor fbeAccentColor]];
  } else {
    _rootMenu.image = _defaultInsertionImage;
  }
}

- (nullable NSMenuItem *)menuItemForSelectedTool:(DECanvasDrawingToolbarItem *)selectedTool
{
  return selectedTool ? [_menu.itemArray de_firstObjectPassingTest:^BOOL(NSMenuItem *obj, NSUInteger idx, BOOL *stop) {
    if ([obj.representedObject isKindOfClass:DECanvasDrawingToolbarItem.class]) {
      return [((DECanvasDrawingToolbarItem *)obj.representedObject).layerPrototype
        isEqualToString:selectedTool.layerPrototype];
    }
    return NO;
  }]
                      : nil;
}

@end
