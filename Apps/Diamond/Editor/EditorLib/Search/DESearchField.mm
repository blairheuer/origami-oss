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

#import "DESearchField.h"

#import <DEReportObjC/DEReportObjC.h>
#import <DYDesktop/DYImageButton.h>
#import <DYDesktop/DYLabel.h>
#import <DYDesktop/DYTextField.h>
#import <DYLayout/DYLayout.h>
#import <DesktopUIUtils/NSImage+Color.h>
#import <OrigamiStyles/DEColor.h>
#import <OrigamiStyles/NSColor+DEColors.h>
#import <Utils/DESafeAccess.h>
#import <ViewUtils/NSMenu+DelayedPopUp.h>

#import "DECategoryFilterLabelContainerView.h"

static const NSUInteger kDEPadding = 4;
static const CGFloat kMaximumLayerLabelWidth = 100.0;

@interface DESearchField () <DECategoryFilterLabelContainerViewDelegate>
@end

@implementation DESearchField {
  DYContainer *_root;
  NSString *_resultHintText;
  DYImageButton *_searchImageButton;
  DYImageButton *_arrowImageButton;
  DYNode *_arrowImageNode;
  DYContainer *_categoryFiltersContainer;
  NSMenu *_menu;
  DYImageButton *_cancelButton;
  DYNode *_cancelNode;
  DYNode *_searchFieldNode;
  BOOL _isLayerSearch;
  DYLabel *_layerLabel;
  DYNode *_layerLabelNode;
  DYView *_layerLabelView;
  NSMutableArray<DECategoryFilterLabelContainerView *> *_categoryFilterLabelContainerViews;
  NSMutableArray<DYLabel *> *_categoryFilterLabels;
}

@dynamic backgroundColor;

- (instancetype)initWithIsLayerSearch:(BOOL)isLayerSearch
{
  self = [super initWithFrame:NSZeroRect];
  if (!self) {
    return nil;
  }

  _categoryFilterLabelContainerViews = [NSMutableArray new];
  _categoryFilterLabels = [NSMutableArray new];
  _isLayerSearch = isLayerSearch;
  self.wantsLayer = YES;
  self.layer.cornerRadius = 5;
  self.layer.borderColor = [NSColor keyboardFocusIndicatorColor].CGColor;

  auto containerView = [DYView new];
  _root = [DYContainer newWithView:containerView];
  _root.direction = DYContainerDirectionHorizontal;
  _root.alignment = DYAlignmentLeft;
  _root.paddings = [DYEdgeInsets Horizontal:kDEPadding];
  [self addSubview:containerView];

  NSImage *const searchImage = [NSImage imageWithSystemSymbolName:@"magnifyingglass"
                                         accessibilityDescription:@"Search Layers Icon"];
  if (searchImage) {
    _searchImageButton = [[DYImageButton alloc] initWithImage:searchImage];
    [_searchImageButton setTarget:self];
    [_searchImageButton setAction:@selector(_searchClicked:)];
    _searchImageButton.contentTintColor = [NSColor deLayerSearchIcon];
    _searchImageButton.bordered = NO;
    auto searchImageNode = [DYNode newWithView:_searchImageButton];
    searchImageNode.size = [DYSize Same:DYDimension.Auto];
    [_root addChild:searchImageNode];
  } else {
    DEReportMustFix(@"Could not find image with name: layer_search_icon");
  }

  NSImage *const arrowImage = [NSImage imageWithSystemSymbolName:@"chevron.down"
                                        accessibilityDescription:@"Search Layers Menu"];
  if (arrowImage) {
    _arrowImageButton = [[DYImageButton alloc] initWithImage:arrowImage];
    [_arrowImageButton setTarget:self];
    [_arrowImageButton setAction:@selector(_searchClicked:)];
    _arrowImageButton.contentTintColor = [NSColor deLayerSearchIcon];
    _arrowImageButton.symbolConfiguration =
      [NSImageSymbolConfiguration configurationWithPointSize:10
                                                      weight:NSFontWeightRegular
                                                       scale:NSImageSymbolScaleSmall];
    _arrowImageButton.bordered = NO;
    _arrowImageNode = [DYNode newWithView:_arrowImageButton];
    _arrowImageNode.size = [DYSize Same:DYDimension.Auto];
    _arrowImageNode.enable = NO;
    _arrowImageNode.margins = [DYEdgeInsets Right:2];
    [_root addChild:_arrowImageNode];
  } else {
    DEReportMustFix(@"Could not find image with name: layer_search_menu_arrow");
  }

  _categoryFiltersContainer = [DYContainer newWithView:[DYView new]];
  _categoryFiltersContainer.direction = DYContainerDirectionHorizontal;
  _categoryFiltersContainer.alignment = DYAlignmentLeft;
  _categoryFiltersContainer.size = [DYSize Same:DYDimension.Auto];
  _categoryFiltersContainer.horizontalSpacing = [DYSpacing Fixed:3];
  [_root addChild:_categoryFiltersContainer];

  _searchField = [DYTextField new];
  _searchField.bordered = NO;
  _searchField.backgroundColor = [NSColor clearColor];
  _searchField.focusRingType = NSFocusRingTypeNone;
  _searchField.lineBreakMode = NSLineBreakByTruncatingTail;
  _searchField.font = [NSFont systemFontOfSize:12 weight:NSFontWeightRegular];
  _searchField.textColor = [NSColor deTextPrimary];
  _searchField.bordered = NO;
  _searchField.drawsBackground = NO;
  _searchField.maximumNumberOfLines = 1;
  _searchField.editable = YES;
  _searchFieldNode = [DYNode newWithView:_searchField];
  _searchFieldNode.size = [DYSize W:DYDimension.Grow H:[DYDimension Fixed:15]];
  _searchFieldNode.margins = [DYEdgeInsets Left:2];
  [_root addChild:_searchFieldNode];

  _cancelButton =
    [[DYImageButton alloc] initWithImage:[NSImage imageNamed:NSImageNameStopProgressFreestandingTemplate]];
  [_cancelButton setTarget:self];
  [_cancelButton setAction:@selector(_cancelClicked:)];
  _cancelButton.bordered = NO;
  _cancelNode = [DYNode newWithView:_cancelButton];
  _cancelNode.size = [DYSize Same:DYDimension.Auto];
  [_root addChild:_cancelNode];

  self.state = DEHiddenSearch;
  return self;
}

- (BOOL)wantsUpdateLayer
{
  return YES;
}

- (void)updateLayer
{
  _layerLabelView.layer.borderColor = [DEColor textBlack].CGColor;
}

- (void)setFrame:(NSRect)frame
{
  [super setFrame:frame];
  _root.size = [DYSize fromCGSize:frame.size];
  [_root setNeedsLayout];
}

static NSDictionary<NSAttributedStringKey, id> *_categoryFilterAttrs()
{
  static NSDictionary<NSAttributedStringKey, id> *attrs;
  static dispatch_once_t onceToken;
  dispatch_once(&onceToken, ^{
    attrs = @ {
      NSFontAttributeName : [NSFont systemFontOfSize:12 weight:NSFontWeightRegular],
      NSForegroundColorAttributeName : [NSColor deUIBlack85],
    };
  });
  return attrs;
}

static NSDictionary<NSAttributedStringKey, id> *_categoryFilterSelectedStateAttrs()
{
  static NSDictionary<NSAttributedStringKey, id> *attrs;
  static dispatch_once_t onceToken;
  dispatch_once(&onceToken, ^{
    attrs = @ {
      NSFontAttributeName : [NSFont systemFontOfSize:12 weight:NSFontWeightRegular],
      NSForegroundColorAttributeName : [NSColor whiteColor],
    };
  });
  return attrs;
}

static NSDictionary<NSAttributedStringKey, id> *_layerLabelAttrs()
{
  static NSDictionary<NSAttributedStringKey, id> *attrs;
  static dispatch_once_t onceToken;
  dispatch_once(&onceToken, ^{
    NSMutableParagraphStyle *const paragraphStyle = [NSMutableParagraphStyle new];
    paragraphStyle.lineBreakMode = NSLineBreakByTruncatingTail;
    attrs = @ {
      NSFontAttributeName : [NSFont systemFontOfSize:12 weight:NSFontWeightRegular],
      NSForegroundColorAttributeName : [NSColor deUIBlack85],
      NSParagraphStyleAttributeName : paragraphStyle,
    };
  });
  return attrs;
}

#pragma mark - Getters/Setters

- (NSString *)stringValue
{
  return _searchField.stringValue;
}

- (void)setResultHintText:(NSString *)resultHintText
{
  _resultHintText = resultHintText;
  if ([resultHintText isEqualToString:@""] && [_searchField.stringValue isEqualToString:@""]) {
    _cancelNode.enable = NO;
  } else {
    _cancelNode.enable = YES;
  }
  _cancelButton.attributedTitle =
    [[NSAttributedString alloc] initWithString:resultHintText
                                    attributes:@{
                                      NSFontAttributeName : [NSFont systemFontOfSize:12 weight:NSFontWeightLight],
                                    }];
  _cancelButton.imagePosition = NSImageRight;

  [_root setNeedsLayout];
  if (_isLayerSearch) {
    [self.window makeFirstResponder:_searchField];
    [[_searchField currentEditor] moveToEndOfLine:nil];
  }
}

- (void)setSearchMenu:(NSMenu *)menu
{
  [_searchImageButton setMenu:menu];
  _menu = menu;
}

#pragma mark - Category string operation

- (void)addCategoryString:(NSString *)categoryString
       shouldAddLayerMenu:(BOOL)shouldAddLayerMenu
       preselectLayerName:(nullable NSString *)preselectLayerName
{
  if (categoryString.length == 0) {
    return;
  }

  // Wrap in a container so that we can put padding around it.
  DYContainer *categoryFilterContainer;
  if (_isLayerSearch) {
    auto *const categoryFilterContainerView = [DYView new];
    categoryFilterContainerView.backgroundColor = [NSColor fbeAccentColorLight];
    categoryFilterContainerView.wantsLayer = YES;
    categoryFilterContainerView.layer.cornerRadius = 2;
    categoryFilterContainer = [DYContainer newWithView:categoryFilterContainerView];
  } else {
    auto *const categoryFilterContainerView = [DECategoryFilterLabelContainerView new];
    categoryFilterContainerView.delegate = self;
    categoryFilterContainerView.categoryFilter = categoryString;
    [_categoryFilterLabelContainerViews addObject:categoryFilterContainerView];
    categoryFilterContainer = [DYContainer newWithView:categoryFilterContainerView];
  }
  categoryFilterContainer.paddings = [DYEdgeInsets Horizontal:2];

  // Create the label inside the container.
  auto *const categoryFilterLabel =
    [[DYLabel alloc] initWithAttributedString:[[NSAttributedString alloc] initWithString:categoryString
                                                                              attributes:_categoryFilterAttrs()]];
  [_categoryFilterLabels addObject:categoryFilterLabel];
  auto *const categoryFilterLabelNode = [DYNode newWithView:categoryFilterLabel];
  categoryFilterLabelNode.size = [DYSize Same:DYDimension.Auto];
  [categoryFilterContainer addChild:categoryFilterLabelNode];

  // Create a container if choosing the "Layer" filter to put the filter tag and the layer list menu together
  DYContainer *layerFilterContainer;
  if (shouldAddLayerMenu) {
    layerFilterContainer = [DYContainer newWithView:[DYView new]];
    layerFilterContainer.direction = DYContainerDirectionHorizontal;
    layerFilterContainer.alignment = DYAlignmentCenter;
    layerFilterContainer.size = [DYSize Same:DYDimension.Auto];
    layerFilterContainer.horizontalSpacing = [DYSpacing Fixed:1];
    [layerFilterContainer addChild:categoryFilterContainer];

    NSString *const layerLabelString =
      preselectLayerName.length ? preselectLayerName : NSLocalizedString(kPatchGraphSearchDefaultLayerLabel, nil);
    _layerLabel =
      [[DYLabel alloc] initWithAttributedString:[[NSAttributedString alloc] initWithString:layerLabelString
                                                                                attributes:_layerLabelAttrs()]];
    _layerLabel.userInteractionEnabled = YES;
    NSClickGestureRecognizer *const clickGestureRecognizer =
      [[NSClickGestureRecognizer alloc] initWithTarget:self action:@selector(clickedLayerMenu:)];
    [_layerLabel addGestureRecognizer:clickGestureRecognizer];
    _layerLabelNode = [DYNode newWithView:_layerLabel];
    [self _limitLayerLabelNodeSizeWithString:layerLabelString];

    _layerLabelView = [DYView new];
    _layerLabelView.wantsLayer = YES;
    _layerLabelView.layer.cornerRadius = 3.5;
    _layerLabelView.layer.masksToBounds = YES;
    _layerLabelView.layer.borderWidth = (1. / NSScreen.mainScreen.backingScaleFactor);
    const auto layerLabelViewContainer = [DYContainer newWithView:_layerLabelView];
    layerLabelViewContainer.paddings = [DYEdgeInsets Horizontal:2];
    [layerLabelViewContainer addChild:_layerLabelNode];

    [layerFilterContainer addChild:layerLabelViewContainer];
  }
  [_categoryFiltersContainer addChild:shouldAddLayerMenu ? layerFilterContainer : categoryFilterContainer];

  if (shouldAddLayerMenu && preselectLayerName.length == 0) {
    [self _openLayerMenu];
  }

  [self setNeedsDisplay];
}

- (void)clickedLayerMenu:(NSGestureRecognizer *)gesture
{
  if (gesture.state == NSGestureRecognizerStateRecognized) {
    [self _openLayerMenu];
  }
}

- (void)_openLayerMenu
{
  const DEDropdownMenu layerMenu = [self.viewDelegate getLayerMenu];
  if (layerMenu.menu && _layerLabel) {
    [layerMenu.menu de_popUpMenuPositioningItem:layerMenu.selectedItem
                                     atLocation:NSMakePoint(0, self.bounds.size.height - 1)
                                         inView:_layerLabel];
  }
}

- (void)removeCategoryStringAtIndex:(NSUInteger)index
{
  if (index != NSNotFound && index < _categoryFiltersContainer.children.count) {
    DYNode __kindof *const childToBeRemoved = _categoryFiltersContainer.children[index];
    [_categoryFiltersContainer removeChild:childToBeRemoved];
    [_categoryFilterLabelContainerViews removeObjectAtIndex:index];
    [_categoryFilterLabels removeObjectAtIndex:index];
  }

  [_root setNeedsLayout];
}

- (void)clearAllCategoryStrings
{
  NSArray<DYNode __kindof *> *const children = _categoryFiltersContainer.children;
  for (DYNode __kindof *child in children) {
    [_categoryFiltersContainer removeChild:child];
  }
  [_categoryFilterLabelContainerViews removeAllObjects];
  [_categoryFilterLabels removeAllObjects];

  [self _forceRelayout];
}

- (BOOL)categoryStringFilterIsEmpty
{
  return _categoryFiltersContainer.children.count == 0;
}

- (void)updateSelectedLayerName:(NSString *)selectedLayerName shouldFocus:(BOOL)shouldFocus
{
  [_layerLabel setAttributedString:[[NSAttributedString alloc] initWithString:selectedLayerName
                                                                   attributes:_layerLabelAttrs()]];
  [self _limitLayerLabelNodeSizeWithString:selectedLayerName];
  [_root setNeedsLayout];

  if (shouldFocus) {
    [self.window makeFirstResponder:_searchField];
    [[_searchField currentEditor] moveToEndOfLine:nil];
  }
}

- (void)_limitLayerLabelNodeSizeWithString:(NSString *)string
{
  const CGSize size = [string sizeWithAttributes:_layerLabelAttrs()];
  DYDimension *const widthDimension =
    size.width > kMaximumLayerLabelWidth ? [DYDimension Fixed:kMaximumLayerLabelWidth] : DYDimension.Auto;
  _layerLabelNode.size = [DYSize W:widthDimension H:DYDimension.Auto];
}

- (void)moveFocusToCategoryFilter
{
  if (_categoryFilterLabelContainerViews.count) {
    _categoryFilterLabelContainerViews[_categoryFilterLabelContainerViews.count - 1].selected = YES;
  }
}

- (void)_forceRelayout
{
  // force relayout frame
  [_root setNeedsLayout];
  [self.window makeFirstResponder:_searchField];
  [[_searchField currentEditor] moveToEndOfLine:nil];
}

#pragma mark - Responders

- (void)setState:(DESearchFieldState)state
{
  _state = state;
  if (state == DEActiveSearch) {
    [self.window makeFirstResponder:_searchField];
    [self setupViewForFocusState];
    [self _showFocusRing];
    [[_searchField currentEditor] moveToEndOfLine:nil];
  } else if (state == DEHiddenSearch) {
    if (_searchFieldNode.enable) {
      [self _setupViewForNonFocusState];
    }
  } else {
    DEReportMustFix(@"Unexpected DESearchFieldState.");
  }
}

- (void)textFieldDidResignFirstResponder
{
  [self _setupViewForNonFocusState];
}

- (BOOL)acceptsFirstResponder
{
  if ([self hasFocus:_searchField]) {
    [self _showFocusRing];
    [self clearOtherSelectedCategoryFiltersWithCurrentCategoryFilter:nil];

    // Resolve a race condition when making _serachField the first responder gets called after moveToEndOfLine and invalidates moveToEndOfLine.
    // This makes sure that the cursor is always at the end of the text while focusing on the search field.
    if (NSTextView *const textView = DESafeCastToClass(_searchField.currentEditor, NSTextView)) {
      [textView moveToEndOfLine:nil];
    }

    // Tell the delegate that the search field has regained focus.
    [self.viewDelegate searchFieldHasFocus:self];
  } else {
    [self hideFocusRing];
  }
  return YES;
}

- (void)setupViewForFocusState
{
  _categoryFiltersContainer.enable = YES;
  if ([_resultHintText isEqualToString:@""] && [_searchField.stringValue isEqualToString:@""]) {
    _cancelNode.enable = NO;
  } else {
    _cancelNode.enable = YES;
  }
  _arrowImageNode.enable = YES;
  _searchFieldNode.enable = YES;

  self.backgroundColor = [NSColor deSearchFieldBackground];
  NSString *const placeholderString = _isLayerSearch
    ? NSLocalizedString(@"Search Layers\u2026", @"Placeholder text for layer search field.")
    : NSLocalizedString(@"Search the patch graph\u2026", @"Placeholder text for patch graph search field.");
  _searchField.placeholderAttributedString =
    [[NSAttributedString alloc] initWithString:placeholderString
                                    attributes:@{
                                      NSForegroundColorAttributeName : [NSColor deUIBlack25],
                                      NSFontAttributeName : [NSFont systemFontOfSize:12 weight:NSFontWeightRegular],
                                    }];
  _searchField.accessibilityLabel = _isLayerSearch ? @"layer-search-field" : @"patch-search-field";
}

- (void)_setupViewForNonFocusState
{
  [self _clearAllFields];

  _categoryFiltersContainer.enable = NO;
  _cancelNode.enable = NO;
  _arrowImageNode.enable = NO;

  [self hideFocusRing];

  self.backgroundColor = [NSColor deCoreGreyWash];

  _searchFieldNode.enable = NO;
}

- (void)_clearAllFields
{
  _searchField.placeholderString = @"";
  _searchField.stringValue = @"";
  [self clearAllCategoryStrings];
  self.resultHintText = @"";
}

#pragma mark - Focus Ring

- (void)_showFocusRing
{
  if (self.layer.borderWidth != 2) {
    self.layer.borderWidth = 2;
  }
}

- (void)hideFocusRing
{
  if (self.layer.borderWidth != 0) {
    self.layer.borderWidth = 0;
  }
}

- (BOOL)hasFocus:(NSTextField *)theField
{
  NSWindow *const window = [self window];
  const BOOL firstResponderIsTextView = [[window firstResponder] isKindOfClass:[NSTextView class]];
  const BOOL windowHasValidFieldEditor = [window fieldEditor:NO forObject:nil] != nil;

  if (!firstResponderIsTextView || !windowHasValidFieldEditor) {
    return NO;
  } else {
    const BOOL theFieldIsTheValidEditor =
      ([window firstResponder] == theField || [(id)[window firstResponder] delegate] == theField);
    return firstResponderIsTextView && windowHasValidFieldEditor && theFieldIsTheValidEditor;
  }
}

#pragma mark - Button actions

- (void)_searchClicked:(id)sender
{
  if (!_searchFieldNode.enable) {
    [self.viewDelegate setupViewForFocus];
    return;
  }

  if (_menu) {
    [_menu popUpMenuPositioningItem:nil atLocation:NSMakePoint(0, self.bounds.size.height - 1) inView:self];
  }
}

- (void)_cancelClicked:(id)sender
{
  [self _clearAllFields];
  [self.viewDelegate cancelButtonClicked];
}

#pragma mark - DYAutoSizableView

- (CGSize)autoSize:(CGSize)availableSize
{
  return availableSize;
}

- (BOOL)hasFixedSize
{
  return NO;
}

#pragma mark - DECategoryFilterLabelDelegate

- (void)deleteCategoryFilter:(NSString *)categoryFilter
{
  [self.viewDelegate deleteCategoryFilter:categoryFilter];
  [self resetFocusToTextField];
}

- (void)deleteCategoryFilter:(NSString *)categoryFilter prependWithQueryString:(NSString *)queryString
{
  [self.viewDelegate deleteCategoryFilter:categoryFilter prependWithQueryString:queryString];
  [self resetFocusToTextField];
}

- (void)resetFocusToTextField
{
  [self.window makeFirstResponder:_searchField];
}

- (void)moveFocusFromCategoryFilter:(DECategoryFilterLabelContainerView *)categoryFilter toRight:(BOOL)toRight
{
  const NSUInteger idx = [_categoryFilterLabelContainerViews indexOfObject:categoryFilter];
  if (idx == NSNotFound || (idx == 0 && !toRight)) {
    // Return if idx not found or if the selected filter is already the 1st one and there's no tag on the left
    return;
  }

  const NSUInteger newSelectedIdx = toRight ? idx + 1 : idx - 1;
  if (newSelectedIdx < _categoryFilterLabelContainerViews.count) {
    _categoryFilterLabelContainerViews[newSelectedIdx].selected = YES;
    _categoryFilterLabelContainerViews[idx].selected = NO;
  } else if (newSelectedIdx >= _categoryFilterLabelContainerViews.count) {
    _categoryFilterLabelContainerViews[idx].selected = NO;
    [self resetFocusToTextField];
  }
}

- (void)clearOtherSelectedCategoryFiltersWithCurrentCategoryFilter:
  (DECategoryFilterLabelContainerView *)currentCategoryFilterLabelContainerView
{
  for (DECategoryFilterLabelContainerView *const categoryFilterLabelContainerView in
         _categoryFilterLabelContainerViews) {
    if (categoryFilterLabelContainerView != currentCategoryFilterLabelContainerView) {
      categoryFilterLabelContainerView.selected = NO;
    }
  }
}

- (void)categoryFilterLabelContainerView:(DECategoryFilterLabelContainerView *)categoryFilterLabelContainerView
                                selected:(BOOL)selected
{
  // Find the corresponding label and update the label's text color when the selected state has changed
  const NSUInteger idx = [_categoryFilterLabelContainerViews indexOfObject:categoryFilterLabelContainerView];
  if (idx != NSNotFound && idx < _categoryFilterLabels.count) {
    [_categoryFilterLabels[idx]
      setAttributedString:[[NSAttributedString alloc]
                            initWithString:categoryFilterLabelContainerView.categoryFilter
                                attributes:selected ? _categoryFilterSelectedStateAttrs() : _categoryFilterAttrs()]];
  }
}

@end
