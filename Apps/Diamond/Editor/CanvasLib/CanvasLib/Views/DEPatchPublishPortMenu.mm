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

#import "DEPatchPublishPortMenu.h"

#import <EditorLib/DEPatchModel+PortCategories.h>
#import <Model/DEPatchModel.h>
#import <Model/DEPortBindingsState.h>
#import <Model/DEPortEditorData.h>
#import <Model/DEPortModel.h>
#import <Model/DETypeInfo.h>
#import <Model/DEValueFormatter.h>

#import "DELayerPortMenuItemView.h"

@implementation DEPatchPublishPortMenuPortComponentPair
+ (instancetype)pairWithPort:(DEIdentifier)port component:(NSUInteger)component
{
  DEPatchPublishPortMenuPortComponentPair *pair = [[self alloc] init];
  if (!pair) {
    return nil;
  }

  pair->_portID = port;
  pair->_component = component;

  return pair;
}

@end

@implementation DEPatchPublishPortMenu

+ (BOOL)port:(DEPortModel *)port isCompatibleWithType:(DETypeInfo *)type
{
  if (!type) {
    return YES;
  }
  if (!port.typeInfo) {
    return YES;
  }

  // Do some slightly special case filtering for floats to ensure we allow single floats to support vector types
  if (type.type == DEValueType::FLOAT) {
    return DEValueTypeIsFloat(type.type);
  }

  // We only compare the type here as subtype comparison makes filtering too aggressive
  return port.typeInfo.type == type.type;
}

+ (NSMenu *)portPublishingMenuForPatch:(DEPatchInstance *)patch
                                target:(id)target
                                action:(SEL)action
                     filterPortsByType:(nullable DETypeInfo *)type
                         bindingsState:(DEPortBindingsState *)bindingsState
{
  // Helper Fn to push menu items
  const auto pushMenu = [&](NSMenu *menu, DEPortModel *port, NSString *name, NSUInteger component) {
    NSMenuItem *item = [NSMenuItem new];
    DEPortBindingModel *bindingModel = [bindingsState bindingForLayerPort:port.identifier onPatch:patch.identifier];
    item.view = [[DELayerPortMenuItemView alloc] initWithFrame:[DELayerPortMenuItemView frameForTitle:name]
                                                          port:port
                                                     component:component
                                                         title:name
                                                  bindingModel:bindingModel];
    item.action = action;
    item.target = target;
    item.representedObject = [DEPatchPublishPortMenuPortComponentPair pairWithPort:port.identifier component:component];
    [menu addItem:item];
  };

  const auto addSeperatorIfNeeded = [](NSMenu *menu) {
    if (menu.itemArray.count == 0) {
      return;
    }
    if (menu.itemArray.lastObject.isSeparatorItem) {
      return;
    }
    [menu addItem:[NSMenuItem separatorItem]];
  };

  NSDictionary<NSString *, NSArray<DEPortModel *> *> *categorizedPorts = [patch categorizedInputPorts];
  NSMenu *menu = [NSMenu new];

  for (NSString *category in categorizedPorts) {
    // Separate categories.
    addSeperatorIfNeeded(menu);

    // Add disabled category header, if any.
    if (category.length) {
      NSMenuItem *item = [NSMenuItem new];
      item.title = category;
      [menu addItem:item];
    }

    // Process ports in this category
    for (DEPortModel *port in categorizedPorts[category]) {
      // Skip hidden/unnamed ports
      if (port.editorData.hidden || port.name.length == 0) {
        continue;
      }

      // Filter port
      if (![self port:port isCompatibleWithType:type]) {
        continue;
      }

      // Add a menu item to bind to this port
      pushMenu(menu, port, port.name, NSNotFound);

      // Add menu items for components, if possible to bind to them.
      if (DEValueTypeCanBindComponents(port.typeInfo.type, port.typeInfo.subtype)) {
        // Enumerate all components and add options for those
        NSArray<NSString *> *subportLabels = [DEValueFormatter labelTextsForTypeInfo:port.typeInfo];
        for (NSUInteger component = 0; component < DEValueTypeNumberOfComponents(port.typeInfo.type); component++) {
          NSString *portComponentName = [NSString stringWithFormat:@"%@ %@", port.name, subportLabels[component]];
          pushMenu(menu, port, portComponentName, component);
        }
      }
    }
  }

  return menu;
}

@end
