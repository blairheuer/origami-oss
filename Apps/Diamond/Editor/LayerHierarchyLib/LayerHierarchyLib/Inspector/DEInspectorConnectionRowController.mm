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

#import "DEInspectorConnectionRowController.h"

#import <EditorUtils/NSBundle+ImageLoading.h>
#import <Inspector/DEInspectorColorPalette.h>
#import <Inspector/DEInspectorImageView.h>
#import <Model/DEPatchIndexPathModel.h>
#import <Model/DEValue.h>
#import <ViewUtils/DEImageView.h>

@interface DEImageView (AspectRatio) <DEUIWithSizeConstraints>
@end

@implementation DEImageView (AspectRatio)

- (const origami::ui::core::SizeConstraints)sizeConstraints
{
  return {
    .width = 20.,
    .height = 18.,
  };
}

@end

@implementation DEInspectorConnectionRowController {
  DEImageView *_imageView;
  BOOL _connected;
}

- (NSArray<NSView *> *)keyViews
{
  return @[];
}

- (void)onValueChange:(DEValue *)value
{
  auto *const patchIndexPathValue = [value patchIndexPathValue];
  _connected = patchIndexPathValue != nil && !patchIndexPathValue.enginePatchIndexPath.empty();

  [self _updateConnectionImage];
}

- (void)onPortsChange
{
  _imageView = [[DEImageView alloc] initWithFrame:NSZeroRect];
  _row.values = @[ _imageView ];
}

- (void)onPortBindingsChange
{
  [self _updateConnectionImage];
}

- (void)_updateConnectionImage
{
  const BOOL bound = self.bindingInfo.isBound;
  const BOOL delegated = self.bindingInfo.isDelegated;
  NSColor *const color = diamond::inspector::palette::connectionIcon(bound, delegated);

  NSImageSymbolConfiguration *const config =
    [[NSImageSymbolConfiguration configurationWithPointSize:16.
                                                     weight:NSFontWeightRegular
                                                      scale:NSImageSymbolScaleSmall]
      configurationByApplyingConfiguration:[NSImageSymbolConfiguration configurationWithPaletteColors:@[ color ]]];

  _imageView.image = [[NSImage imageWithSystemSymbolName:@"personalhotspot"
                                accessibilityDescription:@"connection"] imageWithSymbolConfiguration:config];

  // Fade when no connection value.
  _imageView.alphaValue = _connected ? 1. : .5;
}

@end
