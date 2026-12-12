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

#import "DEJOutlineViewController.h"

#import <JSONSourceEditor/DEJSONSourceEditor.h>
#import <JSONSourceEditor/DEJSONSyntaxHighlighter.h>
#import <Utils/DESafeAccess.h>

#import "DEJCellViews.h"
#import "DEJDocument.h"
#import "DEJErrorView.h"
#import "DEJJsonPathFilter.h"
#import "DEJNode.h"
#import "DEJNodeSnapshot.h"
#import "DEJOpaqueValueProvider.h"
#import "DEJOutlineView.h"
#import "DEJRowView.h"
#import "DEJSearchController.h"
#import "DEJTabItem.h"
#import "DEJTabView.h"
#import "DEJUndoManager.h"

/// Informal protocol for plugin editor views that can show an image popover.
/// DEJImageEditorView (private in DEJImagePlugin.mm) conforms to this implicitly.
@protocol DEJPluginPopoverPresenting <NSObject>
- (void)showImagePopover;
@end

NSUserInterfaceItemIdentifier const DEJOutlineColumnKey = @"DEJOutlineColumnKey";
NSUserInterfaceItemIdentifier const DEJOutlineColumnType = @"DEJOutlineColumnType";
NSUserInterfaceItemIdentifier const DEJOutlineColumnValue = @"DEJOutlineColumnValue";

NSPasteboardType const DEJNodePasteboardType = @"com.meta.visualjsoneditor.node";

static NSUserInterfaceItemIdentifier const kKeyCellIdentifier = @"DEJKeyCellView";
static NSUserInterfaceItemIdentifier const kTypeCellIdentifier = @"DEJTypeCellView";
static NSUserInterfaceItemIdentifier const kValueCellIdentifier = @"DEJValueCellView";

static const CGFloat kRowHeight = 22.0;
static const CGFloat kTypeColumnWidth = 90.0;
static const CGFloat kSearchBarHeight = 36.0;
static const CGFloat kTabBarHeight = 24.0;
static const CGFloat kToolbarButtonSize = 22.0;
static const CGFloat kToolbarPadding = 8.0;
static NSUserInterfaceItemIdentifier const kRowViewIdentifier = @"DEJRowView";

@interface DEJOutlineViewController () <NSOutlineViewDataSource,
                                        NSOutlineViewDelegate,
                                        DEJCellViewDelegate,
                                        DEJUndoManagerDelegate,
                                        DEJRowViewDelegate,
                                        DEJSearchControllerDelegate,
                                        NSSearchFieldDelegate,
                                        NSTextFieldDelegate,
                                        DEJTabViewDelegate>
@property (nonatomic, readwrite, strong) NSOutlineView *outlineView;
@property (nonatomic, strong) NSScrollView *scrollView;
@property (nonatomic, strong) DEJSearchController *searchController;
@property (nonatomic, readwrite, strong) NSSearchField *searchField;
@property (nonatomic, readwrite, strong) NSTextField *jsonPathField;
@property (nonatomic, strong) NSTextField *resultsLabel;
@property (nonatomic, strong) NSTextField *jsonPathResultsLabel;
@property (nonatomic, strong) NSProgressIndicator *jsonPathSpinner;
@property (nonatomic, strong) NSButton *expandAllButton;
@property (nonatomic, strong) NSButton *collapseAllButton;
@property (nonatomic, strong) NSSet<DEJNode *> *filteredNodes;
@property (nonatomic, strong) NSSet<DEJNode *> *visibleAncestors;
/// Nodes that are "manually collapsed" via data source - bypasses NSOutlineView's expensive recursive collapse.
@property (nonatomic, strong) NSMutableSet<DEJNode *> *manuallyCollapsedNodes;
/// Timer for debouncing JSON Path filter input - delays processing until user stops typing.
@property (nonatomic, strong) NSTimer *jsonPathDebounceTimer;
/// Serial queue for background JSON Path filtering (used when filterExecutionMode is Background).
@property (nonatomic, strong) dispatch_queue_t jsonPathFilterQueue;
/// Generation counter to discard stale background filter results.
@property (nonatomic, assign) NSUInteger jsonPathFilterGeneration;
/// Currently hovered row view (for global hover coordination - ensures only one row shows buttons).
@property (nonatomic, weak) DEJRowView *currentlyHoveredRow;
/// Tab view for switching between Table and Text views.
@property (nonatomic, strong) DEJTabView *tabView;
/// Container view for the table tab content (search bar + outline).
@property (nonatomic, strong) NSView *tableContentView;
/// Container view for the text tab content.
@property (nonatomic, strong) NSView *textContentView;
/// The JSON source text editor.
@property (nonatomic, strong) DEJSONSourceEditor *sourceEditor;
/// Scroll view wrapping the source editor.
@property (nonatomic, strong) NSScrollView *sourceEditorScrollView;
/// Observer token for scroll-based syntax highlighting.
@property (nonatomic, strong) id scrollObserver;
/// Error view shown when invalid JSON is entered in the text editor.
@property (nonatomic, strong) DEJErrorView *errorView;
@end

@implementation DEJOutlineViewController

- (instancetype)initWithNibName:(NSNibName)nibNameOrNil bundle:(NSBundle *)nibBundleOrNil
{
  if (self = [super initWithNibName:nibNameOrNil bundle:nibBundleOrNil]) {
    _startsCollapsed = YES;
    _manuallyCollapsedNodes = [NSMutableSet new];
    _filterExecutionMode = DEJFilterExecutionModeMainThread;
    _jsonPathFilterQueue = dispatch_queue_create("com.meta.visualjsoneditor.jsonpath", DISPATCH_QUEUE_SERIAL);
  }
  return self;
}

@synthesize startsCollapsed = _startsCollapsed;

#pragma mark - Lifecycle

- (void)loadView
{
  self.view = [[NSView alloc] initWithFrame:NSMakeRect(0, 0, 600, 400)];
  [self setupTabView];

  if (self.tabView.indexSelected == 0) {
    [self setupSearchBar];
    [self setupOutlineView];
    [self setupSearchController];
  }
}

- (void)viewDidLoad
{
  [super viewDidLoad];
  self.view.wantsLayer = YES;

  // If a document was set before the view loaded (e.g. via DEJVisualJSONEditorController),
  // populate the active tab with the document content.
  if (_document != nil) {
    if (self.tabView.indexSelected == 1) {
      [self syncFromDocumentToTextEditor];
    } else {
      [self reloadData];
    }
  }

  if (self.tabView.indexSelected == 0) {
    [self.view.window makeFirstResponder:self.outlineView];
  } else if (self.tabView.indexSelected == 1) {
    [self registerScrollUpdates];
    [self.view.window makeFirstResponder:self.sourceEditor];
  }
}

- (void)dealloc
{
  [self unregisterScrollUpdates];

  // Clear the source editor's text content before deallocation.
  // Without this, NSTextView's dealloc triggers expensive layout recalculations
  // on the entire text content, causing the BBOD (Beach Ball Of Death) for large JSON files.
  [self.sourceEditor.textStorage setAttributedString:[[NSAttributedString alloc] initWithString:@""]];
}

- (BOOL)acceptsFirstResponder
{
  return YES;
}

#pragma mark - Setup

- (void)setupTabView
{
  CGFloat viewWidth = NSWidth(self.view.bounds);
  CGFloat viewHeight = NSHeight(self.view.bounds);

  // Table content view — will contain search bar + outline view
  self.tableContentView = [[NSView alloc] initWithFrame:NSMakeRect(0, 0, viewWidth, viewHeight - kTabBarHeight)];
  self.tableContentView.autoresizingMask = NSViewWidthSizable | NSViewHeightSizable;

  // Text content view — contains the JSON source text editor
  self.textContentView = [[NSView alloc] initWithFrame:NSMakeRect(0, 0, viewWidth, viewHeight - kTabBarHeight)];
  self.textContentView.autoresizingMask = NSViewWidthSizable | NSViewHeightSizable;
  [self setupSourceEditor];

  DEJTabItem *tableTab = [[DEJTabItem alloc] initWithSystemSymbolName:@"tablecells"
                                             accessibilityDescription:@"Table"
                                                              content:self.tableContentView];
  DEJTabItem *textTab = [[DEJTabItem alloc] initWithSystemSymbolName:@"text.alignleft"
                                            accessibilityDescription:@"Text"
                                                             content:self.textContentView];

  self.tabView = [[DEJTabView alloc] initWithFrame:self.view.bounds tabItems:@[ tableTab, textTab ]];
  self.tabView.autoresizingMask = NSViewWidthSizable | NSViewHeightSizable;
  self.tabView.delegate = self;
  [self.view addSubview:self.tabView];

  // Restore the initial tab if set before the view loaded
  if (_initialTabIndex == 1) {
    self.tabView.indexSelected = _initialTabIndex;
  }

  // Error view — overlays the table content view when JSON is invalid
  self.errorView = [[DEJErrorView alloc] initWithFrame:self.tableContentView.bounds];
  [self.tableContentView addSubview:self.errorView];
}

- (void)setupSourceEditor
{
  NSRect contentBounds = self.textContentView.bounds;

  // Scroll view for the source editor
  self.sourceEditorScrollView = [[NSScrollView alloc] initWithFrame:contentBounds];
  self.sourceEditorScrollView.autoresizingMask = NSViewWidthSizable | NSViewHeightSizable;
  self.sourceEditorScrollView.hasVerticalScroller = YES;
  self.sourceEditorScrollView.hasHorizontalScroller = NO;
  self.sourceEditorScrollView.borderType = NSNoBorder;

  // Source editor — use initWithFrame: so _setup runs (configures font, disables smart quotes, etc.)
  NSSize contentSize = self.sourceEditorScrollView.contentSize;
  self.sourceEditor =
    [[DEJSONSourceEditor alloc] initWithFrame:NSMakeRect(0, 0, contentSize.width, contentSize.height)];
  self.sourceEditor.autoresizingMask = NSViewWidthSizable;
  self.sourceEditor.minSize = NSMakeSize(0, contentSize.height);
  self.sourceEditor.maxSize = NSMakeSize(FLT_MAX, FLT_MAX);
  self.sourceEditor.verticallyResizable = YES;
  self.sourceEditor.horizontallyResizable = NO;
  self.sourceEditor.textContainerInset = NSMakeSize(10, 10);
  self.sourceEditor.textContainer.containerSize = NSMakeSize(contentSize.width - 10, FLT_MAX);
  self.sourceEditor.textContainer.widthTracksTextView = YES;

  self.sourceEditorScrollView.documentView = self.sourceEditor;
  [self.textContentView addSubview:self.sourceEditorScrollView];
}

- (void)registerScrollUpdates
{
  if (self.scrollObserver != nil) {
    return;
  }

  __weak auto weakSelf = self;
  self.scrollObserver = [[NSNotificationCenter defaultCenter] addObserverForName:NSScrollViewDidLiveScrollNotification
                                                                          object:self.sourceEditorScrollView
                                                                           queue:[NSOperationQueue mainQueue]
                                                                      usingBlock:^(NSNotification *note) {
                                                                        [weakSelf.sourceEditor performSyntaxHighlight];
                                                                      }];
}

- (void)unregisterScrollUpdates
{
  if (self.scrollObserver != nil) {
    [[NSNotificationCenter defaultCenter] removeObserver:self.scrollObserver];
    self.scrollObserver = nil;
  }
}

- (void)setupOutlineView
{
  // Create scroll view - position below the search bar within the table content view
  CGFloat searchBarHeight = kSearchBarHeight;
  NSRect scrollFrame =
    NSMakeRect(0, 0, NSWidth(self.tableContentView.bounds), NSHeight(self.tableContentView.bounds) - searchBarHeight);
  self.scrollView = [[NSScrollView alloc] initWithFrame:scrollFrame];
  self.scrollView.autoresizingMask = NSViewWidthSizable | NSViewHeightSizable;
  self.scrollView.hasVerticalScroller = YES;
  self.scrollView.hasHorizontalScroller = YES;
  self.scrollView.autohidesScrollers = YES;
  self.scrollView.borderType = NSNoBorder;

  // Create outline view
  self.outlineView = [[DEJOutlineView alloc] initWithFrame:self.scrollView.bounds];
  self.outlineView.dataSource = self;
  self.outlineView.delegate = self;
  self.outlineView.rowHeight = kRowHeight;
  self.outlineView.indentationPerLevel = 16.0;
  self.outlineView.autoresizesOutlineColumn = NO;
  self.outlineView.usesAlternatingRowBackgroundColors = YES;
  self.outlineView.allowsMultipleSelection = NO;
  self.outlineView.allowsColumnReordering = NO;
  self.outlineView.allowsColumnResizing = YES;
  self.outlineView.columnAutoresizingStyle = NSTableViewLastColumnOnlyAutoresizingStyle;

  // Double-click on the value column opens the overflow popover for truncated values
  self.outlineView.doubleAction = @selector(outlineViewDoubleClicked:);
  self.outlineView.target = self;

  // Create columns
  [self setupColumns];

  // Set up header view
  NSTableHeaderView *headerView = [[NSTableHeaderView alloc] init];
  self.outlineView.headerView = headerView;

  // Add outline view to scroll view
  self.scrollView.documentView = self.outlineView;
  [self.tableContentView addSubview:self.scrollView];

  // Register for drag and drop
  [self.outlineView registerForDraggedTypes:@[ DEJNodePasteboardType ]];
  self.outlineView.draggingDestinationFeedbackStyle = NSTableViewDraggingDestinationFeedbackStyleGap;
}

- (void)setupColumns
{
  // Key column (40% width, minus type column)
  NSTableColumn *keyColumn = [[NSTableColumn alloc] initWithIdentifier:DEJOutlineColumnKey];
  keyColumn.title = @"Key";
  keyColumn.minWidth = 100;
  keyColumn.width = 200;
  keyColumn.resizingMask = NSTableColumnAutoresizingMask | NSTableColumnUserResizingMask;
  [self.outlineView addTableColumn:keyColumn];
  self.outlineView.outlineTableColumn = keyColumn;

  // Type column (fixed width)
  NSTableColumn *typeColumn = [[NSTableColumn alloc] initWithIdentifier:DEJOutlineColumnType];
  typeColumn.title = @"Type";
  typeColumn.minWidth = kTypeColumnWidth;
  typeColumn.maxWidth = kTypeColumnWidth;
  typeColumn.width = kTypeColumnWidth;
  typeColumn.resizingMask = NSTableColumnNoResizing;
  [self.outlineView addTableColumn:typeColumn];

  // Value column (remaining width)
  NSTableColumn *valueColumn = [[NSTableColumn alloc] initWithIdentifier:DEJOutlineColumnValue];
  valueColumn.title = @"Value";
  valueColumn.minWidth = 100;
  valueColumn.width = 300;
  valueColumn.resizingMask = NSTableColumnAutoresizingMask | NSTableColumnUserResizingMask;
  [self.outlineView addTableColumn:valueColumn];
}

#pragma mark - Search Setup

- (void)setupSearchBar
{
  CGFloat searchBarHeight = kSearchBarHeight;
  CGFloat buttonSpacing = 6.0;
  CGFloat resultsLabelWidth = 55.0;
  CGFloat searchFieldWidth = 180.0;

  // Container view for the search bar — positioned within the table content view
  NSView *searchBarContainer =
    [[NSView alloc] initWithFrame:NSMakeRect(0,
                                             NSHeight(self.tableContentView.bounds) - searchBarHeight,
                                             NSWidth(self.tableContentView.bounds),
                                             searchBarHeight)];
  searchBarContainer.autoresizingMask = NSViewWidthSizable | NSViewMinYMargin;

  // Calculate button positions from right edge
  CGFloat buttonY = (searchBarHeight - kToolbarButtonSize) / 2.0;
  CGFloat currentX = NSWidth(searchBarContainer.bounds) - kToolbarPadding;

  // Collapse All button (rightmost)
  self.collapseAllButton = [self createToolbarButtonWithSymbol:@"chevron.up.chevron.down"
                                                        action:@selector(collapseAll)
                                                       toolTip:@"Collapse All"];
  currentX -= kToolbarButtonSize;
  self.collapseAllButton.frame = NSMakeRect(currentX, buttonY, kToolbarButtonSize, kToolbarButtonSize);
  self.collapseAllButton.autoresizingMask = NSViewMinXMargin;
  [searchBarContainer addSubview:self.collapseAllButton];

  // Expand All button (left of Collapse All)
  currentX -= buttonSpacing;
  self.expandAllButton = [self createToolbarButtonWithSymbol:@"arrow.up.left.and.arrow.down.right"
                                                      action:@selector(expandAll)
                                                     toolTip:@"Expand All"];
  currentX -= kToolbarButtonSize;
  self.expandAllButton.frame = NSMakeRect(currentX, buttonY, kToolbarButtonSize, kToolbarButtonSize);
  self.expandAllButton.autoresizingMask = NSViewMinXMargin;
  [searchBarContainer addSubview:self.expandAllButton];

  // JSON Path results label (left of buttons)
  currentX -= buttonSpacing * 2;
  currentX -= resultsLabelWidth;
  self.jsonPathResultsLabel =
    [[NSTextField alloc] initWithFrame:NSMakeRect(currentX, buttonY, resultsLabelWidth, kToolbarButtonSize)];
  self.jsonPathResultsLabel.bezeled = NO;
  self.jsonPathResultsLabel.editable = NO;
  self.jsonPathResultsLabel.drawsBackground = NO;
  self.jsonPathResultsLabel.alignment = NSTextAlignmentRight;
  self.jsonPathResultsLabel.font = [NSFont systemFontOfSize:11];
  self.jsonPathResultsLabel.textColor = [NSColor secondaryLabelColor];
  self.jsonPathResultsLabel.stringValue = @"";
  self.jsonPathResultsLabel.autoresizingMask = NSViewMinXMargin;
  [searchBarContainer addSubview:self.jsonPathResultsLabel];

  // JSON Path spinner (left of results label, hidden by default)
  CGFloat spinnerSize = 16;
  currentX -= buttonSpacing;
  currentX -= spinnerSize;
  self.jsonPathSpinner = [[NSProgressIndicator alloc]
    initWithFrame:NSMakeRect(currentX, buttonY + (kToolbarButtonSize - spinnerSize) / 2, spinnerSize, spinnerSize)];
  self.jsonPathSpinner.style = NSProgressIndicatorStyleSpinning;
  self.jsonPathSpinner.controlSize = NSControlSizeSmall;
  self.jsonPathSpinner.displayedWhenStopped = NO;
  self.jsonPathSpinner.autoresizingMask = NSViewMinXMargin;
  [searchBarContainer addSubview:self.jsonPathSpinner];

  // Calculate JSON Path field position (after search field and its results label)
  CGFloat jsonPathFieldX = kToolbarPadding + searchFieldWidth + buttonSpacing + resultsLabelWidth + buttonSpacing;
  CGFloat jsonPathFieldWidth = currentX - buttonSpacing - jsonPathFieldX;

  // JSON Path filter field takes all remaining width
  self.jsonPathField =
    [[NSTextField alloc] initWithFrame:NSMakeRect(jsonPathFieldX, buttonY, jsonPathFieldWidth, kToolbarButtonSize)];
  self.jsonPathField.placeholderString = @"JSON Path filter (e.g. .store.book[0].author, ..price)";
  self.jsonPathField.delegate = self;
  self.jsonPathField.bezelStyle = NSTextFieldRoundedBezel;
  self.jsonPathField.font = [NSFont systemFontOfSize:11];
  self.jsonPathField.autoresizingMask = NSViewWidthSizable;
  [searchBarContainer addSubview:self.jsonPathField];

  // Search field (leftmost, fixed width)
  CGFloat searchFieldX = kToolbarPadding;
  self.searchField =
    [[NSSearchField alloc] initWithFrame:NSMakeRect(searchFieldX, buttonY, searchFieldWidth, kToolbarButtonSize)];
  self.searchField.placeholderString = @"Search";
  self.searchField.delegate = self;
  self.searchField.sendsSearchStringImmediately = YES;
  self.searchField.autoresizingMask = NSViewMaxXMargin;
  [searchBarContainer addSubview:self.searchField];

  // Search results label (right of search field, fixed position)
  CGFloat resultsLabelX = searchFieldX + searchFieldWidth + buttonSpacing;
  self.resultsLabel =
    [[NSTextField alloc] initWithFrame:NSMakeRect(resultsLabelX, buttonY, resultsLabelWidth, kToolbarButtonSize)];
  self.resultsLabel.bezeled = NO;
  self.resultsLabel.editable = NO;
  self.resultsLabel.drawsBackground = NO;
  self.resultsLabel.alignment = NSTextAlignmentLeft;
  self.resultsLabel.font = [NSFont systemFontOfSize:11];
  self.resultsLabel.textColor = [NSColor secondaryLabelColor];
  self.resultsLabel.stringValue = @"";
  self.resultsLabel.autoresizingMask = NSViewMaxXMargin;
  [searchBarContainer addSubview:self.resultsLabel];

  [self.tableContentView addSubview:searchBarContainer];
}

- (NSButton *)createToolbarButtonWithSymbol:(NSString *)symbolName action:(SEL)action toolTip:(NSString *)toolTip
{
  NSButton *button = [[NSButton alloc] initWithFrame:NSZeroRect];
  button.bezelStyle = NSBezelStyleInline;
  button.bordered = NO;
  button.target = self;
  button.action = action;
  button.toolTip = toolTip;

  NSImage *image = [NSImage imageWithSystemSymbolName:symbolName accessibilityDescription:toolTip];
  if (image) {
    NSImageSymbolConfiguration *config = [NSImageSymbolConfiguration configurationWithPointSize:12
                                                                                         weight:NSFontWeightRegular];
    button.image = [image imageWithSymbolConfiguration:config];
    button.imagePosition = NSImageOnly;
    button.contentTintColor = [NSColor secondaryLabelColor];
  }

  return button;
}

- (void)setupSearchController
{
  self.searchController = [[DEJSearchController alloc] init];
  self.searchController.delegate = self;
}

#pragma mark - DEJTabViewDelegate

- (void)ensureOutlineViewSetUp
{
  if (self.outlineView != nil) {
    return;
  }
  [self setupSearchBar];
  [self setupOutlineView];
  [self setupSearchController];
}

- (void)tabItemSelected:(DEJTabItem *)tabItem atIndex:(NSUInteger)index
{
  if (_tabIndexDidChange) {
    _tabIndexDidChange(index);
  }

  if (index == 0) {
    [self ensureOutlineViewSetUp];
    // Switching to Table tab — parse JSON from text editor and reload outline
    [self syncFromTextEditorToDocument];
    [self unregisterScrollUpdates];
  } else if (index == 1) {
    // Switching to Text tab — serialize document to JSON and show in text editor
    [self syncFromDocumentToTextEditor];
    [self registerScrollUpdates];
    [self.view.window makeFirstResponder:self.sourceEditor];
  }
}

- (void)syncFromDocumentToTextEditor
{
  DEJNode *root = self.document.rootNode;

  if (root == nil || root.type == DEJNodeTypeNull) {
    [self.sourceEditor.textStorage setAttributedString:[[NSAttributedString alloc] initWithString:@""]];
    self.sourceEditor.editable = !self.isReadOnly;
    return;
  }

  NSString *jsonString = nil;
  BOOL hasOpaqueNodes = [self.document containsOpaqueNodes];
  if (hasOpaqueNodes) {
    jsonString = [self.document jsonStringReplacingOpaqueValuesWithProvider:self.opaqueValueProvider];
  } else {
    jsonString = [self.document jsonString];
  }

  if (jsonString != nil) {
    [self.sourceEditor.textStorage setAttributedString:[[NSAttributedString alloc] initWithString:jsonString]];
    [self.sourceEditor.layoutManager ensureLayoutForCharacterRange:NSMakeRange(0, self.sourceEditor.string.length)];
    [self.sourceEditor invalidateAndPerformSyntaxHighlight];
  }
  self.sourceEditor.editable = !self.isReadOnly && !hasOpaqueNodes;
}

- (void)syncFromTextEditorToDocument
{
  NSString *text =
    [self.sourceEditor.string stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];

  if (text.length == 0) {
    self.document = [DEJDocument documentWithObject:[NSNull null]];
    [self.errorView hide];
    return;
  }

  NSData *data = [text dataUsingEncoding:NSUTF8StringEncoding];
  NSError *error = nil;
  DEJDocument *newDocument = [DEJDocument documentWithData:data error:&error];
  if (newDocument != nil) {
    self.document = newDocument;
    [self.errorView hide];
  } else {
    [self.errorView showError:error];
  }
}

#pragma mark - Properties

- (void)setDocument:(DEJDocument *)document
{
  // Remove delegate from old document's undo manager
  if (_document) {
    _document.undoManager.delegate = nil;
  }

  _document = document;

  // Clear manually collapsed nodes when document changes
  [self.manuallyCollapsedNodes removeAllObjects];

  // Set delegate on new document's undo manager
  if (_document) {
    _document.undoManager.delegate = self;
  }

  // Update search controller root node
  self.searchController.rootNode = _document.rootNode;
  [self.searchController clearSearch];

  // Only reload the outline view if it has been set up
  if (self.outlineView != nil) {
    [self reloadData];

    // Always expand the root node so users can see immediate children
    // This provides a better first impression than just showing "Root" collapsed
    if (_document != nil && _document.rootNode != nil) {
      [self.outlineView expandItem:_document.rootNode];
    }

    // If startsCollapsed is NO, expand everything else too
    if (_document != nil && !_startsCollapsed) {
      [self expandAll];
    }
  }

  // If the Text tab is currently selected, sync the document to the text editor
  if (self.isViewLoaded && self.tabView.indexSelected == 1) {
    [self syncFromDocumentToTextEditor];
    [self registerScrollUpdates];
  }
}

#pragma mark - Public Methods

- (void)expandAll
{
  // Clear any fast-collapsed state
  [self.manuallyCollapsedNodes removeAllObjects];

  // Reload data to ensure all children are visible (not hidden by fast collapse)
  [self.outlineView reloadData];

  // Now expand everything using standard expand
  [(DEJOutlineView *)self.outlineView standardExpandItem:nil expandChildren:YES];
}

- (void)collapseAll
{
  DEJNode *rootNode = self.document.rootNode;
  if (rootNode == nil) {
    return;
  }

  // Clear any previous state
  [self.manuallyCollapsedNodes removeAllObjects];

  // Add ALL expandable descendant nodes to the collapsed set
  // This is fast - pure memory operations, no NSOutlineView calls
  [self addExpandableDescendantsToCollapsedSet:rootNode];

  // Reload data - data source now reports 0 children for all collapsed nodes
  [self.outlineView reloadData];

  // Expand just the root so we can see its immediate children (which appear collapsed)
  [(DEJOutlineView *)self.outlineView standardExpandItem:rootNode expandChildren:NO];
}

/// Recursively adds all expandable nodes under `node` to the manuallyCollapsedNodes set.
/// This is fast because it's pure memory iteration - no NSOutlineView calls.
- (void)addExpandableDescendantsToCollapsedSet:(DEJNode *)node
{
  for (DEJNode *child in node.children) {
    if (child.children.count > 0) {
      // This node has children, so it's expandable - mark as collapsed
      [self.manuallyCollapsedNodes addObject:child];
      // Recursively process its descendants too
      [self addExpandableDescendantsToCollapsedSet:child];
    }
  }
}

#pragma mark - Fast Collapse/Expand (Data Source Based)

/// Collapses an item by hiding its children from the data source, bypassing NSOutlineView's
/// expensive recursive collapse. Much faster for large trees.
- (void)fastCollapseItem:(DEJNode *)item
{
  if (item == nil || ![self.outlineView isItemExpanded:item]) {
    return;
  }

  // Mark as manually collapsed - data source will report 0 children
  // item is guaranteed non-nil here due to the check above
  DEJNode *nonNullItem = item;
  [self.manuallyCollapsedNodes addObject:nonNullItem];

  // Reload just this item with children - removes child rows without recursion
  [self.outlineView reloadItem:item reloadChildren:YES];
}

/// Expands a manually-collapsed item by restoring its children to the data source.
- (void)fastExpandItem:(DEJNode *)item
{
  if (item == nil) {
    return;
  }

  // Remove from manually collapsed set - data source will report actual children
  // item is guaranteed non-nil here due to the check above
  DEJNode *nonNullItem = item;
  [self.manuallyCollapsedNodes removeObject:nonNullItem];

  // Reload to show children again
  [self.outlineView reloadItem:item reloadChildren:YES];
}

- (void)reloadData
{
  [self.outlineView reloadData];

  // Root node should always stay expanded for better UX
  // This ensures the app behaves the same as before introducing the visible Root row
  DEJNode *rootNode = self.document.rootNode;
  if (rootNode != nil) {
    [self.outlineView expandItem:rootNode];
  }
}

- (void)commitPendingEdits
{
  // If the Text tab is active, sync its content back to the document
  if (self.tabView.indexSelected == 1) {
    [self syncFromTextEditorToDocument];
  }
}

#pragma mark - NSOutlineViewDataSource

- (NSInteger)outlineView:(NSOutlineView *)outlineView numberOfChildrenOfItem:(id)item
{
  if (self.document == nil) {
    return 0;
  }

  // If item is manually collapsed via our fast collapse, report 0 children
  // This bypasses NSOutlineView's expensive recursive collapse entirely
  if (item != nil && [self.manuallyCollapsedNodes containsObject:(DEJNode *)item]) {
    return 0;
  }

  // If JSON Path filter is active, filter children
  if (self.filteredNodes != nil) {
    if (item == nil) {
      // Root level: always show the root node itself
      return [self nodeIsVisibleWithFilter:self.document.rootNode] ? 1 : 0;
    }

    DEJNode *node = DESafeCastToClass(item, DEJNode);
    NSInteger count = 0;
    for (DEJNode *child in node.children) {
      if ([self nodeIsVisibleWithFilter:child]) {
        count++;
      }
    }
    return count;
  }

  if (item == nil) {
    // Root level: always show the root node itself (like Xcode plist editor)
    return 1;
  }

  DEJNode *node = DESafeCastToClass(item, DEJNode);
  return static_cast<NSInteger>(node.childCount);
}

- (id)outlineView:(NSOutlineView *)outlineView child:(NSInteger)index ofItem:(id)item
{
  if (self.document == nil) {
    return nil;
  }

  DEJNode *rootNode = self.document.rootNode;
  if (rootNode == nil) {
    return nil;
  }

  // If JSON Path filter is active, return only visible children
  if (self.filteredNodes != nil) {
    if (item == nil) {
      // Root level: return the root node itself (like Xcode plist editor)
      return rootNode;
    }

    DEJNode *node = DESafeCastToClass(item, DEJNode);
    NSInteger visibleIndex = 0;
    for (DEJNode *child in node.children) {
      if ([self nodeIsVisibleWithFilter:child]) {
        if (visibleIndex == index) {
          return child;
        }
        visibleIndex++;
      }
    }
    return nil;
  }

  if (item == nil) {
    // Root level: return the root node itself (like Xcode plist editor)
    return rootNode;
  }

  DEJNode *node = DESafeCastToClass(item, DEJNode);
  return node.children[static_cast<NSUInteger>(index)];
}

- (BOOL)outlineView:(NSOutlineView *)outlineView isItemExpandable:(id)item
{
  if (item == nil) {
    return NO;
  }

  DEJNode *node = DESafeCastToClass(item, DEJNode);
  return [node isExpandable];
}

#pragma mark - Drag & Drop Support

- (BOOL)outlineView:(NSOutlineView *)outlineView writeItems:(NSArray *)items toPasteboard:(NSPasteboard *)pasteboard
{
  // Disable drag in read-only mode
  if (self.readOnly) {
    return NO;
  }

  if (items.count != 1) {
    return NO;
  }

  DEJNode *node = items[0];

  // Don't allow dragging the root node or filtered nodes
  if (node.parent == nil) {
    return NO;
  }

  // Serialize the node to pasteboard
  // Wrap the jsonObject in an array to ensure valid JSON serialization
  // (NSJSONSerialization requires top-level array or dictionary)
  NSError *error = nil;
  id jsonObject = [node jsonObject];
  NSArray *wrapper = @[ jsonObject ?: [NSNull null] ];
  NSData *data = [NSJSONSerialization dataWithJSONObject:wrapper options:0 error:&error];
  if (error || data == nil) {
    return NO;
  }

  // Store both the JSON data and a reference identifier for internal moves
  [pasteboard declareTypes:@[ DEJNodePasteboardType ] owner:self];
  [pasteboard setData:data forType:DEJNodePasteboardType];

  // Store the node's address as a property list for identification during the drag
  NSString *nodeAddress = [NSString stringWithFormat:@"%p", node];
  [pasteboard setPropertyList:nodeAddress forType:DEJNodePasteboardType];

  return YES;
}

- (NSDragOperation)outlineView:(NSOutlineView *)outlineView
                  validateDrop:(id<NSDraggingInfo>)info
                  proposedItem:(id)item
            proposedChildIndex:(NSInteger)index
{
  // Get the dragged node address from pasteboard
  NSPasteboard *pasteboard = [info draggingPasteboard];
  NSString *nodeAddress = [pasteboard propertyListForType:DEJNodePasteboardType];
  if (nodeAddress == nil) {
    return NSDragOperationNone;
  }

  // Find the dragged node by its address
  DEJNode *draggedNode = nil;
  unsigned long long address = 0;
  NSScanner *scanner = [NSScanner scannerWithString:nodeAddress];
  if ([scanner scanHexLongLong:&address]) {
    draggedNode = (__bridge DEJNode *)(void *)address;
  }

  if (draggedNode == nil) {
    return NSDragOperationNone;
  }

  // Determine target parent
  DEJNode *targetParent = nil;
  if (item == nil) {
    // Dropping at root level
    targetParent = self.document.rootNode;
  } else {
    targetParent = DESafeCastToClass(item, DEJNode);
  }

  // Can't drop on self
  if (targetParent == draggedNode) {
    return NSDragOperationNone;
  }

  // Can't drop into a descendant
  DEJNode *ancestor = targetParent;
  while (ancestor != nil) {
    if (ancestor == draggedNode) {
      return NSDragOperationNone;
    }
    ancestor = ancestor.parent;
  }

  // Target must be a container
  if (!DEJNodeTypeIsContainer(targetParent.type)) {
    return NSDragOperationNone;
  }

  // Prevent reordering within the same Object parent.
  // JSON objects are unordered collections, so reordering keys has no semantic meaning.
  // Only arrays should allow reordering within the same parent.
  if (draggedNode.parent == targetParent && targetParent.type == DEJNodeTypeObject) {
    return NSDragOperationNone;
  }

  // index < 0 means "on" the item (not between items)
  // For objects, we'll allow this and append to the end
  // For arrays, we need a specific index
  if (index < 0) {
    // Retarget to append at the end
    [outlineView setDropItem:item dropChildIndex:targetParent.childCount];
    return NSDragOperationMove;
  }

  return NSDragOperationMove;
}

- (BOOL)outlineView:(NSOutlineView *)outlineView
         acceptDrop:(id<NSDraggingInfo>)info
               item:(id)item
         childIndex:(NSInteger)index
{
  // Get the dragged node address from pasteboard
  NSPasteboard *pasteboard = [info draggingPasteboard];
  NSString *nodeAddress = [pasteboard propertyListForType:DEJNodePasteboardType];
  if (nodeAddress == nil) {
    return NO;
  }

  // Find the dragged node by its address
  DEJNode *draggedNode = nil;
  unsigned long long address = 0;
  NSScanner *scanner = [NSScanner scannerWithString:nodeAddress];
  if ([scanner scanHexLongLong:&address]) {
    draggedNode = (__bridge DEJNode *)(void *)address;
  }

  if (draggedNode == nil) {
    return NO;
  }

  // Determine target parent
  DEJNode *targetParent = nil;
  if (item == nil) {
    targetParent = self.document.rootNode;
  } else {
    targetParent = DESafeCastToClass(item, DEJNode);
  }

  // Validate drop
  if (!DEJNodeTypeIsContainer(targetParent.type)) {
    return NO;
  }

  // Capture state for undo
  DEJNode *oldParent = draggedNode.parent;
  NSUInteger oldIndex = [oldParent indexOfChild:draggedNode];
  NSString *oldKey = draggedNode.key;

  // Handle key assignment for objects
  if (targetParent.type == DEJNodeTypeObject) {
    // If moving to a new object parent, may need to assign a unique key
    if (targetParent != oldParent || oldParent.type == DEJNodeTypeArray) {
      NSString *baseKey = draggedNode.key ?: @"item";
      NSString *newKey = [self uniqueKeyForParent:targetParent baseKey:baseKey excludingNode:draggedNode];
      draggedNode.key = newKey;
    }
  } else if (targetParent.type == DEJNodeTypeArray) {
    // Array items don't have keys
    draggedNode.key = nil;
  }

  // Perform the move
  NSUInteger targetIndex = (index >= 0) ? static_cast<NSUInteger>(index) : targetParent.childCount;
  [targetParent moveNode:draggedNode toIndex:targetIndex];

  // Calculate the actual new index after the move
  NSUInteger newIndex = [targetParent indexOfChild:draggedNode];

  // Register undo - capture old key for restore
  [self.document.undoManager registerMoveNode:draggedNode
                                   fromParent:oldParent
                                      atIndex:oldIndex
                                     toParent:targetParent
                                      atIndex:newIndex];

  // If key changed, register that too as a separate undo operation grouped with the move
  if (![draggedNode.key isEqualToString:oldKey] && (oldKey != nil || draggedNode.key != nil)) {
    [self.document.undoManager registerKeyChangeForNode:draggedNode oldKey:oldKey];
  }

  [self.document markModified];

  // Reload the outline view (use self.reloadData to keep root expanded)
  [self reloadData];

  // Select the moved node
  NSInteger row = [self.outlineView rowForItem:draggedNode];
  if (row >= 0) {
    [self.outlineView selectRowIndexes:[NSIndexSet indexSetWithIndex:(NSUInteger)row] byExtendingSelection:NO];
  }

  return YES;
}

- (NSString *)uniqueKeyForParent:(DEJNode *)parent baseKey:(NSString *)baseKey excludingNode:(DEJNode *)excludeNode
{
  NSMutableSet<NSString *> *existingKeys = [NSMutableSet set];
  for (DEJNode *child in parent.children) {
    if (child != excludeNode && child.key != nil) {
      NSString *childKey = child.key;
      [existingKeys addObject:childKey];
    }
  }

  if (![existingKeys containsObject:baseKey]) {
    return baseKey;
  }

  // Generate a unique key by appending a number
  NSInteger suffix = 2;
  NSString *newKey;
  do {
    newKey = [NSString stringWithFormat:@"%@%ld", baseKey, (long)suffix];
    suffix++;
  } while ([existingKeys containsObject:newKey]);

  return newKey;
}

#pragma mark - NSOutlineViewDelegate

- (NSView *)outlineView:(NSOutlineView *)outlineView viewForTableColumn:(NSTableColumn *)tableColumn item:(id)item
{
  DEJNode *node = (DEJNode *)item;
  NSUserInterfaceItemIdentifier columnIdentifier = tableColumn.identifier;

  if ([columnIdentifier isEqualToString:DEJOutlineColumnKey]) {
    return [self keyViewForNode:node inOutlineView:outlineView];
  } else if ([columnIdentifier isEqualToString:DEJOutlineColumnType]) {
    return [self typeViewForNode:node inOutlineView:outlineView];
  } else if ([columnIdentifier isEqualToString:DEJOutlineColumnValue]) {
    return [self valueViewForNode:node inOutlineView:outlineView];
  }

  return nil;
}

- (CGFloat)outlineView:(NSOutlineView *)outlineView heightOfRowByItem:(id)item
{
  return kRowHeight;
}

- (NSTableRowView *)outlineView:(NSOutlineView *)outlineView rowViewForItem:(id)item
{
  DEJRowView *rowView = [outlineView makeViewWithIdentifier:kRowViewIdentifier owner:self];

  if (rowView == nil) {
    rowView = [[DEJRowView alloc] initWithFrame:NSZeroRect];
    rowView.identifier = kRowViewIdentifier;
  }

  DEJNode *node = DESafeCastToClass(item, DEJNode);
  rowView.node = node;
  rowView.delegate = self;
  rowView.readOnly = self.readOnly;

  // Update search highlighting
  BOOL isMatch = [self.searchController nodeMatchesSearch:node];
  BOOL isCurrent = [self.searchController isCurrentMatch:node];
  rowView.isSearchMatch = isMatch;
  rowView.isCurrentSearchMatch = isCurrent;

  return rowView;
}

#pragma mark - Cell View Creation

- (NSTableCellView *)keyViewForNode:(DEJNode *)node inOutlineView:(NSOutlineView *)outlineView
{
  DEJKeyCellView *cellView = [outlineView makeViewWithIdentifier:kKeyCellIdentifier owner:self];

  if (cellView == nil) {
    cellView = [[DEJKeyCellView alloc] initWithFrame:NSZeroRect];
    cellView.identifier = kKeyCellIdentifier;
  }

  cellView.delegate = self;
  cellView.readOnly = self.readOnly;
  [cellView configureWithNode:node];
  return cellView;
}

- (NSTableCellView *)typeViewForNode:(DEJNode *)node inOutlineView:(NSOutlineView *)outlineView
{
  DEJTypeCellView *cellView = [outlineView makeViewWithIdentifier:kTypeCellIdentifier owner:self];

  if (cellView == nil) {
    cellView = [[DEJTypeCellView alloc] initWithFrame:NSZeroRect];
    cellView.identifier = kTypeCellIdentifier;
  }

  cellView.delegate = self;
  cellView.readOnly = self.readOnly;
  [cellView configureWithNode:node];
  return cellView;
}

- (NSTableCellView *)valueViewForNode:(DEJNode *)node inOutlineView:(NSOutlineView *)outlineView
{
  DEJValueCellView *cellView = [outlineView makeViewWithIdentifier:kValueCellIdentifier owner:self];

  if (cellView == nil) {
    cellView = [[DEJValueCellView alloc] initWithFrame:NSZeroRect];
    cellView.identifier = kValueCellIdentifier;
  }

  cellView.delegate = self;
  cellView.readOnly = self.readOnly;
  cellView.opaqueValueProvider = self.opaqueValueProvider;
  [cellView configureWithNode:node];
  return cellView;
}

#pragma mark - DEJCellViewDelegate

/// Returns YES if the Value column cell for the given node currently has truncated text.
- (BOOL)_isValueTruncatedForNode:(DEJNode *)node
{
  NSInteger row = [self.outlineView rowForItem:node];
  if (row < 0) {
    return NO;
  }
  NSInteger valueColumnIndex = [self.outlineView columnWithIdentifier:DEJOutlineColumnValue];
  if (valueColumnIndex < 0) {
    return NO;
  }
  DEJValueCellView *cellView =
    DESafeCastToClass([self.outlineView viewAtColumn:valueColumnIndex row:row makeIfNecessary:NO], DEJValueCellView);
  return cellView != nil && cellView.isTruncated;
}

/// Returns YES if the Value column cell for the given node has a plugin editor view with popover support.
- (BOOL)_hasPluginPopoverForNode:(DEJNode *)node
{
  NSInteger row = [self.outlineView rowForItem:node];
  if (row < 0) {
    return NO;
  }
  NSInteger valueColumnIndex = [self.outlineView columnWithIdentifier:DEJOutlineColumnValue];
  if (valueColumnIndex < 0) {
    return NO;
  }
  DEJValueCellView *cellView =
    DESafeCastToClass([self.outlineView viewAtColumn:valueColumnIndex row:row makeIfNecessary:NO], DEJValueCellView);
  if (cellView == nil) {
    return NO;
  }
  NSView *pluginView = cellView.pluginEditorView;
  return pluginView != nil && [pluginView respondsToSelector:@selector(showImagePopover)];
}

#pragma mark - Outline View Double-Click & Edit Gating

- (BOOL)outlineView:(NSOutlineView *)outlineView shouldEditTableColumn:(NSTableColumn *)tableColumn item:(id)item
{
  if ([tableColumn.identifier isEqualToString:DEJOutlineColumnValue]) {
    DEJNode *node = (DEJNode *)item;
    if ([self _isValueTruncatedForNode:node]) {
      return NO;
    }
    if ([self _hasPluginPopoverForNode:node]) {
      return NO;
    }
  }
  return YES;
}

- (void)outlineViewDoubleClicked:(id)sender
{
  NSInteger clickedRow = self.outlineView.clickedRow;
  NSInteger clickedColumn = self.outlineView.clickedColumn;
  if (clickedRow < 0 || clickedColumn < 0) {
    return;
  }

  NSTableColumn *column = self.outlineView.tableColumns[clickedColumn];
  if (![column.identifier isEqualToString:DEJOutlineColumnValue]) {
    return;
  }

  DEJValueCellView *cellView = DESafeCastToClass(
    [self.outlineView viewAtColumn:clickedColumn row:clickedRow makeIfNecessary:NO], DEJValueCellView);
  if (cellView == nil) {
    return;
  }

  if (cellView.isTruncated) {
    [cellView showOverflowPopover];
    return;
  }

  DEJNode *node = (DEJNode *)[self.outlineView itemAtRow:clickedRow];
  if (node != nil && node.type == DEJNodeTypeOpaque) {
    [cellView showFullImagePopover];
    return;
  }

  NSView *pluginView = cellView.pluginEditorView;
  if (pluginView != nil && [pluginView respondsToSelector:@selector(showImagePopover)]) {
    [(id<DEJPluginPopoverPresenting>)pluginView showImagePopover];
    return;
  }
}

- (void)cellViewDidChangeKey:(NSString *)newKey forNode:(DEJNode *)node
{
  if (node == nil || !node.isKeyEditable) {
    return;
  }

  // Capture old key before making the change
  NSString *oldKey = node.key;

  // Make the change first
  node.key = newKey;

  // Register undo AFTER making the change (so it captures the new value)
  [self.document.undoManager registerKeyChangeForNode:node oldKey:oldKey];

  [self.document markModified];

  // Reload the specific row to update display
  NSInteger row = [self.outlineView rowForItem:node];
  if (row >= 0) {
    [self.outlineView reloadDataForRowIndexes:[NSIndexSet indexSetWithIndex:static_cast<NSUInteger>(row)]
                                columnIndexes:[NSIndexSet indexSetWithIndex:0]];
  }
}

- (void)cellViewDidChangeType:(NSInteger)newType forNode:(DEJNode *)node
{
  if (node == nil) {
    return;
  }

  // Capture snapshot before type change for undo
  DEJNodeSnapshot *beforeSnapshot = [DEJNodeSnapshot deepSnapshotWithNode:node];

  BOOL wasExpandable = [node isExpandable];
  [node convertToType:static_cast<DEJNodeType>(newType)];
  BOOL isExpandable = [node isExpandable];

  // Register undo after the change (we need both before and after states)
  [self.document.undoManager registerTypeChangeForNode:node beforeSnapshot:beforeSnapshot];
  [self.document markModified];

  // Reload the node to update all columns
  NSInteger row = [self.outlineView rowForItem:node];
  if (row >= 0) {
    // If expandability changed, we need to reload the item
    if (wasExpandable != isExpandable) {
      [self.outlineView reloadItem:node reloadChildren:YES];
    } else {
      [self.outlineView reloadDataForRowIndexes:[NSIndexSet indexSetWithIndex:static_cast<NSUInteger>(row)]
                                  columnIndexes:[NSIndexSet indexSetWithIndexesInRange:NSMakeRange(0, 3)]];
    }
  }

  // Update parent's display value if this node is a child
  if (node.parent != nil) {
    NSInteger parentRow = [self.outlineView rowForItem:node.parent];
    if (parentRow >= 0) {
      [self.outlineView reloadDataForRowIndexes:[NSIndexSet indexSetWithIndex:static_cast<NSUInteger>(parentRow)]
                                  columnIndexes:[NSIndexSet indexSetWithIndex:2]];
    }
  }
}

- (void)cellViewDidChangeValue:(id)newValue forNode:(DEJNode *)node
{
  if (node == nil || !node.isValueEditable) {
    return;
  }

  // Capture old value before making the change
  id oldValue = node.value;

  // Make the change first
  node.value = newValue;

  // Register undo AFTER making the change (so it captures the new value)
  [self.document.undoManager registerValueChangeForNode:node oldValue:oldValue];

  [self.document markModified];

  // Reload the value column
  NSInteger row = [self.outlineView rowForItem:node];
  if (row >= 0) {
    [self.outlineView reloadDataForRowIndexes:[NSIndexSet indexSetWithIndex:static_cast<NSUInteger>(row)]
                                columnIndexes:[NSIndexSet indexSetWithIndex:2]];
  }
}

#pragma mark - DEJUndoManagerDelegate

- (void)undoManagerDidUndoOrRedo
{
  // Reload the entire outline view after undo/redo
  [self reloadData];
}

#pragma mark - Undo Support

- (NSUndoManager *)undoManager
{
  // Return the underlying NSUndoManager so the responder chain can find it
  return self.document.undoManager.undoManager;
}

- (BOOL)canUndo
{
  return self.document.undoManager.canUndo;
}

- (BOOL)canRedo
{
  return self.document.undoManager.canRedo;
}

- (IBAction)undo:(id)sender
{
  [self.document.undoManager undo];
}

- (IBAction)redo:(id)sender
{
  [self.document.undoManager redo];
}

- (BOOL)validateMenuItem:(NSMenuItem *)menuItem
{
  SEL action = menuItem.action;

  if (action == @selector(undo:)) {
    NSString *title = self.document.undoManager.undoMenuItemTitle ?: @"Undo";
    menuItem.title = title;
    return self.canUndo;
  }

  if (action == @selector(redo:)) {
    NSString *title = self.document.undoManager.redoMenuItemTitle ?: @"Redo";
    menuItem.title = title;
    return self.canRedo;
  }

  if (action == @selector(delete:)) {
    return [self selectedNode] != nil;
  }

  if (action == @selector(copy:)) {
    return [self selectedNode] != nil;
  }

  if (action == @selector(cut:)) {
    DEJNode *node = [self selectedNode];
    return node != nil && node.parent != nil;
  }

  if (action == @selector(paste:)) {
    return [self canPaste] && [self selectedNode] != nil;
  }

  if (action == @selector(duplicate:)) {
    DEJNode *node = [self selectedNode];
    return node != nil && node.parent != nil;
  }

  if (action == @selector(findNext:) || action == @selector(findPrevious:)) {
    return self.searchController.matchCount > 0;
  }

  return YES;
}

#pragma mark - DEJRowViewDelegate

- (void)rowViewDidClickAdd:(DEJNode *)node
{
  [self addNodeRelativeTo:node];
}

- (void)rowViewDidClickDelete:(DEJNode *)node
{
  [self deleteNode:node];
}

- (void)rowViewDidBeginHover:(DEJRowView *)rowView
{
  // Global hover coordination: ensure only one row shows buttons at a time
  if (self.currentlyHoveredRow != rowView) {
    // Hide buttons on the previous row immediately
    [self.currentlyHoveredRow hideButtonsImmediately];
    self.currentlyHoveredRow = rowView;
  }
}

- (void)rowViewDidEndHover:(DEJRowView *)rowView
{
  // Clear the tracking if this row is exiting
  if (self.currentlyHoveredRow == rowView) {
    self.currentlyHoveredRow = nil;
  }
}

#pragma mark - Add/Delete Operations

- (DEJNode *)selectedNode
{
  NSInteger selectedRow = self.outlineView.selectedRow;
  if (selectedRow < 0) {
    return nil;
  }
  return [self.outlineView itemAtRow:selectedRow];
}

- (void)addNodeRelativeTo:(DEJNode *)node
{
  if (node == nil) {
    return;
  }

  DEJNode *parent = nil;
  NSUInteger insertIndex = 0;

  // Determine where to add the new node
  if (DEJNodeTypeIsContainer(node.type) && [self.outlineView isItemExpanded:node]) {
    // Add as child of expanded container
    parent = node;
    insertIndex = node.childCount;
  } else if (node.parent != nil) {
    // Add as sibling after this node
    parent = node.parent;
    NSUInteger nodeIndex = [parent indexOfChild:node];
    insertIndex = nodeIndex + 1;

    // Ensure parent is expanded so the new sibling is visible
    if (![self.outlineView isItemExpanded:parent]) {
      [self.outlineView expandItem:parent];
    }
  } else {
    // Node is root - add as child if container
    if (DEJNodeTypeIsContainer(node.type)) {
      parent = node;
      insertIndex = node.childCount;

      // Expand root if needed
      if (![self.outlineView isItemExpanded:node]) {
        [self.outlineView expandItem:node];
      }
    } else {
      // Can't add to scalar root
      return;
    }
  }

  // Create new node with appropriate type
  DEJNode *newNode = [DEJNode nodeWithType:DEJNodeTypeString];

  // Set key for object children
  if (parent.type == DEJNodeTypeObject) {
    newNode.key = [self uniqueKeyForParent:parent baseKey:@"newKey"];
  }

  // Set default value
  newNode.value = @"";

  // Insert the node
  [parent insertChild:newNode atIndex:insertIndex];

  // Register undo
  [self.document.undoManager registerAddNode:newNode toParent:parent atIndex:insertIndex];
  [self.document markModified];

  // Reload and select the new node (use self.reloadData to keep root expanded)
  [self reloadData];

  NSInteger newRow = [self.outlineView rowForItem:newNode];
  if (newRow >= 0) {
    [self.outlineView selectRowIndexes:[NSIndexSet indexSetWithIndex:static_cast<NSUInteger>(newRow)]
                  byExtendingSelection:NO];
    [self.outlineView scrollRowToVisible:newRow];
  }
}

- (NSString *)uniqueKeyForParent:(DEJNode *)parent baseKey:(NSString *)baseKey
{
  NSMutableSet *existingKeys = [NSMutableSet set];
  for (DEJNode *child in parent.children) {
    NSString *key = child.key;
    if (key != nil) {
      [existingKeys addObject:key];
    }
  }

  if (![existingKeys containsObject:baseKey]) {
    return baseKey;
  }

  NSInteger suffix = 1;
  NSString *candidateKey;
  do {
    candidateKey = [NSString stringWithFormat:@"%@%ld", baseKey, (long)suffix];
    suffix++;
  } while ([existingKeys containsObject:candidateKey]);

  return candidateKey;
}

- (void)deleteNode:(DEJNode *)node
{
  if (node == nil) {
    return;
  }

  DEJNode *parent = node.parent;
  if (parent == nil) {
    // Can't delete root node
    return;
  }

  NSUInteger index = [parent indexOfChild:node];

  // Take snapshot before deletion for undo
  DEJNodeSnapshot *snapshot = [DEJNodeSnapshot deepSnapshotWithNode:node];

  // Determine what to select after deletion
  DEJNode *nodeToSelect = nil;
  if (index + 1 < parent.childCount) {
    // Select next sibling
    nodeToSelect = parent.children[index + 1];
  } else if (index > 0) {
    // Select previous sibling
    nodeToSelect = parent.children[index - 1];
  } else {
    // Select parent
    nodeToSelect = parent;
  }

  // Remove the node
  [parent removeChildAtIndex:index];

  // Register undo
  [self.document.undoManager registerDeleteNodeWithSnapshot:snapshot fromParent:parent atIndex:index];
  [self.document markModified];

  // Reload and select appropriate node (use self.reloadData to keep root expanded)
  [self reloadData];

  if (nodeToSelect) {
    NSInteger rowToSelect = [self.outlineView rowForItem:nodeToSelect];
    if (rowToSelect >= 0) {
      [self.outlineView selectRowIndexes:[NSIndexSet indexSetWithIndex:static_cast<NSUInteger>(rowToSelect)]
                    byExtendingSelection:NO];
    }
  }

  // Update parent's value display
  NSInteger parentRow = [self.outlineView rowForItem:parent];
  if (parentRow >= 0) {
    [self.outlineView reloadDataForRowIndexes:[NSIndexSet indexSetWithIndex:static_cast<NSUInteger>(parentRow)]
                                columnIndexes:[NSIndexSet indexSetWithIndex:2]];
  }
}

#pragma mark - Keyboard Support

- (void)keyDown:(NSEvent *)event
{
  // Handle Delete/Backspace
  if (event.keyCode == 51 || event.keyCode == 117) {
    // 51 = Backspace, 117 = Delete
    DEJNode *selectedNode = [self selectedNode];
    if (selectedNode && selectedNode.parent != nil) {
      [self deleteNode:selectedNode];
      return;
    }
  }

  [super keyDown:event];
}

- (IBAction)delete:(id)sender
{
  DEJNode *selectedNode = [self selectedNode];
  if (selectedNode && selectedNode.parent != nil) {
    [self deleteNode:selectedNode];
  }
}

#pragma mark - Clipboard Operations

- (BOOL)canPaste
{
  NSPasteboard *pasteboard = [NSPasteboard generalPasteboard];

  // Check if we have our custom type
  NSData *customData = [pasteboard dataForType:DEJNodePasteboardType];
  if (customData != nil) {
    return YES;
  }

  // Check if we have a string that could be JSON
  NSString *stringData = [pasteboard stringForType:NSPasteboardTypeString];
  if (stringData != nil && stringData.length > 0) {
    // Try to parse as JSON
    NSData *jsonData = [stringData dataUsingEncoding:NSUTF8StringEncoding];
    id jsonObject = [NSJSONSerialization JSONObjectWithData:jsonData options:0 error:nil];
    return jsonObject != nil;
  }

  return NO;
}

- (IBAction)copy:(id)sender
{
  DEJNode *node = [self selectedNode];
  if (node == nil) {
    return;
  }

  [self copyNodeToPasteboard:node];
}

- (IBAction)cut:(id)sender
{
  // Disable cut in read-only mode
  if (self.readOnly) {
    return;
  }

  DEJNode *node = [self selectedNode];
  if (node == nil || node.parent == nil) {
    return;
  }

  // Copy first, then delete
  [self copyNodeToPasteboard:node];
  [self deleteNode:node];
}

- (IBAction)paste:(id)sender
{
  // Disable paste in read-only mode
  if (self.readOnly) {
    return;
  }

  DEJNode *selectedNode = [self selectedNode];
  if (selectedNode == nil) {
    return;
  }

  DEJNode *pastedNode = [self nodeFromPasteboard];
  if (pastedNode == nil) {
    return;
  }

  [self insertNode:pastedNode relativeTo:selectedNode];
}

- (IBAction)duplicate:(id)sender
{
  // Disable duplicate in read-only mode
  if (self.readOnly) {
    return;
  }

  DEJNode *node = [self selectedNode];
  if (node == nil || node.parent == nil) {
    return;
  }

  // Create a deep copy and insert as sibling
  DEJNode *copy = [node deepCopy];

  // Auto-rename key if needed for object children
  if (node.parent.type == DEJNodeTypeObject && copy.key != nil) {
    copy.key = [self uniqueKeyForParent:node.parent baseKey:copy.key];
  }

  [self insertNode:copy relativeTo:node];
}

- (void)copyNodeToPasteboard:(DEJNode *)node
{
  NSPasteboard *pasteboard = [NSPasteboard generalPasteboard];

  // Get the JSON representation of the node
  id jsonObject = [node jsonObject];

  // NSJSONSerialization requires top-level object to be NSArray or NSDictionary.
  // For primitive values (string, number, boolean, null), we wrap in an array.
  BOOL isPrimitive = ![jsonObject isKindOfClass:[NSDictionary class]] && ![jsonObject isKindOfClass:[NSArray class]];
  id serializableObject = isPrimitive ? @[ jsonObject ] : jsonObject;

  NSError *error = nil;
  NSData *jsonData = [NSJSONSerialization dataWithJSONObject:serializableObject
                                                     options:NSJSONWritingPrettyPrinted
                                                       error:&error];
  if (jsonData == nil) {
    return;
  }

  // Store in our custom pasteboard format with metadata
  NSMutableDictionary *pasteboardData = [NSMutableDictionary dictionary];
  pasteboardData[@"json"] = [[NSString alloc] initWithData:jsonData encoding:NSUTF8StringEncoding];
  pasteboardData[@"isPrimitive"] = @(isPrimitive);
  if (node.key != nil) {
    pasteboardData[@"key"] = node.key;
  }

  NSData *customData = [NSJSONSerialization dataWithJSONObject:pasteboardData options:0 error:nil];
  if (customData == nil) {
    return;
  }

  // For the string representation, use the original unwrapped JSON for containers,
  // or just the value itself for primitives
  NSString *jsonString = nil;
  if (isPrimitive) {
    // For primitives, just store the string representation
    if ([jsonObject isKindOfClass:[NSString class]]) {
      jsonString = [NSString stringWithFormat:@"\"%@\"", jsonObject];
    } else if ([jsonObject isKindOfClass:[NSNull class]]) {
      jsonString = @"null";
    } else {
      jsonString = [jsonObject description];
    }
  } else {
    jsonString = [[NSString alloc] initWithData:jsonData encoding:NSUTF8StringEncoding];
  }

  if (jsonString == nil) {
    return;
  }

  // Use declareTypes (which clears) then setData/setString
  [pasteboard declareTypes:@[ DEJNodePasteboardType, NSPasteboardTypeString ] owner:nil];
  [pasteboard setData:customData forType:DEJNodePasteboardType];
  [pasteboard setString:jsonString forType:NSPasteboardTypeString];
}

- (DEJNode *)nodeFromPasteboard
{
  NSPasteboard *pasteboard = [NSPasteboard generalPasteboard];

  // Try custom type first
  NSData *customData = [pasteboard dataForType:DEJNodePasteboardType];
  if (customData != nil) {
    NSDictionary *pasteboardData = [NSJSONSerialization JSONObjectWithData:customData options:0 error:nil];
    if ([pasteboardData isKindOfClass:[NSDictionary class]]) {
      NSString *jsonString = pasteboardData[@"json"];
      NSString *key = pasteboardData[@"key"];
      BOOL isPrimitive = [pasteboardData[@"isPrimitive"] boolValue];

      if (jsonString != nil) {
        NSData *jsonData = [jsonString dataUsingEncoding:NSUTF8StringEncoding];
        id jsonObject = [NSJSONSerialization JSONObjectWithData:jsonData options:0 error:nil];
        if (jsonObject != nil) {
          // Unwrap primitive values that were wrapped in an array
          if (isPrimitive && [jsonObject isKindOfClass:[NSArray class]] && [jsonObject count] == 1) {
            jsonObject = [jsonObject firstObject];
          }
          DEJNode *node = [DEJNode nodeFromJSONObject:jsonObject key:key];
          return node;
        }
      }
    }
  }

  // Fall back to string type (external JSON)
  NSString *jsonString = [pasteboard stringForType:NSPasteboardTypeString];
  if (jsonString != nil) {
    NSData *jsonData = [jsonString dataUsingEncoding:NSUTF8StringEncoding];
    id jsonObject = [NSJSONSerialization JSONObjectWithData:jsonData options:0 error:nil];
    if (jsonObject != nil) {
      DEJNode *node = [DEJNode nodeFromJSONObject:jsonObject key:nil];
      return node;
    }
  }

  return nil;
}

- (void)insertNode:(DEJNode *)node relativeTo:(DEJNode *)selectedNode
{
  DEJNode *parent = nil;
  NSUInteger insertIndex = 0;

  // Determine where to insert
  if (DEJNodeTypeIsContainer(selectedNode.type) && [self.outlineView isItemExpanded:selectedNode]) {
    // Insert as child of expanded container
    parent = selectedNode;
    insertIndex = selectedNode.childCount;
  } else if (selectedNode.parent != nil) {
    // Insert as sibling after selected node
    parent = selectedNode.parent;
    NSUInteger nodeIndex = [parent indexOfChild:selectedNode];
    insertIndex = nodeIndex + 1;

    // Ensure parent is expanded
    if (![self.outlineView isItemExpanded:parent]) {
      [self.outlineView expandItem:parent];
    }
  } else {
    // Selected is root - insert as child if container
    if (DEJNodeTypeIsContainer(selectedNode.type)) {
      parent = selectedNode;
      insertIndex = selectedNode.childCount;

      if (![self.outlineView isItemExpanded:selectedNode]) {
        [self.outlineView expandItem:selectedNode];
      }
    } else {
      return;
    }
  }

  // Set key for object children if not already set
  if (parent.type == DEJNodeTypeObject) {
    NSString *baseKey = node.key ?: @"item";
    node.key = [self uniqueKeyForParent:parent baseKey:baseKey];
  } else {
    // Array children don't have keys
    node.key = nil;
  }

  // Insert the node
  [parent insertChild:node atIndex:insertIndex];

  // Register undo
  [self.document.undoManager registerAddNode:node toParent:parent atIndex:insertIndex];
  [self.document markModified];

  // Reload and select the new node (use self.reloadData to keep root expanded)
  [self reloadData];

  NSInteger newRow = [self.outlineView rowForItem:node];
  if (newRow >= 0) {
    [self.outlineView selectRowIndexes:[NSIndexSet indexSetWithIndex:(NSUInteger)newRow] byExtendingSelection:NO];
    [self.outlineView scrollRowToVisible:newRow];
  }
}

#pragma mark - NSSearchFieldDelegate

- (void)controlTextDidChange:(NSNotification *)notification
{
  if (notification.object == self.searchField) {
    [self.searchController search:self.searchField.stringValue];
  } else if (notification.object == self.jsonPathField) {
    // Debounce JSON Path filtering - cancel previous timer and schedule new one
    // This prevents expensive filtering on every keystroke
    [self.jsonPathDebounceTimer invalidate];
    self.jsonPathDebounceTimer = [NSTimer scheduledTimerWithTimeInterval:0.36
                                                                  target:self
                                                                selector:@selector(jsonPathDebounceTimerFired:)
                                                                userInfo:nil
                                                                 repeats:NO];
  }
}

- (void)jsonPathDebounceTimerFired:(NSTimer *)timer
{
  [self applyJsonPathFilter:self.jsonPathField.stringValue];
}

- (BOOL)control:(NSControl *)control textView:(NSTextView *)textView doCommandBySelector:(SEL)commandSelector
{
  if (control == self.searchField) {
    // Enter key navigates to next match
    if (commandSelector == @selector(insertNewline:)) {
      [self.searchController nextMatch];
      return YES;
    }

    // Escape clears search
    if (commandSelector == @selector(cancelOperation:)) {
      [self.searchController clearSearch];
      self.searchField.stringValue = @"";
      return YES;
    }
  } else if (control == self.jsonPathField) {
    // Escape clears the JSON Path filter
    if (commandSelector == @selector(cancelOperation:)) {
      [self clearJsonPathFilter];
      self.jsonPathField.stringValue = @"";
      return YES;
    }
  }

  return NO;
}

#pragma mark - JSON Path Filtering

- (void)applyJsonPathFilter:(NSString *)pathExpression
{
  if (pathExpression.length == 0) {
    [self clearJsonPathFilter];
    return;
  }

  if (self.filterExecutionMode == DEJFilterExecutionModeBackground) {
    [self applyJsonPathFilterAsync:pathExpression];
  } else {
    [self applyJsonPathFilterSync:pathExpression];
  }
}

/// Synchronous filtering on main thread (default behavior)
- (void)applyJsonPathFilterSync:(NSString *)pathExpression
{
  DEJNode *rootNode = self.document.rootNode;
  if (rootNode == nil) {
    return;
  }

  // Execute the JSON Path query
  NSArray<DEJNode *> *matchedNodes = [DEJJsonPathFilter nodesMatchingPath:pathExpression rootNode:rootNode];

  if (matchedNodes.count == 0) {
    // No matches - clear the filter but show "No matches" message
    self.filteredNodes = nil;
    self.visibleAncestors = nil;
    self.jsonPathResultsLabel.stringValue = @"No matches";
    self.jsonPathResultsLabel.textColor = [NSColor systemRedColor];
    [self.outlineView reloadData];
    return;
  }

  // Build set of matched nodes
  NSMutableSet<DEJNode *> *matched = [NSMutableSet setWithArray:matchedNodes];

  // Build set of all ancestors of matched nodes (to keep tree structure visible)
  NSMutableSet<DEJNode *> *ancestors = [NSMutableSet set];
  for (DEJNode *node in matchedNodes) {
    DEJNode *parent = node.parent;
    while (parent != nil) {
      [ancestors addObject:parent];
      parent = parent.parent;
    }
  }

  self.filteredNodes = matched;
  self.visibleAncestors = ancestors;

  // Update results label
  self.jsonPathResultsLabel.stringValue = [NSString
    stringWithFormat:@"%lu match%@", (unsigned long)matchedNodes.count, matchedNodes.count == 1 ? @"" : @"es"];
  self.jsonPathResultsLabel.textColor = [NSColor secondaryLabelColor];

  // Reload and expand to show matches
  [self.outlineView reloadData];

  // Expand all ancestors to make matches visible
  // Skip items that are already expanded to avoid redundant AppKit calls
  // Wrap in beginUpdates/endUpdates to batch layout passes
  [self.outlineView beginUpdates];
  for (DEJNode *ancestor in ancestors) {
    if (![self.outlineView isItemExpanded:ancestor]) {
      [self.outlineView expandItem:ancestor];
    }
  }
  [self.outlineView endUpdates];
}

/// Asynchronous filtering on background queue with generation counter
- (void)applyJsonPathFilterAsync:(NSString *)pathExpression
{
  DEJNode *rootNode = self.document.rootNode;
  if (rootNode == nil) {
    return;
  }

  // Increment generation to invalidate any in-flight results
  NSUInteger currentGeneration = ++self.jsonPathFilterGeneration;

  // Show loading spinner
  [self.jsonPathSpinner startAnimation:nil];

  // Capture weak self for the blocks
  __weak DEJOutlineViewController *weakSelf = self;

  dispatch_async(self.jsonPathFilterQueue, ^{
    // Execute the JSON Path query on background thread
    NSArray<DEJNode *> *matchedNodes = [DEJJsonPathFilter nodesMatchingPath:pathExpression rootNode:rootNode];

    // Build set of matched nodes
    NSSet<DEJNode *> *matched = [NSSet setWithArray:matchedNodes];

    // Build set of all ancestors of matched nodes (to keep tree structure visible)
    NSMutableSet<DEJNode *> *ancestors = [NSMutableSet set];
    for (DEJNode *node in matchedNodes) {
      DEJNode *parent = node.parent;
      while (parent != nil) {
        [ancestors addObject:parent];
        parent = parent.parent;
      }
    }

    // Return to main thread to update UI
    dispatch_async(dispatch_get_main_queue(), ^{
      DEJOutlineViewController *strongSelf = weakSelf;
      if (strongSelf == nil) {
        return;
      }

      // Discard stale results - a newer query has been started
      if (currentGeneration != strongSelf.jsonPathFilterGeneration) {
        return;
      }

      // Stop loading spinner
      [strongSelf.jsonPathSpinner stopAnimation:nil];

      if (matchedNodes.count == 0) {
        // No matches - clear the filter but show "No matches" message
        strongSelf.filteredNodes = nil;
        strongSelf.visibleAncestors = nil;
        strongSelf.jsonPathResultsLabel.stringValue = @"No matches";
        strongSelf.jsonPathResultsLabel.textColor = [NSColor systemRedColor];
        [strongSelf.outlineView reloadData];
        return;
      }

      strongSelf.filteredNodes = matched;
      strongSelf.visibleAncestors = ancestors;

      // Update results label
      strongSelf.jsonPathResultsLabel.stringValue = [NSString
        stringWithFormat:@"%lu match%@", (unsigned long)matchedNodes.count, matchedNodes.count == 1 ? @"" : @"es"];
      strongSelf.jsonPathResultsLabel.textColor = [NSColor secondaryLabelColor];

      // Just expand all that we have and reload data.
      [strongSelf expandAll];
    });
  });
}

- (void)clearJsonPathFilter
{
  // Cancel any pending debounced filter operation
  [self.jsonPathDebounceTimer invalidate];
  self.jsonPathDebounceTimer = nil;

  self.filteredNodes = nil;
  self.visibleAncestors = nil;
  self.jsonPathResultsLabel.stringValue = @"";
  self.jsonPathResultsLabel.textColor = [NSColor secondaryLabelColor];
  [self.outlineView reloadData];
}

- (BOOL)nodeIsVisibleWithFilter:(DEJNode *)node
{
  if (self.filteredNodes == nil) {
    return YES;
  }

  // Node is visible if it's a match or an ancestor of a match
  if ([self.filteredNodes containsObject:node]) {
    return YES;
  }
  if ([self.visibleAncestors containsObject:node]) {
    return YES;
  }

  // Also check if this node has any visible descendants (for container nodes)
  if (DEJNodeTypeIsContainer(node.type)) {
    for (DEJNode *child in node.children) {
      if ([self nodeIsVisibleWithFilter:child]) {
        return YES;
      }
    }
  }

  return NO;
}

#pragma mark - DEJSearchControllerDelegate

- (void)searchControllerDidUpdateResults
{
  // Update results label
  NSUInteger count = self.searchController.matchCount;
  if (count == 0 && self.searchController.hasActiveSearch) {
    self.resultsLabel.stringValue = @"No results";
  } else if (count > 0) {
    NSInteger current = self.searchController.currentMatchIndex + 1;
    self.resultsLabel.stringValue = [NSString stringWithFormat:@"%ld of %lu", (long)current, (unsigned long)count];
  } else {
    self.resultsLabel.stringValue = @"";
  }

  // Reload outline view to update highlighting
  [self.outlineView reloadData];
}

- (void)searchControllerDidChangeCurrentMatch:(DEJNode *)node
{
  // Update results label
  NSUInteger count = self.searchController.matchCount;
  if (count > 0) {
    NSInteger current = self.searchController.currentMatchIndex + 1;
    self.resultsLabel.stringValue = [NSString stringWithFormat:@"%ld of %lu", (long)current, (unsigned long)count];
  }

  // Expand parents and scroll to the current match
  if (node != nil) {
    [self expandParentsOfNode:node];
    NSInteger row = [self.outlineView rowForItem:node];
    if (row >= 0) {
      [self.outlineView scrollRowToVisible:row];
    }
  }

  // Reload to update highlighting
  [self.outlineView reloadData];
}

- (void)expandParentsOfNode:(DEJNode *)node
{
  NSMutableArray<DEJNode *> *ancestors = [NSMutableArray array];
  DEJNode *parent = node.parent;
  while (parent != nil) {
    [ancestors addObject:parent];
    parent = parent.parent;
  }

  // Expand from root to leaf
  for (DEJNode *ancestor in [ancestors reverseObjectEnumerator]) {
    [self.outlineView expandItem:ancestor];
  }
}

#pragma mark - Search Actions

- (IBAction)performFindPanelAction:(id)sender
{
  [self.view.window makeFirstResponder:self.searchField];
}

- (IBAction)findNext:(id)sender
{
  [self.searchController nextMatch];
}

- (IBAction)findPrevious:(id)sender
{
  [self.searchController previousMatch];
}

@end
