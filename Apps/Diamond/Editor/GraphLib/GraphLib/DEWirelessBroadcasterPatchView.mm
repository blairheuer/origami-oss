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

#import "DEWirelessBroadcasterPatchView.h"

#import <EditorLib/DEEditorFocus+Helpers.h>
#import <EditorLib/DEPatchViewLayout.h>
#import <EditorLib/DEStyle.h>
#import <EditorRemodel/DEEditorFocus.h>
#import <EditorUtils/NSBundle+ImageLoading.h>
#import <Model/DEPatchModel.h>
#import <Model/DEPatchModel+Classifications.h>
#import <Model/DEPatchModel+Utils.h>
#import <OrigamiStyles/DEColor.h>
#import <ViewUtils/DELayerUtils.h>

@interface DEWirelessBroadcasterPatchView ()

@end

/*
 +-------------------------------------------------+
 |               Broadcaster Name                  |
 +-----+-------------------------------------+-----+
 |  X  |  Value                              | ))) |
 +-----+-------------------------------------+-----+
 */

@implementation DEWirelessBroadcasterPatchView {
  NSImageView *_wirelessIconImageView;
}

- (void)setupViewsAndLayers
{
  [super setupViewsAndLayers];

  _wirelessIconImageView = [NSImageView new];
  [self addSubview:_wirelessIconImageView];
}

- (void)updatePatchIcon
{
  NSImage *icon = nil;
  if (deColorEnabled()) {
    if (self.patch.isGlobalWirelessBroadcaster) {
      icon = [NSImage imageWithSystemSymbolName:@"globe" accessibilityDescription:@"Global Broadcaster"];
    } else {
      icon = [NSImage imageWithSystemSymbolName:@"wave.3.right" accessibilityDescription:@"Local Broadcaster"];
    }
    icon =
      [icon imageWithSymbolConfiguration:[NSImageSymbolConfiguration configurationWithPointSize:16.
                                                                                         weight:NSFontWeightRegular]];
    // Also set the color with the image view tint.
    _wirelessIconImageView.contentTintColor = [NSColor secondaryLabelColor];
  } else {
    // NOTE: REMOVE THESE IMAGES WHEN DELETING THIS CODE.
    if (self.patch.isGlobalWirelessBroadcaster) {
      icon = [self.class bundleImageNamed:@"GlobalVariable"];
    } else {
      icon = [self.class bundleImageNamed:@"WirelessBroadcaster"];
    }
    // Make sure color is not set, in case changing from new colors back to old.
    _wirelessIconImageView.contentTintColor = nil;
  }
  _wirelessIconImageView.image = icon;
  [self updateAllViewContentsScale];
}

- (void)recreatePortsIfNecessary:(DEDefaultPatchViewLayout *)patchLayout
{
  // this patch doesn't show output ports regardless of if debugging preferences to hide are on
  [self recreateInputPortsIfNecessary:patchLayout];
}

- (void)mountPatch:(DEPatchInstance *)patch
{
  DSetterReturnIfEqualPointers_DOES_NOT_CHECK_OBJECT_EQUALITY_AND_SHOULD_RARELY_BE_USED(self.patch, patch);
  [super mountPatch:patch];
  [self updatePatchIcon];
}

- (void)remeasureTitleAndBackground:(DEDefaultPatchViewLayout *)patchLayout
{
  [super remeasureTitleAndBackground:patchLayout];
  _wirelessIconImageView.frame = patchLayout.wirelessImageFrame;
}

@end
