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

#import "DEInspectorLayerIDUtils.h"

#import <Model/DEComposition.h>
#import <Model/DELayer.h>
#import <Model/DELayerHierarchy.h>
#import <Model/DEPatchEditorData.h>
#import <Model/DEPatchModel.h>
#import <Model/DEPatchModel+Search.h>

#import "DEStyle.h"
#import "NSImage+LayerIcons.h"

DEDropdownMenu menuItemsForLayersOfContainer(const std::optional<DEIdentifier> selectedLayerID,
                                             const DEPatchContainer *const patchContainer,
                                             const DEComposition *const composition,
                                             id target,
                                             SEL selector)
{
  __block NSMenuItem *selectedItem;
  auto addItem = ^(NSMenu *menu, NSString *title, NSImage *image, int indent, DEIdentifier layerId) {
    NSMenuItem *item = [menu addItemWithTitle:title ?: @"" action:NULL keyEquivalent:@""];
    item.representedObject = @(layerId);
    item.indentationLevel = indent;
    item.image = image;
    item.target = target;
    item.action = selector;
    item.enabled = YES;
    BOOL selected = selectedLayerID.has_value() ? selectedLayerID.value() == layerId : NO;
    item.state = selected ? NSControlStateValueOn : NSControlStateValueOff;
    if (selected) {
      selectedItem = item;
    }
  };

  NSMenu *m = [[NSMenu alloc] initWithTitle:@""];
  m.autoenablesItems = NO;

  // Add the option for none
  addItem(m, nameForLayerMenuItem(DEIdentifierInvalid, patchContainer, composition), nil, 1, DEIdentifierInvalid);
  [m addItem:[NSMenuItem separatorItem]];

  // Add the selected option
  if (selectedLayerID.has_value() && selectedLayerID.value() != DEIdentifierInvalid &&
      selectedLayerID.value() != -1) { // -1 signals a "mixed" selection
    DEPatchInstance *selectedLayerPatch = [patchContainer findLayerPatchWithIdentifier:selectedLayerID.value()];
    if (!selectedLayerPatch) {
      addItem(
        m, nameForLayerMenuItem(selectedLayerID.value(), patchContainer, composition), nil, 1, selectedLayerID.value());

      [m addItem:[NSMenuItem separatorItem]];
    }
  }

  // Add for all layers in container
  const CGFloat scale = [[NSScreen mainScreen] backingScaleFactor];
  [patchContainer.layerHierarchy enumerateChildren:^(DELayer *_Nonnull child,
                                                     DELayer *_Nonnull parent,
                                                     DELayer *_Nullable maskedBy,
                                                     NSUInteger level,
                                                     BOOL *_Nonnull stop) {
    DEPatchInstance *layerPatch = [patchContainer findLayerPatchWithIdentifier:child.identifier];

    NSImage *image = [NSImage de_imageForPatchInstance:layerPatch
                                          systemLookup:nil
                                             inContext:DEPreviewContextMenuItem
                                                 scale:scale];
    [image setTemplate:YES];

    NSUInteger levelAccountingForMaskedLayers = (maskedBy != nil) ? level + 1 : level;
    // Note that the name here should be kept in sync with nameForLayerMenuItem()
    addItem(m, layerPatch.name, image, (int)levelAccountingForMaskedLayers, layerPatch.identifier);
  }];

  // Remove any trailing separator
  NSMenuItem *lastMenuItem = m.itemArray.lastObject;
  if (lastMenuItem.isSeparatorItem) {
    [m removeItem:lastMenuItem];
  }

  return {m, selectedItem};
}

static DEPatchInstance *findLayerInstanceInComposition(const DEIdentifier layerID,
                                                       const DEComposition *const composition)
{
  if (composition == nil) {
    return nil;
  }

  if (DEPatchInstance *layerInRoot = [composition.root findPatchWithIdentifier:layerID]) {
    return layerInRoot;
  }

  __block DEPatchInstance *layerInComponent = nil;
  for (DEComponent *const component in composition.documentComponents) {
    layerInComponent = [component findPatchWithIdentifier:layerID];
    if (layerInComponent) {
      break;
    }
  }
  return layerInComponent;
}

NSString *nameForLayerMenuItem(const DEIdentifier layerID,
                               const DEPatchContainer *const patchContainer,
                               const DEComposition *const composition)
{
  if (layerID == DEIdentifierInvalid) {
    return @"None";
  } else if (const DEPatchInstance *const layerInContainer = [patchContainer findPatchWithIdentifier:layerID]) {
    return layerInContainer.name;
  } else if (const DEPatchInstance *const layerInComposition = findLayerInstanceInComposition(layerID, composition)) {
    return layerInComposition.name;
  } else {
    return kInvalidLayerItemTitle;
  }
}
