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

#import "DEComponentPopoverAddPortMenuController.h"

#import <Cocoa/Cocoa.h>

#import "DEComponentPopoverDefaultPortCreators.h"
#import "DEComponentPopoverPortCreator.h"

typedef void (^ItemSelectedHandler)(void);

@implementation DEComponentPopoverAddPortMenuController

+ (void)showAddPortMenuWithItemSelectedCallback:(void (^)(id<DEComponentPopoverPortCreator> creator))onItemSelected
                            addCategoryCallback:(void (^)(id<DEComponentPopoverPortCreator> creator))onAddCategoryCalled
                     includeLayerAndLayoutPorts:(BOOL)includeLayerAndLayoutPorts
{
  DEComponentPopoverEmptyPortCreator *creator = [DEComponentPopoverEmptyPortCreator new];
  NSMenu *menu = [NSMenu new];
  [menu addItem:[self.class _createMenuItemWithTitle:creator.displayName
                            withItemSelectedCallback:^{
                              onItemSelected(creator);
                            }]];

  const BOOL isRootMenu = onAddCategoryCalled != nil;
  if (isRootMenu) {
    NSMenuItem *addCategory = [[NSMenuItem alloc]
      initWithTitle:NSLocalizedString(@"Add Category", @"menu item to add a category to a component")
             action:@selector(itemSelected:)
      keyEquivalent:@""];
    addCategory.representedObject = (ItemSelectedHandler) ^ () { onAddCategoryCalled(creator); };
    addCategory.target = self;
    [menu addItem:addCategory];
    if (includeLayerAndLayoutPorts) {
      [menu addItem:[NSMenuItem separatorItem]];
      DEComponentPopoverDefaultLayerPortsCreator *layerPortsCreator = [DEComponentPopoverDefaultLayerPortsCreator new];
      [menu addItem:[self.class _createMenuItemWithTitle:layerPortsCreator.displayName
                                withItemSelectedCallback:^{
                                  onItemSelected(layerPortsCreator);
                                }]];
      DEComponentPopoverDefaultLayoutPortsCreator *layoutPortsCreator =
        [DEComponentPopoverDefaultLayoutPortsCreator new];
      [menu addItem:[self.class _createMenuItemWithTitle:layoutPortsCreator.displayName
                                withItemSelectedCallback:^{
                                  onItemSelected(layoutPortsCreator);
                                }]];
    }
  }

  [menu popUpMenuPositioningItem:nil atLocation:[NSEvent mouseLocation] inView:nil];
}

+ (void)showCopyOrDeletePortMenuWithPort:(DEPortModel *)port
                    copySelectedCallback:(void (^)(DEPortModel *port))onCopySelected
                          deleteCallback:(void (^)(DEPortModel *port))deleteCallback
{
  NSMenu *menu = [NSMenu new];
  [menu addItem:[self.class _createMenuItemWithTitle:NSLocalizedString(@"Duplicate", nil)
                            withItemSelectedCallback:^{
                              onCopySelected(port);
                            }]];

  [menu addItem:[self.class _createMenuItemWithTitle:NSLocalizedString(
                                                       @"Delete", @"Menu item that deletes the selected component port")
                            withItemSelectedCallback:^() {
                              deleteCallback(port);
                            }]];

  [menu popUpMenuPositioningItem:nil atLocation:[NSEvent mouseLocation] inView:nil];
}

+ (NSMenuItem *)_createMenuItemWithTitle:(NSString *)title withItemSelectedCallback:(ItemSelectedHandler)onItemSelected
{
  NSMenuItem *menuItem = [[NSMenuItem alloc] initWithTitle:title action:@selector(itemSelected:) keyEquivalent:@""];
  menuItem.representedObject = onItemSelected;
  menuItem.target = self; // Class method
  return menuItem;
}

+ (void)itemSelected:(NSMenuItem *)item
{
  if (item.representedObject) {
    ((ItemSelectedHandler)item.representedObject)();
  }
}

@end
