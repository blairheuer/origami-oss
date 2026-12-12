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

#import "DEFontsView.h"

#import <DYDesktop/DYContainerView+Subclass.h>
#import <DYDesktop/DYImageView.h>
#import <DYDesktop/DYLabel.h>
#import <DYDesktop/DYProgressIndicator.h>
#import <DYDesktop/DYPushButton.h>
#import <DYDesktop/DYView.h>
#import <OrigamiStyles/NSColor+DEColors.h>

#import "DEFontsConstants.h"

@implementation DEFontsView {
  __weak id<DEFontsViewDelegate> _delegate;
  DYPushButton *_scanButton;
  DYPushButton *_importButton;
  DYProgressIndicator *_spinner;
}

- (instancetype)initWithDelegate:(nullable id<DEFontsViewDelegate>)delegate tableView:(NSView *)tableView
{
  self = [super initWithFrame:CGRectZero];
  if (!self) {
    return nil;
  }
  _delegate = delegate;
  [self _setupViewsWithTableView:tableView];
  return self;
}

- (void)_setupViewsWithTableView:(NSView *)tableView
{
  self.root.direction = DYContainerDirectionVertical;
  self.rootView.backgroundColor = [NSColor controlBackgroundColor];
  self.backgroundColor = [NSColor controlBackgroundColor];

  [self _configureWarningHeader];
  DYNode *const tableNode = [DYNode newWithView:(id<DYViewProtocol>)tableView];
  tableNode.size = [DYSize Same:[DYDimension Grow]];
  [self.root addChild:tableNode];
  [self _configureFooter];
}

- (void)_configureWarningHeader
{
  DYView *const headerView = [DYView new];
  // Subtle yellow banner so the licensing warning stands out against the white surface.
  headerView.backgroundColor = [[NSColor systemYellowColor] colorWithAlphaComponent:0.12];
  DYContainer *const headerContainer = [DYContainer newWithView:headerView];
  headerContainer.direction = DYContainerDirectionHorizontal;
  headerContainer.alignment = DYAlignmentLeft; // left-aligned, vertically centered
  // Auto height so the banner hugs the text (centered on one line, growing to two on resize) rather
  // than floating in a fixed-height band.
  headerContainer.size = [DYSize W:[DYDimension Percentage:100] H:DYDimension.Auto];
  headerContainer.paddings = [DYEdgeInsets T:kDEFontsSpacing R:kDEFontsSpacing B:kDEFontsSpacing L:kDEFontsSpacing];
  [self.root addChild:headerContainer];

  // Tint the SF Symbol yellow via the symbol configuration so the DYImageView needs no template
  // tinting (and no unsafe cast of a plain NSImageView into DYLayout).
  NSImageSymbolConfiguration *const sizeConfig =
    [NSImageSymbolConfiguration configurationWithPointSize:kDEFontsWarningIconPointSize weight:NSFontWeightRegular];
  NSImageSymbolConfiguration *const colorConfig =
    [NSImageSymbolConfiguration configurationWithHierarchicalColor:[NSColor systemYellowColor]];
  NSImage *const iconImage =
    [[NSImage imageWithSystemSymbolName:@"exclamationmark.triangle.fill"
               accessibilityDescription:@"Font licensing warning"]
      imageWithSymbolConfiguration:[sizeConfig configurationByApplyingConfiguration:colorConfig]]
    ?: [NSImage new];
  DYImageView *const iconView = [DYImageView new];
  iconView.image = iconImage;
  DYNode *const iconNode = [DYNode newWithView:iconView];
  iconNode.size = [DYSize W:[DYDimension Fixed:kDEFontsStatusIconColWidth] H:DYDimension.Auto];
  iconNode.margins = [DYEdgeInsets Right:kDEFontsSpacing];
  [headerContainer addChild:iconNode];

  NSAttributedString *const warningText = [[NSAttributedString alloc]
    initWithString:
      NSLocalizedString(
        @"Only embed fonts whose license permits redistribution. By embedding a font you confirm you have the right to include it in this prototype.",
        @"Fonts drawer licensing warning")
        attributes:@{
          NSForegroundColorAttributeName : [NSColor deTextSecondary],
          NSFontAttributeName : [NSFont systemFontOfSize:kDEFontsWarningLabelFontSize],
        }];
  DYLabel *const label = [[DYLabel alloc] initWithAttributedString:warningText];
  label.useSingleLineMode = NO;
  label.maxNumberOfLines = 3;
  label.lineBreakMode = NSLineBreakByWordWrapping;
  label.enableTruncation = YES;
  DYNode *const labelNode = [DYNode newWithView:label];
  labelNode.size = [DYSize W:DYDimension.Grow H:DYDimension.Auto];
  [headerContainer addChild:labelNode];
}

- (void)_configureFooter
{
  DYView *const footerView = [DYView new];
  footerView.backgroundColor = [NSColor deAssetManagerFooter];
  DYContainer *const footerContainer = [DYContainer newWithView:footerView];
  footerContainer.direction = DYContainerDirectionHorizontal;
  footerContainer.size = [DYSize W:[DYDimension Percentage:100] H:[DYDimension Fixed:kDEFontsFooterHeight]];
  footerContainer.paddings = [DYEdgeInsets T:0 R:kDEFontsSpacing B:0 L:kDEFontsSpacing];
  footerContainer.alignment = DYAlignmentRight;
  [self.root addChild:footerContainer];

  _spinner = [DYProgressIndicator new];
  _spinner.style = NSProgressIndicatorStyleSpinning;
  _spinner.indeterminate = YES;
  _spinner.displayedWhenStopped = NO;
  _spinner.controlSize = NSControlSizeSmall;
  DYNode *const spinnerNode = [DYNode newWithView:_spinner];
  spinnerNode.size = [DYSize Same:[DYDimension Fixed:kDEFontsSpinnerSize]];
  spinnerNode.margins = [DYEdgeInsets Right:kDEFontsSpacing];
  [footerContainer addChild:spinnerNode];

  _scanButton = [DYPushButton new];
  _scanButton.title = NSLocalizedString(@"Scan for Fonts", @"Label for Fonts drawer scan button.");
  _scanButton.target = self;
  _scanButton.action = @selector(_scanClicked:);
  DYNode *const scanNode = [DYNode newWithView:_scanButton];
  scanNode.size = [DYSize Same:DYDimension.Auto];
  scanNode.margins = [DYEdgeInsets Left:kDEFontsSpacing];
  [footerContainer addChild:scanNode];

  _importButton = [DYPushButton new];
  _importButton.title = NSLocalizedString(@"Import Font…", @"Label for Fonts drawer import button.");
  _importButton.target = self;
  _importButton.action = @selector(_importClicked:);
  DYNode *const importNode = [DYNode newWithView:_importButton];
  importNode.size = [DYSize Same:DYDimension.Auto];
  importNode.margins = [DYEdgeInsets Left:kDEFontsSpacing];
  [footerContainer addChild:importNode];
}

- (void)setScanning:(BOOL)scanning
{
  _scanButton.enabled = !scanning;
  _importButton.enabled = !scanning;
  if (scanning) {
    [_spinner startAnimation:nil];
  } else {
    [_spinner stopAnimation:nil];
  }
}

- (void)_scanClicked:(NSButton *)sender
{
  [_delegate fontsViewClickedScan];
}

- (void)_importClicked:(NSButton *)sender
{
  [_delegate fontsViewClickedImport];
}

@end
