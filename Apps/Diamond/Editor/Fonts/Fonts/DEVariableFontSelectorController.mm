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

#import "DEVariableFontSelectorController.h"

#import <CoreText/CoreText.h>

#import <Common/DFontManager.h>

#import "DEFontFaceDisplayName.h"
#import "DEVariableFontAxis.h"

// The 4-character OpenType tag for a CoreText axis identifier (a FourCharCode).
static NSString *_tagStringFromIdentifier(uint32_t identifier)
{
  const char chars[4] = {
    static_cast<char>((identifier >> 24) & 0xFF),
    static_cast<char>((identifier >> 16) & 0xFF),
    static_cast<char>((identifier >> 8) & 0xFF),
    static_cast<char>(identifier & 0xFF),
  };
  NSString *const tag = [[NSString alloc] initWithBytes:chars length:4 encoding:NSASCIIStringEncoding];
  if (tag == nil) {
    return @"";
  }
  return tag;
}

// Reads a font's variation axes, or an empty array for a static font.
static NSArray<DEVariableFontAxis *> *_axesForFont(CTFontRef font)
{
  NSArray *const axisDicts = (__bridge_transfer NSArray *)CTFontCopyVariationAxes(font);
  NSMutableArray<DEVariableFontAxis *> *const axes = [NSMutableArray array];
  for (NSDictionary *const axis in axisDicts) {
    NSNumber *const identifier = axis[(__bridge NSString *)kCTFontVariationAxisIdentifierKey];
    NSNumber *const minimum = axis[(__bridge NSString *)kCTFontVariationAxisMinimumValueKey];
    NSNumber *const maximum = axis[(__bridge NSString *)kCTFontVariationAxisMaximumValueKey];
    NSNumber *const defaultValue = axis[(__bridge NSString *)kCTFontVariationAxisDefaultValueKey];
    NSString *const name = axis[(__bridge NSString *)kCTFontVariationAxisNameKey];
    if (identifier == nil || minimum == nil || maximum == nil) {
      continue;
    }
    NSString *const tag = _tagStringFromIdentifier(identifier.unsignedIntValue);
    [axes addObject:[[DEVariableFontAxis alloc]
                       initWithTag:tag
                       displayName:(name.length > 0 ? name : tag)
                      minimumValue:minimum.doubleValue
                      maximumValue:maximum.doubleValue
                      defaultValue:(defaultValue != nil ? defaultValue.doubleValue : minimum.doubleValue)]];
  }
  return axes;
}

// Named instances of one variable face share the resource and its raw variation and naming tables.
// The table data differentiates separate faces in a collection. If any identity data is unavailable,
// return nil so the caller keeps the candidate instead of hiding a real face.
static NSArray<id> *_Nullable _faceIdentityForFont(CTFontRef font)
{
  NSURL *const fileURL = (__bridge_transfer NSURL *)CTFontCopyAttribute(font, kCTFontURLAttribute);
  NSData *const variationTable =
    (__bridge_transfer NSData *)CTFontCopyTable(font, kCTFontTableFvar, kCTFontTableOptionNoOptions);
  NSData *const nameTable =
    (__bridge_transfer NSData *)CTFontCopyTable(font, kCTFontTableName, kCTFontTableOptionNoOptions);
  if (fileURL == nil || variationTable == nil || nameTable == nil) {
    return nil;
  }
  return @[ fileURL.absoluteString, variationTable, nameTable ];
}

@interface DEVariableFontCandidate : NSObject

@property (nonatomic, copy) NSString *displayName;
@property (nonatomic, readonly, copy) NSString *familyName;
@property (nonatomic, readonly, copy) NSString *postScriptName;
@property (nonatomic, readonly, copy) NSArray<DEVariableFontAxis *> *axes;
@property (nonatomic, readonly, assign) CTFontSymbolicTraits symbolicTraits;

- (instancetype)initWithFamilyName:(NSString *)familyName
                    postScriptName:(NSString *)postScriptName
                              axes:(NSArray<DEVariableFontAxis *> *)axes
                    symbolicTraits:(CTFontSymbolicTraits)symbolicTraits;

@end

@implementation DEVariableFontCandidate

- (instancetype)initWithFamilyName:(NSString *)familyName
                    postScriptName:(NSString *)postScriptName
                              axes:(NSArray<DEVariableFontAxis *> *)axes
                    symbolicTraits:(CTFontSymbolicTraits)symbolicTraits
{
  self = [super init];
  if (!self) {
    return nil;
  }
  _displayName = [familyName copy];
  _familyName = [familyName copy];
  _postScriptName = [postScriptName copy];
  _axes = [axes copy];
  _symbolicTraits = symbolicTraits;
  return self;
}

@end

@interface DEVariableFontSelectorController () <NSTableViewDataSource, NSTableViewDelegate, NSSearchFieldDelegate>
@end

@implementation DEVariableFontSelectorController {
  DFontManager *_fontManager;
  NSArray<DEVariableFontCandidate *> *_allFonts;
  NSArray<DEVariableFontCandidate *> *_filteredFonts;
  NSSearchField *_searchField;
  NSTableView *_tableView;
  NSProgressIndicator *_progressIndicator;
  NSButton *_selectButton;
}

- (instancetype)initWithEmbeddedFontManager:(nullable DFontManager *)fontManager
{
  self = [super initWithNibName:nil bundle:nil];
  if (!self) {
    return nil;
  }
  _fontManager = fontManager;
  _allFonts = @[];
  _filteredFonts = @[];
  return self;
}

static NSArray<NSFont *> *_installedFonts(void)
{
  NSFontManager *const fontManager = [NSFontManager sharedFontManager];
  NSMutableOrderedSet<NSString *> *const names =
    [NSMutableOrderedSet orderedSetWithArray:[fontManager.availableFontFamilies
                                               sortedArrayUsingSelector:@selector(caseInsensitiveCompare:)]];
  [names addObjectsFromArray:[fontManager.availableFonts sortedArrayUsingSelector:@selector(caseInsensitiveCompare:)]];

  NSMutableArray<NSFont *> *const fonts = [NSMutableArray arrayWithCapacity:names.count];
  for (NSString *const name in names) {
    NSFont *const font = [NSFont fontWithName:name size:12.0];
    if (font != nil) {
      [fonts addObject:font];
    }
  }
  return fonts;
}

- (void)loadView
{
  NSView *const container = [[NSView alloc] initWithFrame:NSMakeRect(0, 0, 360, 420)];

  _searchField = [[NSSearchField alloc] initWithFrame:NSMakeRect(12, 378, 336, 24)];
  _searchField.autoresizingMask = NSViewWidthSizable | NSViewMinYMargin;
  _searchField.placeholderString = NSLocalizedString(@"Filter fonts", @"Variable font selector filter placeholder");
  _searchField.delegate = self;
  _searchField.enabled = NO;
  [container addSubview:_searchField];

  NSScrollView *const scrollView = [[NSScrollView alloc] initWithFrame:NSMakeRect(12, 48, 336, 322)];
  scrollView.autoresizingMask = NSViewWidthSizable | NSViewHeightSizable;
  scrollView.hasVerticalScroller = YES;
  scrollView.borderType = NSBezelBorder;

  _tableView = [[NSTableView alloc] initWithFrame:scrollView.bounds];
  _tableView.headerView = nil;
  _tableView.dataSource = self;
  _tableView.delegate = self;
  _tableView.rowHeight = 22;
  _tableView.doubleAction = @selector(_confirmSelection:);
  _tableView.target = self;
  _tableView.columnAutoresizingStyle = NSTableViewUniformColumnAutoresizingStyle;
  NSTableColumn *const column = [[NSTableColumn alloc] initWithIdentifier:@"font"];
  column.editable = NO;
  column.resizingMask = NSTableColumnAutoresizingMask;
  column.minWidth = 120;
  column.width = scrollView.contentSize.width;
  [_tableView addTableColumn:column];
  [_tableView sizeLastColumnToFit];
  scrollView.documentView = _tableView;
  [container addSubview:scrollView];

  _progressIndicator = [[NSProgressIndicator alloc] initWithFrame:NSMakeRect(172, 197, 16, 16)];
  _progressIndicator.style = NSProgressIndicatorStyleSpinning;
  _progressIndicator.controlSize = NSControlSizeSmall;
  _progressIndicator.autoresizingMask = NSViewMinXMargin | NSViewMaxXMargin | NSViewMinYMargin | NSViewMaxYMargin;
  [_progressIndicator startAnimation:nil];
  [container addSubview:_progressIndicator];

  NSButton *const cancelButton =
    [NSButton buttonWithTitle:NSLocalizedString(@"Cancel", @"Variable font selector cancel")
                       target:self
                       action:@selector(_cancel:)];
  cancelButton.frame = NSMakeRect(168, 12, 84, 28);
  cancelButton.autoresizingMask = NSViewMinYMargin;
  cancelButton.bezelStyle = NSBezelStyleRounded;
  cancelButton.keyEquivalent = @"\033"; // Escape
  [container addSubview:cancelButton];

  _selectButton = [NSButton buttonWithTitle:NSLocalizedString(@"Select", @"Variable font selector confirm")
                                     target:self
                                     action:@selector(_confirmSelection:)];
  _selectButton.frame = NSMakeRect(258, 12, 90, 28);
  _selectButton.autoresizingMask = NSViewMinYMargin;
  _selectButton.bezelStyle = NSBezelStyleRounded;
  _selectButton.keyEquivalent = @"\r"; // Return
  _selectButton.enabled = NO;
  [container addSubview:_selectButton];

  self.view = container;
  [self _populateVariableFontNames];
}

- (void)_populateVariableFontNames
{
  DFontManager *const fontManager = _fontManager;
  NSArray<NSFont *> *const candidateFonts = fontManager != nil ? fontManager.availableFonts : _installedFonts();
  auto __weak weakSelf = self;
  dispatch_async(dispatch_get_global_queue(QOS_CLASS_USER_INITIATED, 0), ^{
    NSMutableArray<DEVariableFontCandidate *> *const variableFonts = [NSMutableArray array];
    NSMutableSet<NSArray<id> *> *const seenFaceIdentities = [NSMutableSet set];
    for (NSFont *const candidateFont in candidateFonts) {
      CTFontRef const font = (__bridge CTFontRef)candidateFont;
      NSString *const name = candidateFont.fontName.length > 0 ? candidateFont.fontName : candidateFont.familyName;
      NSArray<DEVariableFontAxis *> *const axes = _axesForFont(font);
      if (axes.count == 0) {
        continue;
      }

      NSArray<id> *const faceIdentity = _faceIdentityForFont(font);
      if (faceIdentity == nil || ![seenFaceIdentities containsObject:faceIdentity]) {
        NSString *familyName = (__bridge_transfer NSString *)CTFontCopyFamilyName(font);
        NSString *postScriptName = (__bridge_transfer NSString *)CTFontCopyPostScriptName(font);
        if (familyName.length == 0) {
          familyName = name;
        }
        if (postScriptName.length == 0) {
          postScriptName = name;
        }
        [variableFonts addObject:[[DEVariableFontCandidate alloc] initWithFamilyName:familyName
                                                                      postScriptName:postScriptName
                                                                                axes:axes
                                                                      symbolicTraits:CTFontGetSymbolicTraits(font)]];
        if (faceIdentity != nil) {
          [seenFaceIdentities addObject:faceIdentity];
        }
      }
    }

    NSMutableArray<NSString *> *const baseDisplayNames = [NSMutableArray arrayWithCapacity:variableFonts.count];
    for (DEVariableFontCandidate *const font in variableFonts) {
      NSMutableSet<NSString *> *const axisTags = [NSMutableSet setWithCapacity:font.axes.count];
      for (DEVariableFontAxis *const axis in font.axes) {
        [axisTags addObject:axis.tag];
      }
      [baseDisplayNames addObject:DEFontFaceDisplayName(font.familyName, font.symbolicTraits, axisTags)];
    }

    NSArray<NSString *> *const displayNames = DEDisambiguatedFontDisplayNames(baseDisplayNames);
    for (NSUInteger index = 0; index < variableFonts.count; index++) {
      DEVariableFontCandidate *const font = variableFonts[index];
      font.displayName = displayNames[index];
    }
    [variableFonts
      sortUsingComparator:^NSComparisonResult(DEVariableFontCandidate *first, DEVariableFontCandidate *second) {
        return [first.displayName caseInsensitiveCompare:second.displayName];
      }];

    [weakSelf performSelectorOnMainThread:@selector(_didPopulateVariableFonts:)
                               withObject:variableFonts
                            waitUntilDone:NO];
  });
}

- (void)_didPopulateVariableFonts:(NSArray<DEVariableFontCandidate *> *)fonts
{
  _allFonts = fonts;
  _filteredFonts = fonts;
  [_tableView reloadData];
  [_progressIndicator stopAnimation:nil];
  _progressIndicator.hidden = YES;
  _searchField.enabled = YES;
}

#pragma mark - Filtering

- (void)controlTextDidChange:(NSNotification *)notification
{
  NSString *const query = _searchField.stringValue;
  if (query.length == 0) {
    _filteredFonts = _allFonts;
  } else {
    NSPredicate *const predicate = [NSPredicate predicateWithFormat:@"displayName CONTAINS[cd] %@", query];
    _filteredFonts = [_allFonts filteredArrayUsingPredicate:predicate];
  }
  [_tableView reloadData];
  _selectButton.enabled = NO;
}

#pragma mark - Table

- (NSInteger)numberOfRowsInTableView:(NSTableView *)tableView
{
  return _filteredFonts.count;
}

- (nullable id)tableView:(NSTableView *)tableView
  objectValueForTableColumn:(nullable NSTableColumn *)tableColumn
                        row:(NSInteger)row
{
  return row < (NSInteger)_filteredFonts.count ? _filteredFonts[row].displayName : nil;
}

- (void)tableViewSelectionDidChange:(NSNotification *)notification
{
  _selectButton.enabled = _tableView.selectedRow >= 0;
}

#pragma mark - Actions

- (void)_cancel:(id)sender
{
  [self.presentingViewController dismissViewController:self];
}

- (void)_confirmSelection:(id)sender
{
  const NSInteger row = _tableView.selectedRow;
  if (row < 0 || row >= (NSInteger)_filteredFonts.count) {
    return;
  }
  DEVariableFontCandidate *const selectedFont = _filteredFonts[row];

  void (^const onSelect)(NSString *, NSString *, NSArray<DEVariableFontAxis *> *) = self.onSelectFont;
  [self.presentingViewController dismissViewController:self];
  if (onSelect) {
    onSelect(selectedFont.displayName, selectedFont.postScriptName, selectedFont.axes);
  }
}

@end
