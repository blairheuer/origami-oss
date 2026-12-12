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

#import "DEFontsViewController.h"

#import <UniformTypeIdentifiers/UniformTypeIdentifiers.h>

#import <AppKit/AppKit.h>
#import <EditorLib/DEDocument.h>
#import <EditorLib/DEHUDTableController.h>
#import <Utils/DESafeAccess.h>

#import "DEFontModel.h"
#import "DEFontScanner.h"
#import "DEFontsView.h"

#import "DEFontsConstants.h"

static NSUserInterfaceItemIdentifier const kDEFontsEmbedColumn = @"embed";
static NSUserInterfaceItemIdentifier const kDEFontsNameColumn = @"name";
static NSUserInterfaceItemIdentifier const kDEFontsStatusColumn = @"status";

static NSImage *_coloredSymbolImage(NSString *symbolName, NSColor *color)
{
  NSImageSymbolConfiguration *const sizeConfig =
    [NSImageSymbolConfiguration configurationWithPointSize:kDEFontsRowIconPointSize weight:NSFontWeightRegular];
  NSImageSymbolConfiguration *const colorConfig = [NSImageSymbolConfiguration configurationWithHierarchicalColor:color];
  NSImage *const image = [[NSImage imageWithSystemSymbolName:symbolName accessibilityDescription:nil]
    imageWithSymbolConfiguration:[sizeConfig configurationByApplyingConfiguration:colorConfig]];
  return image ?: [NSImage new];
}

static DEHUDTableConfiguration *_fontsTableConfiguration()
{
  return [[DEHUDTableConfiguration alloc]
       initWithColumns:@[
         [DEHUDTableColumn columnWithIdentifier:kDEFontsEmbedColumn
                                          title:NSLocalizedString(@"Embed", @"Fonts table column")
                                          width:48
                                          style:DEHUDTableColumnStyleCheckbox],
         [DEHUDTableColumn columnWithIdentifier:kDEFontsNameColumn
                                          title:NSLocalizedString(@"Name", @"Fonts table column")
                                          width:260
                                          style:DEHUDTableColumnStyleText],
         [DEHUDTableColumn columnWithIdentifier:kDEFontsStatusColumn
                                          title:NSLocalizedString(@"Status", @"Fonts table column")
                                          width:140
                                          style:DEHUDTableColumnStyleName],
       ]
       checklistColumn:kDEFontsStatusColumn
              itemNoun:NSLocalizedString(@"Statuses", @"Fonts table checklist noun")
    emptyChecklistText:NSLocalizedString(@"Fonts appear here", @"Fonts table empty checklist")
          filterColumn:kDEFontsNameColumn
        flexibleColumn:kDEFontsNameColumn
             emptyText:NSLocalizedString(
                         @"Fonts this prototype uses appear here. Scan for Fonts finds them, or import one.",
                         @"Fonts table empty text")
            showsClear:NO];
}

/// A state's name in the Status column, its icon when it can't be embedded, and its explanation.
struct DEFontStatus {
  NSString *name;
  NSImage *_Nullable icon;
  NSString *_Nullable toolTip;
};

static DEFontStatus _fontStatus(DEFontState state)
{
  switch (state) {
    case DEFontStateEmbedded:
      return {.name = NSLocalizedString(@"Embedded", @"Fonts table status")};
    case DEFontStateAvailable:
      return {.name = NSLocalizedString(@"Not embedded", @"Fonts table status")};
    case DEFontStateMissing:
      return {
        .name = NSLocalizedString(@"Missing", @"Fonts table status"),
        .icon = _coloredSymbolImage(@"exclamationmark.octagon", NSColor.systemRedColor),
        .toolTip = NSLocalizedString(
          @"Font missing — not embedded and not installed on this computer; it will render with the system font.",
          @"Fonts drawer missing font tooltip"),
      };
    case DEFontStateNotEmbeddable:
      return {
        .name = NSLocalizedString(@"Can't embed", @"Fonts table status"),
        .icon = _coloredSymbolImage(@"exclamationmark.triangle", NSColor.systemYellowColor),
        .toolTip =
          NSLocalizedString(@"This font's file format can't be embedded — convert it to .ttf or .otf to embed.",
                            @"Fonts drawer non-embeddable font tooltip"),
      };
    case DEFontStateSystem:
    default:
      return {
        .name = NSLocalizedString(@"System", @"Fonts table status"),
        .icon = _coloredSymbolImage(@"gearshape.fill", NSColor.secondaryLabelColor),
        .toolTip = NSLocalizedString(@"System font", @"Fonts drawer system font tooltip"),
      };
  }
}

@interface DEFontsViewController () <DEFontsViewDelegate, DEFontModelObserver>
@property (strong) DEFontsView *view;
@end

@implementation DEFontsViewController {
  __weak DEDocument *_document;
  DEFontModel *_fontModel;
  DEHUDTableController *_tableController;
}

@dynamic view;

- (instancetype)initWithDocument:(DEDocument *)document
{
  self = [super initWithNibName:nil bundle:nil];
  if (!self) {
    return nil;
  }
  _document = document;
  _fontModel = [[DEFontModel alloc] initWithDocument:document];
  _fontModel.observer = self;
  _tableController = [[DEHUDTableController alloc] initWithConfiguration:_fontsTableConfiguration()];
  auto __weak weakSelf = self;
  _tableController.onToggleCheck = ^(DEHUDTableRow *row, NSUserInterfaceItemIdentifier column, BOOL checked) {
    [weakSelf _setEmbedded:checked forRow:row];
  };
  return self;
}

- (void)loadView
{
  [self addChildViewController:_tableController];
  DEFontsView *const fontsView = [[DEFontsView alloc] initWithDelegate:self tableView:_tableController.view];
  fontsView.autoresizingMask = NSViewWidthSizable | NSViewHeightSizable;
  self.view = fontsView;
  [self reloadFonts];
}

- (void)reloadFonts
{
  NSMutableArray<DEHUDTableRow *> *const rows = [NSMutableArray array];
  [_fontModel.entries enumerateObjectsUsingBlock:^(DEFontModelEntry *entry, NSUInteger index, BOOL *stop) {
    const DEFontStatus status = _fontStatus(entry.state);
    DEHUDTableRow *const row = [DEHUDTableRow new];
    row.sequence = index + 1;
    row.itemKey = status.name;
    row.itemName = status.name;
    row.cells = @ {kDEFontsNameColumn : entry.displayName, kDEFontsStatusColumn : status.name};
    row.image = status.icon;
    if (!status.icon) {
      row.checks = @{kDEFontsEmbedColumn : @(entry.state == DEFontStateEmbedded)};
    }
    if (status.toolTip) {
      row.toolTips = @ {kDEFontsEmbedColumn : status.toolTip, kDEFontsStatusColumn : status.toolTip};
    }
    row.representedObject = entry;
    [rows addObject:row];
  }];
  [_tableController replaceRows:rows];
}

#pragma mark - DEFontModelObserver

- (void)fontModelDidChange
{
  [self reloadFonts];
}

#pragma mark - DEFontsViewDelegate

- (void)fontsViewClickedScan
{
  DEDocument *const document = _document;
  if (document == nil) {
    return;
  }
  DEFontScanner *const scanner = [[DEFontScanner alloc] initWithModelController:document.modelController];
  [self.view setScanning:YES];

  auto __weak weakSelf = self;
  // The scan reads the live composition, which must happen on the main thread. Defer to the next
  // runloop so the spinner paints first, then run the (fast) scan on-main.
  dispatch_async(dispatch_get_main_queue(), ^{
    NSSet<NSString *> *const usedFontNames = [scanner scanUsedFontNames];
    [weakSelf _finishScanWithUsedFontNames:usedFontNames];
  });
}

- (void)_finishScanWithUsedFontNames:(NSSet<NSString *> *)usedFontNames
{
  [self.view setScanning:NO];
  [_fontModel mergeUsedFontNames:usedFontNames];
}

- (void)fontsViewClickedImport
{
  NSOpenPanel *const panel = [NSOpenPanel openPanel];
  panel.canChooseFiles = YES;
  panel.canChooseDirectories = NO;
  panel.allowsMultipleSelection = YES;
  panel.allowedContentTypes = @[ UTTypeFont ];
  panel.prompt = NSLocalizedString(@"Import", @"Confirm button for the Fonts drawer import panel");

  NSWindow *const window = self.view.window;
  auto __weak weakSelf = self;
  void (^handleResponse)(NSModalResponse) = ^(NSModalResponse result) {
    if (result == NSModalResponseOK) {
      [weakSelf _importFontsFromURLs:panel.URLs];
    }
  };
  if (window != nil) {
    [panel beginSheetModalForWindow:window completionHandler:handleResponse];
  } else {
    handleResponse([panel runModal]);
  }
}

- (void)_importFontsFromURLs:(NSArray<NSURL *> *)urls
{
  NSMutableArray<NSString *> *const failures = [NSMutableArray array];
  for (NSURL *const url in urls) {
    NSError *error = nil;
    if (![_fontModel importFontFromURL:url error:&error]) {
      [failures addObject:[NSString stringWithFormat:@"%@ — %@", url.lastPathComponent, error.localizedDescription]];
    }
  }
  if (failures.count == 0) {
    return;
  }
  // Present after the open-panel sheet has finished dismissing.
  auto __weak weakSelf = self;
  dispatch_async(dispatch_get_main_queue(), ^{
    [weakSelf _presentImportFailures:failures];
  });
}

- (void)_presentImportFailures:(NSArray<NSString *> *)failures
{
  NSAlert *const alert = [[NSAlert alloc] init];
  alert.messageText = failures.count == 1
    ? NSLocalizedString(@"Couldn't import font", @"Fonts drawer import failure title (single font)")
    : NSLocalizedString(@"Couldn't import some fonts", @"Fonts drawer import failure title (multiple fonts)");
  alert.informativeText = [failures componentsJoinedByString:@"\n"];
  NSWindow *const window = self.view.window;
  if (window != nil) {
    [alert beginSheetModalForWindow:window completionHandler:nil];
  } else {
    [alert runModal];
  }
}

#pragma mark - Embedding

- (void)_setEmbedded:(BOOL)embedded forRow:(DEHUDTableRow *)row
{
  if (DEFontModelEntry *const entry = DESafeCastToClass(row.representedObject, DEFontModelEntry)) {
    [_fontModel setEmbedded:embedded forEntry:entry];
  }
}

@end
