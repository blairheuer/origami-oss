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

#import "DEAssetManagerView.h"

#import <DYDesktop/DYContainerView+Subclass.h>
#import <DYDesktop/DYLabel.h>
#import <DYDesktop/DYPushButton.h>
#import <Model/DEResourceInfo.h>
#import <Model/DEResourceInfo+Utils.h>
#import <OrigamiStyles/NSColor+DEColors.h>
#import <OrigamiStyles/NSFont+DEFonts.h>
#import <DiamondPreferences/DEPreferences.h>
#import <Utils/NSArray+DAdditions.h>

#import "DEAssetManagerConstants.h"
#import "DEAssetManagerDetailsView.h"
#import "DEResourceUsage.h"

@implementation DEAssetManagerView {
  __weak id<DEAssetManagerViewDelegate> _delegate;
  NSArray<DEResourceInfo *> *_selectedAssets;

  DYContainer *_contentContainerContainer;
  DEAssetManagerDetailsView *_detailsView;
  DYNode *_detailsViewNode;
  DYLabel *_totalSizeTextField;
  DYLabel *_numberOfAssetsTextField;
  DYLabel *_graphSizeTextField;
  DYLabel *_documentNameTextField;
  DYPushButton *_replaceButton;
  DYPushButton *_revealInFinderButton;
  DYPushButton *_exportButton;
}

- (instancetype)initWithDelegate:(nullable id<DEAssetManagerViewDelegate>)delegate
                       tableView:(NSView *)tableView
                     detailsView:(NSView *)detailsView
{
  self = [super initWithFrame:CGRectZero];
  if (!self) {
    return nil;
  }
  _delegate = delegate;

  [self setupViews];
  [self _configureTableView:tableView];

  _detailsView = (DEAssetManagerDetailsView *)detailsView;
  _detailsView.backgroundColor = [NSColor deDarkWash];
  _detailsViewNode = [[DYNode alloc] initWithView:_detailsView];
  _detailsViewNode.size = [DYSize W:DYDimension.Auto H:DYDimension.Grow];
  [_contentContainerContainer addChild:_detailsViewNode];

  return self;
}

- (void)setupViews
{
  self.root.direction = DYContainerDirectionVertical;
  self.rootView.backgroundColor = [NSColor deDarkWash];

  self.window.opaque = NO;
  self.backgroundColor = [NSColor deDarkWash];

  [self _configureContent];
  [self _configureFooter];
}

- (void)_configureContent
{
  _contentContainerContainer = [DYContainer newWithView:[DYView new]];
  _contentContainerContainer.direction = DYContainerDirectionHorizontal;
  _contentContainerContainer.size = [DYSize W:[DYDimension Percentage:100] H:DYDimension.Grow];
  _contentContainerContainer.margins = [DYEdgeInsets T:1 R:0 B:1 L:0];
  [self.root addChild:_contentContainerContainer];
}

- (void)_configureTableView:(NSView *)tableView
{
  // The table lays out its own subviews; its node only sizes it.
  DYNode *const tableNode = [[DYNode alloc] initWithView:(id<DYViewProtocol>)tableView];
  tableNode.size = [DYSize Same:[DYDimension Grow]];
  [_contentContainerContainer addChild:tableNode];
}

- (void)_configureFooter
{
  // Footer Container.
  DYView *footerView = [DYView new];
  footerView.backgroundColor = [NSColor deAssetManagerFooter];
  DYContainer *footerContainer = [DYContainer newWithView:footerView];
  footerContainer.direction = DYContainerDirectionHorizontal;
  footerContainer.size = [DYSize W:[DYDimension Percentage:100] H:[DYDimension Fixed:kDEAssetManagerFooterHeight]];
  footerContainer.paddings = [DYEdgeInsets T:0 R:kDEAssetManagerSpacing B:0 L:kDEAssetManagerSpacing];
  footerContainer.horizontalSpacing = DYSpacing.Between;

  [self.root addChild:footerContainer];

  // Footer Info view (on the left).
  DYContainer *footerInfoContainer = [DYContainer newWithView:[DYView new]];
  footerInfoContainer.alignment = DYAlignmentLeft;
  footerInfoContainer.direction = DYContainerDirectionHorizontal;
  footerInfoContainer.size = [DYSize W:DYDimension.Auto H:[DYDimension Fixed:kDEAssetManagerFooterHeight]];
  [footerContainer addChild:footerInfoContainer];

  // Footer Buttons area (on the right).
  DYContainer *footerButtonsContainer = [DYContainer newWithView:[DYView new]];
  footerButtonsContainer.size = [DYSize W:DYDimension.Auto H:[DYDimension Fixed:kDEAssetManagerFooterHeight]];
  footerButtonsContainer.direction = DYContainerDirectionHorizontal;
  footerButtonsContainer.alignment = DYAlignmentRight;
  [footerContainer addChild:footerButtonsContainer];

  // Total Document Size Label.
  _totalSizeTextField = [[DYLabel alloc] initWithAttributedString:[NSAttributedString new]];
  DYNode *sizeNode = [DYNode newWithView:_totalSizeTextField];
  sizeNode.margins = [DYEdgeInsets Right:5.];
  [footerInfoContainer addChild:sizeNode];

  // Number of Assets Label.
  _numberOfAssetsTextField = [[DYLabel alloc] initWithAttributedString:[NSAttributedString new]];
  DYNode *assetsNode = [DYNode newWithView:_numberOfAssetsTextField];
  [footerInfoContainer addChild:assetsNode];

  [footerInfoContainer addChild:[self _footerSeparator]];

  // Graph Size Label.
  _graphSizeTextField = [[DYLabel alloc] initWithAttributedString:[NSAttributedString new]];
  DYNode *graphSizeNode = [DYNode newWithView:_graphSizeTextField];
  [footerInfoContainer addChild:graphSizeNode];

  [footerInfoContainer addChild:[self _footerSeparator]];

  // Document Name Label.
  _documentNameTextField = [[DYLabel alloc] initWithAttributedString:[NSAttributedString new]];
  DYNode *documentNameNode = [DYNode newWithView:_documentNameTextField];
  [footerInfoContainer addChild:documentNameNode];

  // Export button.
  _exportButton = [DYPushButton new];
  _exportButton.title = NSLocalizedString(@"Export\u2026", @"Label for Asset Manager export button.");
  _exportButton.target = self;
  _exportButton.action = @selector(_exportClicked:);
  _exportButton.enabled = NO;
  DYNode *exportButtonNode = [DYNode newWithView:_exportButton];
  exportButtonNode.size = [DYSize Same:DYDimension.Auto];
  exportButtonNode.margins = [DYEdgeInsets Left:12];
  [footerButtonsContainer addChild:exportButtonNode];

  // Show in finder button
  _revealInFinderButton = [DYPushButton new];
  _revealInFinderButton.title =
    NSLocalizedString(@"Show in Finder", @"Label for show in finder button in asset manager");
  _revealInFinderButton.target = self;
  _revealInFinderButton.action = @selector(_showInFinderClicked:);
  _revealInFinderButton.enabled = NO;
  DYNode *finderButtonNode = [DYNode newWithView:_revealInFinderButton];
  finderButtonNode.size = [DYSize Same:DYDimension.Auto];
  finderButtonNode.margins = [DYEdgeInsets Left:kDEAssetManagerSpacing];
  [footerButtonsContainer addChild:finderButtonNode];

  // Replace button.
  _replaceButton = [DYPushButton new];
  _replaceButton.title = NSLocalizedString(@"Replace With\u2026", @"Label for Asset Manager replace button.");
  _replaceButton.target = self;
  _replaceButton.action = @selector(_replaceClicked:);
  _replaceButton.enabled = NO;
  DYNode *replaceButtonNode = [DYNode newWithView:_replaceButton];
  replaceButtonNode.size = [DYSize Same:DYDimension.Auto];
  replaceButtonNode.margins = [DYEdgeInsets Left:12];
  [footerButtonsContainer addChild:replaceButtonNode];
}

#pragma mark - Setters

- (void)setTotalDocumentSize:(NSString *)documentSize
{
  NSAttributedString *attributeString =
    [[NSAttributedString alloc] initWithString:documentSize
                                    attributes:@{
                                      NSForegroundColorAttributeName : [NSColor deTextPrimary],
                                      NSFontAttributeName : [NSFont fbeAssetManagerTotalDocumentSizeText]
                                    }];
  [_totalSizeTextField setAttributedString:attributeString];
}

- (void)setTotalNumberOfAssets:(NSString *)numberOfAssets
{
  NSAttributedString *attributeString =
    [[NSAttributedString alloc] initWithString:numberOfAssets
                                    attributes:@{
                                      NSForegroundColorAttributeName : [NSColor deTextSecondary],
                                      NSFontAttributeName : [NSFont fbeAssetManagerFooterInfoText]
                                    }];
  [_numberOfAssetsTextField setAttributedString:attributeString];
}

- (void)setGraphFileSize:(NSString *)graphFileSize
{
  NSAttributedString *attributeString =
    [[NSAttributedString alloc] initWithString:graphFileSize
                                    attributes:@{
                                      NSForegroundColorAttributeName : [NSColor deTextSecondary],
                                      NSFontAttributeName : [NSFont fbeAssetManagerFooterInfoText]
                                    }];
  [_graphSizeTextField setAttributedString:attributeString];
}

- (void)setDocumentName:(NSString *)documentName
{
  NSAttributedString *attributeString =
    [[NSAttributedString alloc] initWithString:documentName
                                    attributes:@{
                                      NSForegroundColorAttributeName : [NSColor deTextSecondary],
                                      NSFontAttributeName : [NSFont fbeAssetManagerFooterInfoText]
                                    }];
  [_documentNameTextField setAttributedString:attributeString];
}

#pragma mark - Actions

- (void)setSelectedAssets:(NSArray<DEResourceInfo *> *)assets
{
  _selectedAssets = assets.copy;
  _replaceButton.enabled = NO;
  _revealInFinderButton.enabled = NO;
  _exportButton.enabled = NO;

  if (assets.count == 1 && assets.firstObject.type != DEResourceTypeScript) {
    // Initially, allowing single replacements only. Also, JavaScript replacement
    // requires additional logic to alter the associated patch(es).
    // So we are blocking script replacement here.
    if (DEResourceUsage *resourceUsage = [_delegate resourceUsageForOpaque:assets.firstObject.opaque]) {
      _replaceButton.enabled = resourceUsage.type == DEUsageTypeDocumentPortValue ? YES : NO;
      _revealInFinderButton.enabled = _replaceButton.enabled;
    }
  }

  // Enable export if at least one selected asset has a valid file URL.
  if (assets.count > 0) {
    BOOL hasExportableAssets = [assets any:^BOOL(DEResourceInfo *asset) {
      return (nil != asset.urlsForType[@(DEResourceInfoURLTypeFile)]);
    }];
    _exportButton.enabled = hasExportableAssets;
  }

  if (assets.count > 0) {
    _detailsViewNode.size = [DYSize W:[DYDimension Fixed:kDEAssetManagerDetailsWidth] H:[DYDimension Percentage:100]];
    [self needsLayout];
  } else {
    _detailsViewNode.size = [DYSize W:[DYDimension Fixed:0] H:[DYDimension Percentage:100]];
    [self needsLayout];
  }
}

- (void)_replaceClicked:(NSButton *)sender
{
  if (_selectedAssets.count == 0) {
    return;
  }
  [_delegate assetManagerViewClickedReplace:_selectedAssets.firstObject];
}

- (void)_showInFinderClicked:(NSButton *)sender
{
  DEResourceInfo *const info = _selectedAssets.firstObject;
  NSURL *const fileURL = info.urlsForType[@(DEResourceInfoURLTypeFile)];
  if (!fileURL) {
    NSBeep();
    return;
  }
  [[NSWorkspace sharedWorkspace] activateFileViewerSelectingURLs:@[ fileURL ]];
}

- (void)_exportClicked:(NSButton *)sender
{
  if (_selectedAssets.count == 0) {
    return;
  }
  [_delegate assetManagerViewClickedExport:_selectedAssets];
}

#pragma mark - Helpers

- (DYNode *)_footerSeparator
{
  DYLabel *separator = [[DYLabel alloc] initWithAttributedString:[NSAttributedString new]];
  NSAttributedString *attributeString =
    [[NSAttributedString alloc] initWithString:@"|"
                                    attributes:@{
                                      NSForegroundColorAttributeName : [NSColor deTextTertiary],
                                      NSFontAttributeName : [NSFont fbeAssetManagerFooterInfoText]
                                    }];
  [separator setAttributedString:attributeString];
  DYNode *separaterNode = [DYNode newWithView:separator];
  separaterNode.margins = [DYEdgeInsets T:0 R:2 B:0 L:2];
  return separaterNode;
}

- (void)configureTextView:(NSTextView *)textView withAttributedString:(NSAttributedString *)attributedString
{
  textView.textStorage.attributedString = attributedString;
  textView.selectable = NO;
  textView.editable = NO;
  textView.drawsBackground = NO;
}

@end
