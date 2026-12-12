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

#import "DEAssetManagerViewController.h"

#import <DYDesktop/DYContainerView+Subclass.h>
#import <EditorAnalytics/DEAnalytics.h>
#import <EditorAnalytics/DEFalcoAnalytics.h>
#import <EditorLib/DEHUDTableController.h>
#import <EditorUtils/NSURL+ContentTypes.h>
#import <Model/DEResourceInfo.h>
#import <Model/DIdentifierMutableDictionary.h>
#import <Model/DEResourceInfo+Utils.h>
#import <DiamondPreferences/DEPreferences.h>
#import <QuickLookUI/QuickLookUI.h>
#import <Utils/DDefines.h>
#import <Utils/DESafeAccess.h>
#import <Utils/NSArray+DAdditions.h>
#import <Utils/NSString+DAdditions.h>

#import "DEAssetManagerConstants.h"
#import "DEAssetManagerDetailsViewController.h"
#import "DEAssetManagerImageFetcher.h"
#import "DEAssetManagerView.h"
#import "DEAssetOperationsCoordinator.h"
#import "DEResourceUsage.h"

#pragma mark - DEAssetManagerQLPreviewItem

@interface DEAssetManagerQLPreviewItem : NSObject <QLPreviewItem>
D_INIT_AND_NEW_UNAVAILABLE
@property (nullable, nonatomic, readonly) NSURL *previewItemURL;
@property (nullable, nonatomic, readonly) NSString *previewItemTitle;
- (instancetype)initWithResourceInfo:(DEResourceInfo *)resource;
@end

@implementation DEAssetManagerQLPreviewItem

- (instancetype)initWithResourceInfo:(DEResourceInfo *)resource
{
  self = [super init];
  if (self) {
    _previewItemURL = resource.urlsForType[@(DEResourceInfoURLTypeFile)];
    _previewItemTitle = resource.name;
  }
  return self;
}

@end

#pragma mark - DEAssetManagerViewController

static NSUserInterfaceItemIdentifier const kDEAssetThumbnailColumn = @"thumbnail";
static NSUserInterfaceItemIdentifier const kDEAssetNameColumn = @"name";
static NSUserInterfaceItemIdentifier const kDEAssetKindColumn = @"kind";
static NSUserInterfaceItemIdentifier const kDEAssetSizeColumn = @"size";
static NSUserInterfaceItemIdentifier const kDEAssetSourceColumn = @"source";
static NSString *const kDEAssetSourceLocal = @"local";
static NSString *const kDEAssetSourceOther = @"other";

static NSArray<DEResourceInfo *> *_assetsOfRows(NSArray<DEHUDTableRow *> *rows)
{
  return [rows map:^id _Nullable(DEHUDTableRow *row) {
    return DESafeCastToClass(row.representedObject, DEResourceInfo);
  }];
}

static DEHUDTableConfiguration *_assetTableConfiguration()
{
  return [[DEHUDTableConfiguration alloc]
       initWithColumns:@[
         [DEHUDTableColumn columnWithIdentifier:kDEAssetThumbnailColumn
                                          title:@""
                                          width:28
                                          style:DEHUDTableColumnStyleImage],
         [DEHUDTableColumn columnWithIdentifier:kDEAssetNameColumn
                                          title:NSLocalizedString(@"Name", @"Assets table column")
                                          width:240
                                          style:DEHUDTableColumnStyleText],
         [DEHUDTableColumn columnWithIdentifier:kDEAssetSizeColumn
                                          title:NSLocalizedString(@"Size", @"Assets table column")
                                          width:80
                                          style:DEHUDTableColumnStyleMetric],
         [DEHUDTableColumn columnWithIdentifier:kDEAssetKindColumn
                                          title:NSLocalizedString(@"Kind", @"Assets table column")
                                          width:130
                                          style:DEHUDTableColumnStyleName],
         [DEHUDTableColumn columnWithIdentifier:kDEAssetSourceColumn
                                          title:NSLocalizedString(@"Source", @"Assets table column")
                                          width:150
                                          style:DEHUDTableColumnStyleName],
       ]
       checklistColumn:kDEAssetSourceColumn
              itemNoun:NSLocalizedString(@"Sources", @"Assets table checklist noun")
    emptyChecklistText:NSLocalizedString(@"Assets appear here", @"Assets table empty checklist")
          filterColumn:kDEAssetNameColumn
        flexibleColumn:kDEAssetNameColumn
             emptyText:NSLocalizedString(@"Images, videos, sounds and other files this document uses appear here.",
                                         @"Assets table empty text")
            showsClear:NO];
}

@interface DEAssetManagerViewController () <DEAssetManagerViewDelegate,
                                            QLPreviewingController,
                                            QLPreviewPanelDataSource,
                                            QLPreviewPanelDelegate>
@property (strong) DEAssetManagerView *view;
@property (strong) QLPreviewPanel *previewPanel;
@end

@implementation DEAssetManagerViewController {
  __weak id<DEAssetManagerViewControllerDelegate> _delegate;
  NSArray<DEResourceInfo *> *_localAssets;
  NSArray<DEResourceInfo *> *_otherAssets;
  DEAssetManagerToastView *_toastView;

  DEAssetManagerImageFetcher *_imageFetcher;
  DEAssetManagerDetailsViewController *_detailsViewController;

  DEHUDTableController *_tableController;
  NSArray<DEResourceInfo *> *_selectedAssets;
  /// The rows shown now, by asset, for previews that finish loading after a reload.
  DIdentifierMutableDictionary<DEHUDTableRow *> *_rowsByAsset;

  DEAssetOperationsCoordinator *_operationsCoordinator;
}

@dynamic view;

- (instancetype)initWithDelegate:(id<DEAssetManagerViewControllerDelegate>)delegate
{
  self = [super initWithNibName:nil bundle:nil];
  if (!self) {
    return nil;
  }
  _delegate = delegate;
  _imageFetcher = [[DEAssetManagerImageFetcher alloc]
    initWithMaxImageResolution:kDEAssetManagerDetailViewImageViewWidth * [[NSScreen mainScreen] backingScaleFactor]];
  _selectedAssets = @[];
  _rowsByAsset = [DIdentifierMutableDictionary new];
  _tableController = [[DEHUDTableController alloc] initWithConfiguration:_assetTableConfiguration()];
  auto __weak weakSelf = self;
  _tableController.onSelectRows = ^(NSArray<DEHUDTableRow *> *rows) {
    [weakSelf _showDetailsOfAssets:_assetsOfRows(rows)];
  };
  _tableController.onDragRows = ^(NSArray<DEHUDTableRow *> *rows, NSPasteboard *pasteboard) {
    [DEResourceInfo writeResourceInfos:_assetsOfRows(rows) toPasteboard:pasteboard];
  };
  // Previews load only for rows on screen, and a row that scrolls away stops waiting for its preview.
  _tableController.onShowRow = ^(DEHUDTableRow *row) {
    [weakSelf _fetchPreviewOfRow:row];
  };
  DEAssetManagerImageFetcher *const imageFetcher = _imageFetcher;
  _tableController.onHideRow = ^(DEHUDTableRow *row) {
    if (DEResourceInfo *const resource = DESafeCastToClass(row.representedObject, DEResourceInfo)) {
      [imageFetcher cancelFetchFromResource:resource];
    }
  };

  _operationsCoordinator =
    [[DEAssetOperationsCoordinator alloc] initWithToastBlock:^(NSString *message, BOOL isSuccess) {
      [weakSelf presentToastWithMessage:message
                                   type:isSuccess ? DEAssetManagerToastTypeSuccess : DEAssetManagerToastTypeError];
    }];

  return self;
}

- (void)loadView
{
  _detailsViewController = [DEAssetManagerDetailsViewController new];

  [self addChildViewController:_tableController];
  self.view = [[DEAssetManagerView alloc] initWithDelegate:self
                                                 tableView:_tableController.view
                                               detailsView:_detailsViewController.view];
  self.view.autoresizingMask = NSViewWidthSizable | NSViewHeightSizable;
  [self _configureToast];
}

- (void)_configureToast
{
  _toastView = [DEAssetManagerToastView new];
  _toastView.root.size = [DYSize W:DYDimension.Grow H:[DYDimension Fixed:kDEAssetManagerToastViewHeight]];
  _toastView.root.origin = [DYPosition X:0 Y:-kDEAssetManagerFooterHeight alignment:DYAlignmentBottom];
  [self.view.root addChild:_toastView.root];
}

#pragma mark - Actions

- (void)reloadDataWithLocalAssets:(NSArray<DEResourceInfo *> *)localAssets
                      otherAssets:(NSArray<DEResourceInfo *> *)otherAssets
{
  _localAssets = localAssets.copy;
  _otherAssets = otherAssets.copy;

  NSMutableArray<DEHUDTableRow *> *const rows = [NSMutableArray array];
  for (DEResourceInfo *resource in _localAssets) {
    [rows addObject:[self _rowForResource:resource source:kDEAssetSourceLocal]];
  }
  for (DEResourceInfo *resource in _otherAssets) {
    [rows addObject:[self _rowForResource:resource source:kDEAssetSourceOther]];
  }
  _rowsByAsset = [DIdentifierMutableDictionary new];
  for (DEHUDTableRow *row in rows) {
    _rowsByAsset[row.sequence] = row;
  }
  [_tableController replaceRows:rows];

  // The table keeps rows with the same asset selected; their assets are the reloaded ones, and gone ones drop out.
  DIdentifierMutableDictionary<DEHUDTableRow *> *const rowsByAsset = _rowsByAsset;
  [self _showDetailsOfAssets:[_selectedAssets map:^id _Nullable(DEResourceInfo *resource) {
          return DESafeCastToClass(rowsByAsset[resource.opaque].representedObject, DEResourceInfo);
        }]];
  [self.view setNeedsLayout:YES];
}

- (DEHUDTableRow *)_rowForResource:(DEResourceInfo *)resource source:(NSString *)source
{
  DEHUDTableRow *const row = [DEHUDTableRow new];
  row.sequence = resource.opaque;
  row.itemKey = source;
  row.itemName = [source isEqualToString:kDEAssetSourceLocal]
    ? NSLocalizedString(@"Added to this document", @"Assets table source of assets the designer added")
    : NSLocalizedString(@"Inside components", @"Assets table source of assets inside Origami components");
  const unsigned long long size = resource.fileSize.unsignedLongLongValue;
  row.cells = @{
    kDEAssetNameColumn : resource.name ?: @"",
    kDEAssetSourceColumn : row.itemName,
    kDEAssetKindColumn : [NSURL descriptionForUTType:resource.fileUTType] ?: @"",
    kDEAssetSizeColumn : [NSString stringFromBytes:size],
  };
  row.sortValues = @{kDEAssetSizeColumn : @(size)};
  row.image = [NSImage imageNamed:@"icon_document_small"];
  row.representedObject = resource;
  row.pasteboardWriter = [resource URLForType:DEResourceInfoURLTypeFile];
  return row;
}

- (void)_fetchPreviewOfRow:(DEHUDTableRow *)row
{
  DEResourceInfo *const resource = DESafeCastToClass(row.representedObject, DEResourceInfo);
  if (!resource) {
    return;
  }
  const DEIdentifier opaque = resource.opaque;
  auto __weak weakSelf = self;
  [_imageFetcher fetchImageFromResource:resource
            completionBlockOnMainThread:^(NSImage *_Nullable image) {
              [weakSelf _setPreview:image ofAsset:opaque];
            }];
}

- (void)_setPreview:(nullable NSImage *)image ofAsset:(DEIdentifier)opaque
{
  DEHUDTableRow *const row = _rowsByAsset[opaque];
  if (!image || !row) {
    return;
  }
  row.image = image;
  [_tableController reloadRows:@[ row ]];
}

- (void)presentToastWithMessage:(NSString *)message type:(DEAssetManagerToastType)type
{
  [_toastView presentToastWithMessage:message type:type duration:5.];
}

#pragma mark - Setters

- (void)setTotalDocumentSize:(NSUInteger)documentSize
{
  [self.view setTotalDocumentSize:[NSString stringFromBytes:documentSize]];
}

- (void)setTotalNumberOfAssets:(NSUInteger)numberOfAssets
{
  NSString *localizedNumber = [NSString
    stringWithFormat:NSLocalizedString(@"%lu assets", @"Number of assets on asset manager footer"), numberOfAssets];
  [self.view setTotalNumberOfAssets:localizedNumber];
}

- (void)setGraphFileSize:(NSUInteger)graphFileSize
{
  NSString *localizedSize =
    [NSString stringWithFormat:NSLocalizedString(@"%@ graph", @"Graph size for asset manager footer"),
                               [NSString stringFromBytes:graphFileSize]];
  [self.view setGraphFileSize:localizedSize];
}

- (void)setDocumentName:(NSString *)documentName
{
  [self.view setDocumentName:documentName];
}

- (void)_showDetailsOfAssets:(NSArray<DEResourceInfo *> *)assets
{
  _selectedAssets = [assets copy];
  [_detailsViewController setDetailsForAssets:_selectedAssets
                            usingImageFetcher:_imageFetcher
                           usingResourceUsage:[_delegate resourceUsageForOpaque:_selectedAssets.firstObject.opaque]];
  [self.view setSelectedAssets:_selectedAssets];
  [_previewPanel reloadData];
  [self.view setNeedsLayout:YES];
}

#pragma mark - DEAssetManagerViewDelegate

- (void)assetManagerViewClickedReplace:(DEResourceInfo *)resource
{
  [_delegate replaceAsset:resource];
}

- (void)assetManagerViewClickedExport:(NSArray<DEResourceInfo *> *)assets
{
  if (assets.count == 0) {
    return;
  }
  NSWindow *window = self.view.window;
  if (!window) {
    return;
  }
  [_operationsCoordinator exportAssets:assets fromWindow:window];
}

- (nullable DEResourceUsage *)resourceUsageForOpaque:(DEIdentifier)opaque
{
  return [_delegate resourceUsageForOpaque:opaque];
}

#pragma mark - Quick Look panel support

- (void)showPreviewWindow
{
  if (![self.view.window isKeyWindow]) {
    return;
  }
  if (_previewPanel.isVisible) {
    [_previewPanel orderOut:self];
    _previewPanel = nil;
  } else {
    _previewPanel = [QLPreviewPanel sharedPreviewPanel];
    _previewPanel.delegate = self;
    _previewPanel.dataSource = self;
    [_previewPanel makeKeyAndOrderFront:self];

    NSArray<DEResourceInfo *> *selectedAssets = _selectedAssets;
    NSNumber *quicklookCount = [NSNumber numberWithInt:selectedAssets.count];
    [[DEAnalytics sharedAnalytics]
      trackEventWithName:DEAnalyticsEvent.OpenedAssetManagerQuickLook
                userInfo:@{@"extra_data_fields" : @ {@"asset_manager_quicklook_count" : quicklookCount}}];
    [[DEFalcoAnalytics sharedAnalytics] logOpenedAssetManagerQuickLook:quicklookCount];
  }
}

- (void)keyDown:(NSEvent *)event
{
  NSString *characters = [event charactersIgnoringModifiers];
  NSArray<DEResourceInfo *> *selectedAssets = _selectedAssets;
  if (characters.length == 0) {
    return;
  } else if (selectedAssets.count > 0 && [characters isEqualToString:@" "]) {
    [self showPreviewWindow];
  } else if ([characters characterAtIndex:0] == NSUpArrowFunctionKey ||
             [characters characterAtIndex:0] == NSDownArrowFunctionKey) {
    // The table moves the selection; it hands other keys back up the responder chain, so only arrows go to it.
    [_tableController tableKeyDown:event];
  } else {
    [super keyDown:event];
  }
}

#pragma mark - QLPreviewPanelDataSource

- (NSInteger)numberOfPreviewItemsInPreviewPanel:(QLPreviewPanel *)panel
{
  return _selectedAssets.count;
}

- (id<QLPreviewItem>)previewPanel:(QLPreviewPanel *)panel previewItemAtIndex:(NSInteger)index
{
  return [[DEAssetManagerQLPreviewItem alloc] initWithResourceInfo:_selectedAssets[index]];
}

#pragma mark - QLPreviewPanelDelegate

- (BOOL)previewPanel:(QLPreviewPanel *)panel handleEvent:(NSEvent *)event
{
  if ([event type] == NSEventTypeKeyDown) {
    // Space closes the panel; other keys, such as arrows, move through the assets as the table does.
    if ([event.charactersIgnoringModifiers isEqualToString:@" "]) {
      [self keyDown:event];
    } else {
      [_tableController tableKeyDown:event];
    }
    return YES;
  }
  return NO;
}

@end
