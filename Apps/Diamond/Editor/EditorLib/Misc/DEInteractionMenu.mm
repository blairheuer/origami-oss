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

#import "DEInteractionMenu.h"

#import <DEDevice/DEDeviceInfo.h>
#import <DEReportObjC/DEReportObjC.h>
#import <EditorLib/DEEditorControllerInterface.h>
#import <Model/DECommonPatches.h>
#import <Model/DEPatchModel.h>
#import <Model/DEPortModel.h>
#import <Utils/NSArray+DAdditions.h>

#import "DEPatchModel+PortCategories.h"

@implementation DEInteractionMenu

- (instancetype)initWithEditorInterface:(id<DEEditorControllerInterface>)editorInterface
                          patchInstance:(DEPatchInstance *)patchInstance
                             deviceInfo:(DEDeviceInfo *)deviceInfo
{
  self = [super init];
  if (!self) {
    return nil;
  }

  std::vector<DEMenuItem> items;
  NSArray *names = @[
    NSLocalizedString(@"Tap", @"Interaction Menu title to add Tap patch"),
    NSLocalizedString(@"Scroll X", @"Interaction Menu title to add Scroll patch for X direction"),
    NSLocalizedString(@"Scroll Y", @"Interaction Menu title to add Scroll patch for Y direction"),
    NSLocalizedString(@"Swipe X", @"Interaction Menu title to add Swipe interaction patch for X"),
    NSLocalizedString(@"Swipe Y", @"Interaction Menu title to add Swipe interaction patch for Y"),
    NSLocalizedString(@"Drag", @"Interaction Menu title to add Drag interaction patch"),
    NSLocalizedString(@"Double Tap", @"Interaction Menu title to add a Double Tap interaction"),
    NSLocalizedString(@"Long Press", @"Interaction Menu title to add a Long Press interaction"),
    NSLocalizedString(@"Hover", @"Interaction Menu title to add a Hover patch"),
  ];

  DEIdentifier layerId = patchInstance.identifier;
  NSArray *actions = @[
    ^{
      [editorInterface addLayerInteraction:layerId patchPrototype:DEPatchPrototypeInteraction component:-1];
    },
    ^{
      [editorInterface addLayerInteraction:layerId patchPrototype:DEPatchPrototypeNewScroll component:0];
    },
    ^{
      [editorInterface addLayerInteraction:layerId patchPrototype:DEPatchPrototypeNewScroll component:1];
    },
    ^{
      [editorInterface addLayerInteraction:layerId patchPrototype:DEPatchPrototypePopSwitch component:0];
    },
    ^{
      [editorInterface addLayerInteraction:layerId patchPrototype:DEPatchPrototypePopSwitch component:1];
    },
    ^{
      [editorInterface addLayerInteraction:layerId patchPrototype:DEPatchPrototypeDrag component:-1];
    },
    ^{
      [editorInterface addLayerInteraction:layerId patchPrototype:DEPatchPrototypeDoubleTap component:-1];
    },
    ^{
      [editorInterface addLayerInteraction:layerId patchPrototype:DEPatchPrototypeLongPress component:-1];
    },
    ^{
      [editorInterface addLayerInteraction:layerId patchPrototype:DEPatchPrototypeHover component:-1];
    },
  ];

  // Some items are only enabled if we have a position port
  DEIdentifier positionTag = 2; // LayerPorts::Position
  DEPortModel *positionPort =
    [patchInstance.inputs de_firstObjectPassingTest:^BOOL(DEPortModel *candidatePort, NSUInteger idx, BOOL *stop) {
      return candidatePort.tag == positionTag;
    }];
  BOOL hasPosition = positionPort != nil;
  BOOL enabled[] = {
    YES,
    hasPosition,
    hasPosition,
    hasPosition,
    hasPosition,
    hasPosition,
    YES,
    YES,
    deviceInfo.mouseInput,
  };

  items.push_back({
    .title = NSLocalizedString(@"Interactions", nil),
    .type = DEMenuItemTypeCategoryTitle,
  });
  for (int i = 0; i < names.count; i++) {
    items.push_back({.title = names[i], .enabled = enabled[i], .representedObject = actions[i]});
  }

  // Add a specific section for special properties (i.e. Layer Info).
  items.push_back(DEMenuItem::separator());
  items.push_back({
    .title = NSLocalizedString(@"Properties", nil),
    .type = DEMenuItemTypeCategoryTitle,
  });
  items.push_back({
    .title = NSLocalizedString(@"Layer Info", @"Interaction Menu title to add a Layer Info patch"),
    .enabled = true,
    .representedObject = (^{
      [editorInterface addLayerInteraction:layerId patchPrototype:DEPatchPrototypeLayerInfo component:-1];
    }),
  });

  NSMutableOrderedSet<NSString *> *orderedCategoriesSet = [NSMutableOrderedSet new];
  NSDictionary *categorizedOutputs = [patchInstance categorizedOutputPortsPassingTest:^BOOL(DEPortModel *port) {
    // Ignore hidden outputs
    if (port.editorData.hidden) {
      return NO;
    }
    // Sets the correct order of categories as it is expressed in the layer creation.
    if (port.editorData.category) {
      [orderedCategoriesSet addObject:port.editorData.category];
    } else {
      // If we don't have a category always put that at the top.
      [orderedCategoriesSet insertObject:@"" atIndex:0];
    }
    return YES;
  }];

  for (NSString *key in orderedCategoriesSet) {
    // Show uncategorized ports with a generic title
    if ([key isEqualToString:DEPortCategoryUncategorized]) {
      items.push_back(DEMenuItem::separator());
      items.push_back({
        .title = NSLocalizedString(@"Outputs", nil),
        .type = DEMenuItemTypeCategoryTitle,
      });
    } else if (key.length > 0) {
      // If we have a valid category then show that
      items.push_back(DEMenuItem::separator());
      items.push_back({
        .title = key,
        .type = DEMenuItemTypeCategoryTitle,
      });
    }

    // Add the output menu items
    NSArray *modelsForCategory = categorizedOutputs[key];
    for (DEPortModel *pModel in modelsForCategory) {
      items.push_back({.title = pModel.name, .representedObject = (^{
                                               [editorInterface addOutputBindingForPort:pModel
                                                                           onLayerPatch:patchInstance];
                                             })});
    }
  }

  NSMutableArray<NSMenuItem *> *menuItems = [NSMutableArray array];
  for (const DEMenuItem &item : items) {
    NSMenuItem *menuItem = nil;

    switch (item.type) {
      case DEMenuItemTypeItem: {
        menuItem = [[NSMenuItem alloc] initWithTitle:item.title action:@selector(_menuItemClicked:) keyEquivalent:@""];
        menuItem.target = self;
        menuItem.representedObject = item.representedObject;
        menuItem.enabled = item.enabled;
        break;
      }
      case DEMenuItemTypeCategoryTitle: {
        menuItem = [[NSMenuItem alloc] initWithTitle:item.title action:nil keyEquivalent:@""];
        menuItem.enabled = NO;
        break;
      }
      case DEMenuItemTypeSeparator: {
        menuItem = [NSMenuItem separatorItem];
        break;
      }
      default:
        DE_SWITCH_UNEXPECTED_VALUE_REPORT(DEMenuItemType, item.type);
        break;
    }

    [menuItems addObject:menuItem];
  }

  // populate menu
  self.autoenablesItems = NO;
  self.itemArray = menuItems;

  return self;
}

- (void)_menuItemClicked:(NSMenuItem *)sender
{
  dispatch_block_t block = sender.representedObject;
  if (block != NULL) {
    block();
  }
}

@end
