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

#import "DECanvasDrawingToolbarItem.h"

#import <EditorUtils/DEDrawingToolReceiverProtocol.h>

@implementation DECanvasDrawingToolbarItem

@synthesize name = _name;
@synthesize shortcut = _shortcut;
@synthesize tooltip = _tooltip;
@synthesize action = _action;
@synthesize icon = _icon;
@synthesize selectedIcon = _selectedIcon;
@synthesize touchBarIcon = _touchBarIcon;
@synthesize sideToolbarIcon = _sideToolbarIcon;

+ (instancetype)toolWithLocalizedName:(NSString *)name
                             shortcut:(NSString *)shortcut
                               cursor:(DRCursor *)cursor
                       layerPrototype:(NSString *)layerPrototype
                   initialValuesBlock:(DECanvasToolInitialValuesBlock)initialValuesBlock
                         paletteImage:(NSImage *)paletteImage
                 selectedPaletteImage:(NSImage *)selectedPaletteImage
                        touchBarImage:(NSImage *)touchBarImage
                      sideToolbarIcon:(NSImage *)sideToolbarIcon
                     supportsAutoSize:(BOOL)supportsAutoSize
                           recognizer:(Class<DECanvasToolRecognizer>)recognizerClass
{
  DECanvasDrawingToolbarItem *item = [[self alloc] init];
  if (!item) {
    return nil;
  }

  item->_name = [name copy];
  item->_shortcut = [shortcut copy];
  item->_cursor = cursor;
  item->_layerPrototype = [layerPrototype copy];
  item->_initialValuesBlock = initialValuesBlock;
  item->_icon = [paletteImage copy];
  item->_selectedIcon = [selectedPaletteImage copy];
  item->_touchBarIcon = [touchBarImage copy];
  item->_sideToolbarIcon = [sideToolbarIcon copy];
  item->_supportsAutoSize = supportsAutoSize;
  item->_recognizerClass = recognizerClass;

  // Set our action
  item->_action = @selector(canvasDrawingToolSelected:);

  return item;
}

@end
