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

#import "DEAssetResourceUsageViewItem.h"

#import <DYDesktop/DYContainerView+Subclass.h>
#import <DesktopUIUtils/NSImage+Color.h>
#import <EditorLib/NSImage+LayerIcons.h>
#import <Model/DEPatchModel+Classifications.h>
#import <OrigamiStyles/NSColor+DEColors.h>

#import "DEAssetManagerConstants.h"

@implementation DEAssetResourceUsageViewItem {
  DYContainer *_componentNameContainer;
}

- (instancetype)init
{
  self = [super initWithFrame:NSZeroRect];
  if (!self) {
    return nil;
  }

  self.root.size = [DYSize W:[DYDimension Percentage:100.] H:DYDimension.Auto];
  self.root.margins = [DYEdgeInsets Bottom:2];
  self.root.paddings = [DYEdgeInsets Same:4.];
  self.root.direction = DYContainerDirectionVertical;
  self.root.alignment = DYAlignmentLeft;
  self.rootView.backgroundColor = [NSColor deAssetManagerAlternateRow];
  self.rootView.layer.cornerRadius = 6.;

  _componentNameContainer = [DYContainer newWithView:[DYView new]];
  _componentNameContainer.direction = DYContainerDirectionHorizontal;
  _componentNameContainer.size = [DYSize W:[DYDimension Percentage:100] H:[DYDimension Fixed:16]];
  _componentNameContainer.alignment = DYAlignmentLeft;

  // component icon
  _componentIconImageView = [[DYImageView alloc] initWithFrame:NSZeroRect];
  _componentIconImageView.imageScaling = NSImageScaleProportionallyDown;
  _componentIconImageView.image = [NSImage imageNamed:@"Icon-Gear-Artboard"];
  DYNode *imageNode = [[DYNode alloc] initWithView:_componentIconImageView];
  imageNode.size = [DYSize Same:[DYDimension Fixed:kDEAssetManagerIconWidth]];
  [_componentNameContainer addChild:imageNode];

  // component title
  _componentTitleField = [[DYLabel alloc] initWithAttributedString:[NSAttributedString new]];
  _componentTitleField.maxNumberOfLines = 1;
  _componentTitleField.backgroundColor = [NSColor clearColor];
  DYNode *titleNode = [[DYNode alloc] initWithView:_componentTitleField];
  titleNode.size = [DYSize Same:DYDimension.Auto];
  titleNode.margins = [DYEdgeInsets Left:4];
  [_componentNameContainer addChild:titleNode];

  [self.root addChild:_componentNameContainer];
  return self;
}

- (BOOL)wantsUpdateLayer
{
  return YES;
}

- (void)updateLayer
{
  [super updateLayer];
  self.layer.backgroundColor = [NSColor deAssetManagerAlternateRow].CGColor;
}

- (void)createSubpatchDetailWithName:(NSString *)name icon:(NSImage *)icon
{
  DYContainer *componentUsageContainer = [DYContainer newWithView:[DYView new]];
  componentUsageContainer.size = [DYSize W:[DYDimension Percentage:100] H:[DYDimension Fixed:20]];
  componentUsageContainer.alignment = DYAlignmentLeft;
  componentUsageContainer.direction = DYContainerDirectionHorizontal;

  // arrow indent icon
  DYImageView *arrowIndentIcon = [DYImageView new];
  arrowIndentIcon.imageScaling = NSImageScaleProportionallyDown;
  arrowIndentIcon.image = [NSImage imageNamed:@"union_arrow"];
  DYNode *arrowNode = [[DYNode alloc] initWithView:arrowIndentIcon];
  arrowNode.size = [DYSize Same:[DYDimension Fixed:12.]];
  arrowNode.margins = [DYEdgeInsets Left:7];
  [componentUsageContainer addChild:arrowNode];

  // usage type icon
  DYImageView *usageTypeIconImageView = [DYImageView new];
  usageTypeIconImageView.imageScaling = NSImageScaleProportionallyDown;
  usageTypeIconImageView.image = icon;
  DYNode *iconNode = [[DYNode alloc] initWithView:usageTypeIconImageView];
  iconNode.size = [DYSize Same:[DYDimension Fixed:kDEAssetManagerIconWidth]];
  iconNode.margins = [DYEdgeInsets T:5. R:0 B:0 L:2];
  [componentUsageContainer addChild:iconNode];

  // usage type title
  DYLabel *componentDetailTitleField = [[DYLabel alloc]
    initWithAttributedString:[[NSAttributedString alloc]
                               initWithString:name
                                   attributes:@{NSForegroundColorAttributeName : [NSColor deTextSecondary]}]];
  componentDetailTitleField.maxNumberOfLines = 1;
  componentDetailTitleField.backgroundColor = [NSColor clearColor];
  DYNode *titleNode = [[DYNode alloc] initWithView:componentDetailTitleField];
  titleNode.margins = [DYEdgeInsets T:5 R:0 B:0 L:4];
  titleNode.size = [DYSize W:DYDimension.Auto H:DYDimension.Auto];
  [componentUsageContainer addChild:titleNode];

  [self.root addChild:componentUsageContainer];
}

- (void)setResourceUsageContainer:(DEPatchContainer *)container
{
  [_componentTitleField
    setAttributedString:[[NSAttributedString alloc]
                          initWithString:container.name
                              attributes:@{NSForegroundColorAttributeName : [NSColor deTextSecondary]}]];
  const CGFloat scale = [[NSScreen mainScreen] backingScaleFactor];
  NSImage *headerIcon = [NSImage de_imageForPatchContainer:container
                                              systemLookup:nil
                                                 inContext:DEPreviewContextPatch
                                                     scale:scale];
  if (container.isRoot) {
    headerIcon = [NSImage imageNamed:@"toolbar_graph"];
  }

  if (container.isLocalComponent) {
    headerIcon = [headerIcon replaceWithColor:[NSColor fbeLocalComponentIconColor]];
  } else {
    headerIcon = [headerIcon replaceWithColor:[NSColor fbeSidebarIconPreviewTintColor]];
  }
  _componentIconImageView.image = headerIcon;

  for (DEPatchInstance *subpatch in container.patchGraph.patches) {
    NSImage *icon = [NSImage de_imageForPatchInstance:subpatch
                                         systemLookup:nil
                                            inContext:DEPreviewContextLayer
                                                scale:scale];
    NSData *iconData = [icon TIFFRepresentation];
    // Icon will be blank if the asset is in the patch graph. In this case, show the patch graph icon.
    NSData *blankIconData = [[NSImage de_blankLayerPreviewIconInContext:DEPreviewContextLayer] TIFFRepresentation];
    if (blankIconData && iconData) {
      if ([blankIconData isEqualToData:iconData]) {
        icon = [NSImage imageNamed:@"toolbar_graph"];
      }
    }
    icon = [icon replaceWithColor:[NSColor fbeSidebarIconPreviewTintColor]];
    [self createSubpatchDetailWithName:subpatch.name icon:icon];
  }
}

@end
