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

#import "DEStickerSheetDesignSetView.h"

#import <DEReportObjC/DEReportObjC.h>
#import <DYDesktop/DYLabel.h>
#import <DYLayout/DYLayout.h>

#import "DEStickerSheetComponent.h"
#import "DEStickerSheetDesignSet.h"

static const CGSize kDefaultPreviewSize = {50, 50};

@implementation DEStickerSheetDesignSetView {
  // We need a separate design set instance for each appearance as they render side by side
  NSMutableDictionary<NSAppearanceName, DEStickerSheetDesignSet *> *_designSetsByAppearance;
}

// Defines what appearances we render design sets in
static NSArray<NSAppearanceName> *_supportedAppearances()
{
  static NSArray<NSAppearanceName> *appearances = nil;
  static dispatch_once_t onceToken;
  dispatch_once(&onceToken, ^{
    appearances = @[ NSAppearanceNameAqua, NSAppearanceNameDarkAqua ];
  });
  return appearances;
}

- (instancetype)initWithFrame:(CGRect)frame designSet:(DEStickerSheetDesignSet *)designSet
{
  self = [super initWithFrame:frame];
  if (self) {
    _designSetsByAppearance = [NSMutableDictionary dictionary];
    for (NSAppearanceName appearance in _supportedAppearances()) {
      // Store a copy of our design system for each appearance
      _designSetsByAppearance[appearance] = [designSet copy];
    }
    [self _configureDesignSetViews];
  }
  return self;
}

- (void)_configureDesignSetViews
{
  /*
   Here, we build up a horizontal stack and each child is a vertical stack
   that renders our design set with a specified appearance
   */
  _layoutNode = [DYContainer newWithView:self];
  _layoutNode.direction = DYContainerDirectionHorizontal;
  _layoutNode.horizontalSpacing = [DYSpacing Fixed:4];
  // Enumerate our appearances and build up a vertical stack of controls
  for (NSAppearanceName appearance in _supportedAppearances()) {
    DYView *const view = [[DYView alloc] initWithFrame:self.bounds];
    view.backgroundColor = NSColor.windowBackgroundColor;
    view.appearance = [NSAppearance appearanceNamed:appearance];
    auto layout = [DYContainer newWithView:view];
    // Grow in all directions (could use Auto for height here too)
    layout.size = [DYSize W:[DYDimension Grow] H:[DYDimension Grow]];
    layout.direction = DYContainerDirectionVertical;
    layout.verticalSpacing = [DYSpacing Fixed:2];
    layout.paddings = [DYEdgeInsets Same:4];
    // Enumerate controls and build up subviews
    DEStickerSheetDesignSet *const designSet = _designSetsByAppearance[appearance];
    for (DEStickerSheetComponent *const component in designSet.components) {
      NSAttributedString *const title = [[NSAttributedString alloc] initWithString:component.name];
      DYLabel *const titleLabel = [[DYLabel alloc] initWithAttributedString:title];
      [view addSubview:titleLabel];
      auto labelNode = [DYNode newWithView:titleLabel];
      labelNode.size = [DYSize W:DYDimension.Grow H:DYDimension.Auto];
      [layout addChild:labelNode];
      __kindof DEView *const componentView = component.makeComponent(component);
      DEReportMustFixIfNil(componentView, @"Failed to get a component instance for %@", component.name);
      // First, size from our model if we have a custom size
      CGSize componentSize = component.customPreviewSize;
      if (CGSizeEqualToSize(componentSize, CGSizeZero)) {
        // Try to let the view size itself for us
        componentSize = [componentView fittingSize];
        if (CGSizeEqualToSize(componentSize, CGSizeZero)) {
          // Fallback to an arbitrary preview size
          componentSize = kDefaultPreviewSize;
        }
      }
      componentView.frame = {.size = componentSize};
      [view addSubview:componentView];
      DYNode *const node = [DYNode newWithView:componentView];
      node.size = [DYSize fromCGSize:componentSize];
      node.margins = [DYEdgeInsets Bottom:10];
      [layout addChild:node];
    }
    // Add our new view to the horizontal stack
    [_layoutNode addChild:layout];
    [self addSubview:view];
  }
}

@end
