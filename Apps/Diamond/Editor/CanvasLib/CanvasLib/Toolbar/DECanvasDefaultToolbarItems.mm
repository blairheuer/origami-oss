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

#import "DECanvasDefaultToolbarItems.h"

#import <Common/DRCursor.h>
#import <EditorLib/DEKeyboardHelper.h>
#import <EditorLib/NSImage+LayerIcons.h>
#import <EditorUtils/DECanvasProperty.h>
#import <EditorUtils/NSBundle+ImageLoading.h>
#import <Model/DECommonPatches.h>
#import <Model/DEPortModel.h>
#import <Model/DEValue.h>

#import "DECanvasDrawRectangleToolRecognizer.h"
#import "DECanvasDrawingToolbarItem.h"
#import "DECanvasLayerModel.h"

id<DECanvasToolbarItem> groupToolbarItem()
{
  NSImage *const icon = [NSImage de_layerIconFromBundleWithName:@"icon_group"];
  return [DECanvasDrawingToolbarItem
    toolWithLocalizedName:NSLocalizedString(@"Group", @"Name of group tool in canvas")
                 shortcut:[DEKeyboardHelper stringFromKeyString:@"G" modifier:0]
                   cursor:[DRCursor crosshairCursor]
           layerPrototype:DEPatchPrototypeLayerGroup
       initialValuesBlock:^NSDictionary<NSNumber *, DEValue *> *(DECanvasLayerModel *clm) {
         return @{
           // White as default color for groups.
           @(clm.backgroundColorProperty.layerPort.identifier) : [DEValue valueWithColorSRGBComponents: {
                                                                                                          1,
                                                                                                          1,
                                                                                                          1,
                                                                                                          1,
                                                                                                        }]
         };
       }
             paletteImage:icon
     selectedPaletteImage:icon
            touchBarImage:icon
          sideToolbarIcon:icon
         supportsAutoSize:NO
               recognizer:[DECanvasDrawRectangleToolRecognizer class]];
}

id<DECanvasToolbarItem> rectangleToolbarItem()
{
  NSImage *const icon = [NSImage de_layerIconFromBundleWithName:@"icon_rectangle"];
  return [DECanvasDrawingToolbarItem
    toolWithLocalizedName:NSLocalizedString(@"Rectangle", @"Name of rectangle tool in canvas")
                 shortcut:[DEKeyboardHelper stringFromKeyString:@"R" modifier:0]
                   cursor:[DRCursor crosshairCursor]
           layerPrototype:DEPatchPrototypeRectangleLayer
       initialValuesBlock:nil
             paletteImage:icon
     selectedPaletteImage:icon
            touchBarImage:icon
          sideToolbarIcon:icon
         supportsAutoSize:NO
               recognizer:[DECanvasDrawRectangleToolRecognizer class]];
}

id<DECanvasToolbarItem> ellipseToolbarItem()
{
  NSImage *const icon = [NSImage de_layerIconFromBundleWithName:@"icon_circle"];
  return
    [DECanvasDrawingToolbarItem toolWithLocalizedName:NSLocalizedString(@"Ellipse", @"Name of ellipse tool in canvas")
                                             shortcut:[DEKeyboardHelper stringFromKeyString:@"O" modifier:0]
                                               cursor:[DRCursor crosshairCursor]
                                       layerPrototype:DEPatchPrototypeEllipse
                                   initialValuesBlock:nil
                                         paletteImage:icon
                                 selectedPaletteImage:icon
                                        touchBarImage:icon
                                      sideToolbarIcon:icon
                                     supportsAutoSize:NO
                                           recognizer:[DECanvasDrawRectangleToolRecognizer class]];
}

id<DECanvasToolbarItem> textToolbarItem()
{
  NSImage *const icon = [NSImage de_layerIconFromBundleWithName:@"icon_text"];
  return [DECanvasDrawingToolbarItem toolWithLocalizedName:NSLocalizedString(@"Text", @"Name of text tool in canvas")
                                                  shortcut:[DEKeyboardHelper stringFromKeyString:@"T" modifier:0]
                                                    cursor:[DRCursor IBeamCursor]
                                            layerPrototype:DEPatchPrototypeTextLayer
                                        initialValuesBlock:nil
                                              paletteImage:icon
                                      selectedPaletteImage:icon
                                             touchBarImage:icon
                                           sideToolbarIcon:icon
                                          supportsAutoSize:YES
                                                recognizer:[DECanvasDrawRectangleToolRecognizer class]];
}

id<DECanvasToolbarItem> hitAreaToolbarItem()
{
  NSImage *const icon = [NSImage de_layerIconFromBundleWithName:@"icon_hitarea"];
  return
    [DECanvasDrawingToolbarItem toolWithLocalizedName:NSLocalizedString(@"Hit Area", @"Name of hit area tool in canvas")
                                             shortcut:[DEKeyboardHelper stringFromKeyString:@"H" modifier:0]
                                               cursor:[DRCursor crosshairCursor]
                                       layerPrototype:DEPatchPrototypeHitArea
                                   initialValuesBlock:nil
                                         paletteImage:icon
                                 selectedPaletteImage:icon
                                        touchBarImage:icon
                                      sideToolbarIcon:icon
                                     supportsAutoSize:YES
                                           recognizer:[DECanvasDrawRectangleToolRecognizer class]];
}
