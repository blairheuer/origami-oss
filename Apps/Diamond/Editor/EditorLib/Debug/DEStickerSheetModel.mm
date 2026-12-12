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

#import "DEStickerSheetModel.h"

#import <DYDesktop/DYCheckboxButton.h>
#import <DYDesktop/DYPushButton.h>
#import <Inspector/DECheckbox.h>
#import <OrigamiStyles/NSColor+DEColors.h>

#import "DEStickerSheetComponent.h"
#import "DEStickerSheetDesignSet.h"

static const CGSize kSmallComponentSize = {16, 16};

#pragma mark - DEStickerSheetModel

@implementation DEStickerSheetModel {
  NSArray<DEStickerSheetDesignSet *> *_designSets;
}

- (NSArray<DEStickerSheetDesignSet *> *)designSets
{
  // Some component models inside of our array of components
  // may have state and so we need to keep a reference to our
  // model array, otherwise they will be released prematurely.
  if (!_designSets) {
    _designSets = @[
      // Test design system
      [DEStickerSheetDesignSet newWithName:@"Test System"
                                components:@[ [[DEStickerSheetControlComponent
                                             componentWithName:@"Checkbox"
                                                         usage:DEStickerSheetComponentUsageInspector
                                                componentClass:DECheckbox.class
                                                     mouseDown:nil
                                                 mouseUpInside:^(DECheckbox *checkbox) {
                                                   [checkbox setSelected:!checkbox.selected];
                                                 }
                                                mouseUpOutside:nil
                                                       keyDown:nil
                                                         keyUp:nil
                                                  valueChanged:nil] withCustomPreviewSize:kSmallComponentSize] ]],

      // Design set showing patch colors
      [DEStickerSheetDesignSet
        newWithName:@"Patch Colors"
         components:@[
           [DEStickerSheetColorComponent componentRepresentingColor:NSColor.dePatchNormalTitle named:@"Normal (Title)"],
           [DEStickerSheetColorComponent componentRepresentingColor:NSColor.dePatchNormalBackground named:@"Normal"],
           [DEStickerSheetColorComponent componentRepresentingColor:NSColor.dePatchNormalBackgroundLowContrast
                                                              named:@"Normal (Low Contrast)"],
           [DEStickerSheetColorComponent componentRepresentingColor:NSColor.dePatchConsumerTitle
                                                              named:@"Consumer (Title)"],
           [DEStickerSheetColorComponent componentRepresentingColor:NSColor.dePatchConsumerBackground
                                                              named:@"Consumer"],
           [DEStickerSheetColorComponent componentRepresentingColor:NSColor.dePatchConsumerBackgroundLowContrast
                                                              named:@"Consumer (Low Contrast)"],
           [DEStickerSheetColorComponent componentRepresentingColor:NSColor.dePatchProducerTitle
                                                              named:@"Producer (Title)"],
           [DEStickerSheetColorComponent componentRepresentingColor:NSColor.dePatchProducerBackground
                                                              named:@"Producer"],
           [DEStickerSheetColorComponent componentRepresentingColor:NSColor.dePatchProducerBackgroundLowContrast
                                                              named:@"Producer (Low Contrast)"],
           [DEStickerSheetColorComponent componentRepresentingColor:NSColor.dePatchLoopTitle named:@"Loop (Title)"],
           [DEStickerSheetColorComponent componentRepresentingColor:NSColor.dePatchLoopBackground named:@"Loop"],
           [DEStickerSheetColorComponent componentRepresentingColor:NSColor.dePatchLoopBackgroundLowContrast
                                                              named:@"Loop (Low Contrast)"],
           [DEStickerSheetColorComponent componentRepresentingColor:NSColor.dePatchDataTitle named:@"Data (Title)"],
           [DEStickerSheetColorComponent componentRepresentingColor:NSColor.dePatchDataBackground named:@"Data"],
           [DEStickerSheetColorComponent componentRepresentingColor:NSColor.dePatchDataBackgroundLowContrast
                                                              named:@"Data (Low Contrast)"],
         ]]
    ];
  }
  return _designSets;
}

@end
