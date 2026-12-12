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

#import "DELayerSearchView.h"

#import <DEReportObjC/DEReportObjC.h>
#import <DYDesktop/DYImageView.h>
#import <DesktopUIUtils/NSImage+Color.h>
#import <EditorLib/NSImage+LayerIcons.h>
#import <EditorUtils/NSBundle+ImageLoading.h>
#import <Model/DECommonPatches.h>
#import <OrigamiStyles/NSColor+DEColors.h>
#import <OrigamiStyles/NSFont+DEFonts.h>

NS_ASSUME_NONNULL_BEGIN

@interface DELayerSearchView () <DESearchFieldDelegate>
@end

@implementation DELayerSearchView {
  __weak id<DELayerSearchViewDelegate> _delegate;
  DYImageView *_prevButtonView;
  DYImageView *_nextButtonView;
  DYContainer *_root;
  FilterCategory _filterCategory;
}

- (instancetype)initWithDelegate:(id<DELayerSearchViewDelegate>)delegate
{
  self = [super initWithFrame:CGRectZero];
  if (!self) {
    return nil;
  }
  _delegate = delegate;

  self.wantsLayer = YES;
  self.backgroundColor = [NSColor deCoreGreyWash];

  auto containerView = [DYView new];
  _root = [DYContainer newWithView:containerView];
  _root.direction = DYContainerDirectionHorizontal;
  _root.alignment = DYAlignmentCenter;
  _root.size = [DYSize W:DYDimension.Grow H:[DYDimension Fixed:34.]];
  _root.paddings = [DYEdgeInsets Same:7.];
  [self addSubview:containerView];

  _searchTextField = [[DESearchField alloc] initWithIsLayerSearch:YES];
  _searchTextField.viewDelegate = self;
  auto searchTextFieldNode = [DYNode newWithView:_searchTextField];
  searchTextFieldNode.size = [DYSize W:DYDimension.Grow H:DYDimension.Auto];
  [_root addChild:searchTextFieldNode];

  NSImage *const prevButtonImage = [[self.class bundleImageNamed:@"chevronUp"] tintWithColor:[NSColor deIconPrimary]];
  if (prevButtonImage) {
    NSClickGestureRecognizer *const clickPrevChevron =
      [[NSClickGestureRecognizer alloc] initWithTarget:self action:@selector(_prevClicked:)];
    _prevButtonView = [self _createImageViewWithImage:prevButtonImage recognizer:clickPrevChevron];
    _prevButtonView.layer.maskedCorners = kCALayerMinXMaxYCorner | kCALayerMinXMinYCorner;
    auto prevButtonNode = [DYNode newWithView:_prevButtonView];
    prevButtonNode.size = [DYSize W:[DYDimension Fixed:34] H:[DYDimension Fixed:20]];
    prevButtonNode.margins = [DYEdgeInsets Left:6.];
    [_root addChild:prevButtonNode];
  } else {
    DEReportMustFix(@"Could not find image with name: chevronUp");
  }

  NSImage *const nextButtonImage = [[self.class bundleImageNamed:@"chevronDown"] tintWithColor:[NSColor deIconPrimary]];
  if (nextButtonImage) {
    NSClickGestureRecognizer *const clickNextChevron =
      [[NSClickGestureRecognizer alloc] initWithTarget:self action:@selector(_nextClicked:)];
    _nextButtonView = [self _createImageViewWithImage:nextButtonImage recognizer:clickNextChevron];
    _nextButtonView.layer.maskedCorners = kCALayerMaxXMaxYCorner | kCALayerMaxXMinYCorner;
    auto nextButtonNode = [DYNode newWithView:_nextButtonView];
    nextButtonNode.size = [DYSize W:[DYDimension Fixed:34] H:[DYDimension Fixed:20]];
    [_root addChild:nextButtonNode];
  } else {
    DEReportMustFix(@"Could not find image with name: chevronDown");
  }

  // search menu
  [_searchTextField setSearchMenu:[self _createSearchMenu]];
  self.isActive = NO;

  return self;
}

- (void)setFrame:(NSRect)frame
{
  [super setFrame:frame];
  _root.size = [DYSize fromCGSize:frame.size];
  [_root setNeedsLayout];
}

- (void)setIsActive:(BOOL)isActive
{
  _isActive = isActive;

  if (isActive) {
    [self _showButtons];
    _searchTextField.state = DEActiveSearch;
  } else {
    [self hideAndDisableButtons];
    _searchTextField.state = DEHiddenSearch;
  }
  [self setNeedsLayout];
}

- (void)disableButtons
{
  _prevButtonView.enabled = NO;
  _nextButtonView.enabled = NO;
}

- (void)enableButtons
{
  _prevButtonView.enabled = YES;
  _nextButtonView.enabled = YES;
}

- (void)hideAndDisableButtons
{
  _prevButtonView.alphaValue = 0;
  _nextButtonView.alphaValue = 0;

  [self disableButtons];
}

- (void)mouseDown:(NSEvent *)event
{
  self.isActive = YES;
}

#pragma mark - Search category menu

- (IBAction)setSearchCategoryFrom:(NSMenuItem *)menuItem
{
  _filterCategory = static_cast<FilterCategory>([menuItem tag]);
  if (_filterCategory <= FilterCategory::MAX) {
    if (_filterCategory != NoneFilterCategory) {
      NSString *tokenLabel = [menuItem title];
      if (_filterCategory == ComponentFilterCategory) {
        tokenLabel = @"Comp";
      }
      [_searchTextField clearAllCategoryStrings];
      [_searchTextField addCategoryString:tokenLabel shouldAddLayerMenu:NO preselectLayerName:nil];
    } else {
      [_searchTextField clearAllCategoryStrings];
    }
  } else {
    DEReportMustFix(@"No FilterCategory for menuItem with title: %@", [menuItem title]);
  }

  [_delegate filterCategoryChanged:_filterCategory];
}

#pragma mark - Private methods

- (void)_prevClicked:(NSButton *)sender
{
  if (_prevButtonView.alphaValue == 0) {
    self.isActive = YES;
  } else {
    [_delegate prevButtonClicked];
  }
}

- (void)_nextClicked:(NSButton *)sender
{
  if (_nextButtonView.alphaValue == 0) {
    self.isActive = YES;
  } else {
    [_delegate nextButtonClicked];
  }
}

- (void)_showButtons
{
  _prevButtonView.alphaValue = 1;
  _nextButtonView.alphaValue = 1;
}

- (DYImageView *)_createImageViewWithImage:(NSImage *)image recognizer:(NSClickGestureRecognizer *)recognizer
{
  DYImageView *const imageView = [DYImageView new];
  imageView.image = image;
  imageView.wantsLayer = YES;
  imageView.layer.cornerRadius = 4.;
  imageView.layer.borderWidth = 0.5;
  imageView.layer.borderColor = [NSColor deUIBlack30].CGColor;
  imageView.layer.backgroundColor = [NSColor deSearchFieldBackground].CGColor;
  [imageView addGestureRecognizer:recognizer];
  return imageView;
}

- (NSMenu *)_createSearchMenu
{
  NSMenu *const cellMenu = [[NSMenu alloc] initWithTitle:NSLocalizedString(@"Search Menu", @"Search Menu title")];
  NSMenuItem *item;
  const CGFloat scale = [[NSScreen mainScreen] backingScaleFactor];
  const auto iconForPrototype = [&scale](NSString *proto) {
    NSImage *const icon = [NSImage de_imageForPrototype:proto
                                               platform:nil
                                                 system:nil
                                                   type:DEPatchTypeLayer
                                           systemLookup:nil
                                              inContext:DEPreviewContextLayer
                                                  scale:scale];
    [icon setTemplate:YES];
    return icon;
  };

  item = [[NSMenuItem alloc] initWithTitle:NSLocalizedString(@"Pick a Filter", @"Menu title")
                                    action:nil
                             keyEquivalent:@""];
  [item setTarget:self];
  [item setTag:NoneFilterCategory];
  [item setState:NSControlStateValueOff];
  [cellMenu insertItem:item atIndex:0];
  [cellMenu addItem:[NSMenuItem separatorItem]];

  item = [[NSMenuItem alloc] initWithTitle:NSLocalizedString(@"Component", @"Component Filter")
                                    action:@selector(setSearchCategoryFrom:)
                             keyEquivalent:@""];
  item.image = iconForPrototype(DEPatchPrototypeLocalComponentPrefix);
  [item setTarget:self];
  [item setTag:ComponentFilterCategory];
  [cellMenu insertItem:item atIndex:2];

  item = [[NSMenuItem alloc] initWithTitle:NSLocalizedString(@"Group", @"Group Filter")
                                    action:@selector(setSearchCategoryFrom:)
                             keyEquivalent:@""];
  item.image = iconForPrototype(DEPatchPrototypeLayerGroup);
  [item setTarget:self];
  [item setTag:GroupFilterCategory];
  [cellMenu insertItem:item atIndex:3];

  item = [[NSMenuItem alloc] initWithTitle:NSLocalizedString(@"Image", @"Image Filter")
                                    action:@selector(setSearchCategoryFrom:)
                             keyEquivalent:@""];
  item.image = iconForPrototype(DEPatchPrototypeImageLayer);
  [item setTarget:self];
  [item setTag:ImageFilterCategory];
  [cellMenu insertItem:item atIndex:4];

  item = [[NSMenuItem alloc] initWithTitle:NSLocalizedString(@"Shape", @"Shape Filter")
                                    action:@selector(setSearchCategoryFrom:)
                             keyEquivalent:@""];
  item.image = iconForPrototype(DEPatchPrototypeShapeLayer);
  [item setTarget:self];
  [item setTag:ShapeFilterCategory];
  [cellMenu insertItem:item atIndex:5];

  item = [[NSMenuItem alloc] initWithTitle:NSLocalizedString(@"Text", @"Image Filter")
                                    action:@selector(setSearchCategoryFrom:)
                             keyEquivalent:@""];
  item.image = iconForPrototype(DEPatchPrototypeTextLayer);
  [item setTarget:self];
  [item setTag:TextFilterCategory];
  [cellMenu insertItem:item atIndex:6];

  item = [[NSMenuItem alloc] initWithTitle:NSLocalizedString(@"Video", @"Image Filter")
                                    action:@selector(setSearchCategoryFrom:)
                             keyEquivalent:@""];
  item.image = iconForPrototype(DEPatchPrototypeVideoLayer);
  [item setTarget:self];
  [item setTag:VideoFilterCategory];
  [cellMenu insertItem:item atIndex:7];

  return cellMenu;
}

#pragma mark - DESearchFieldDelegate

- (void)setupViewForFocus
{
  if (_prevButtonView.alphaValue == 0 || _nextButtonView.alphaValue == 0) {
    self.isActive = YES;
  }
}

- (DEDropdownMenu)getLayerMenu
{
  return {.menu = nil, .selectedItem = nil};
}

- (void)searchFieldHasFocus:(DESearchField *)searchField
{
}

- (void)cancelButtonClicked
{
  [_delegate cancelButtonClicked];
}

- (void)deleteCategoryFilter:(NSString *)categoryFilter prependWithQueryString:(NSString *)queryString
{
}

- (void)deleteCategoryFilter:(NSString *)categoryFilter
{
}

@end
NS_ASSUME_NONNULL_END
