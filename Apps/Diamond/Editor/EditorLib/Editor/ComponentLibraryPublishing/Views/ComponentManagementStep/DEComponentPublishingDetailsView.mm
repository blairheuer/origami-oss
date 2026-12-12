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

#import "DEComponentPublishingDetailsView.h"

#import <Common/DPlatforms.h>
#import <DYDesktop/DYContainerView+Subclass.h>
#import <DYDesktop/DYImageView.h>
#import <DYDesktop/DYLabel.h>
#import <DYDesktop/DYScrollContainer.h>
#import <DYDesktop/DYTextViewNode.h>
#import <DYDesktop/DYView.h>
#import <EditorLib/DEPatchLibraryInfo.h>
#import <EditorLib/DEPatchLibraryMain.h>
#import <EngineTypeAdapter/objc_interop.h>
#import <Inspector/DECheckerboardLayer.h>
#import <Inspector/DEInspectorTextField.h>
#import <Model/DEPatchEditorData.h>
#import <Model/DEPatchEditorDataLibraryInfo.h>
#import <Model/DEPatchModel.h>
#import <OrigamiStyles/NSColor+DEColors.h>
#import <RendererBase/DRImage.h>
#import <ViewUtils/DEFormDropdownField.h>
#import <ViewUtils/DEFormTextField.h>
#import <ViewUtils/DEFormTokenField.h>
#import <ViewUtils/DYFormTextView.h>

static const NSUInteger kDEComponentPublishingDetailsViewWidth = 428;
static const NSUInteger kDEComponentPublishingDetailsViewHeight =
  454; // only to start, the document view should grow/shrink as the description field grows/shrinks
static const NSUInteger kDEComponentPublishingDetailsViewPadding = 32;
static const NSUInteger kDEPostTitlePadding = 16;
static const NSUInteger kDEPreviewViewHeight = 120;
static const NSUInteger kDEPostPreviewSpacerHeight = 23;
static const NSUInteger kDEPlatformAndCategoryHeight = 32;
static const NSUInteger kDEPlatformItemWidth = 220;
static const NSUInteger kDECategoryItemWidth = 225;
static const NSUInteger kDEPlatformAndCategoryAndKeywordsItemsHeight = 22;
static const NSUInteger kDEPostCategorySpacerHeight = 8;
static const NSUInteger kDEKeywordsViewHeight = 60;
static const NSUInteger kDEKeywordsAndDescriptionSpacerHeight = 8;
static const CGFloat kDEDescriptionMinHeight = 80.f;

@implementation DEComponentPublishingDetailsView {
  __weak id<DEComponentPublishingDetailsViewDelegate> _delegate;
  DEComponent *_item;

  DYScrollContainer *_scrollContainer;
  DYContainer *_scrollViewContentContainer;

  DYLabel *_titleField;
  DYView *_previewView;
  DECheckerboardLayer *_checkerboardLayer;
  DEFormDropdownField *_platformButton;
  DEFormTextField *_categoryField;
  DEFormTokenField *_keywordsTokenField;
  DYFormTextView *_descriptionField;

  NSString *_selectedPlatform;
  NSString *_category;
  NSArray<NSString *> *_keywords;
  NSString *_description;
  DYImageView *_previewImageView;
  DYNode *_previewImageNode;
}

- (instancetype)initWithDelegate:(id<DEComponentPublishingDetailsViewDelegate>)delegate
{
  self = [super initWithFrame:NSZeroRect];
  if (!self) {
    return nil;
  }

  _delegate = delegate;

  self.root.direction = DYContainerDirectionVertical;

  _scrollViewContentContainer = [DYContainer newWithView:[DYView new]];
  _scrollViewContentContainer.direction = DYContainerDirectionVertical;
  _scrollViewContentContainer.size = [DYSize W:[DYDimension Fixed:kDEComponentPublishingDetailsViewWidth]
                                             H:[DYDimension.Auto withMinValue:kDEComponentPublishingDetailsViewHeight]];
  _scrollViewContentContainer.alignment = DYAlignmentTopLeft;
  _scrollViewContentContainer.paddings = [DYEdgeInsets T:kDEComponentPublishingDetailsViewPadding
                                                       R:kDEComponentPublishingDetailsViewPadding
                                                       B:kDEComponentPublishingDetailsViewPadding
                                                       L:kDEComponentPublishingDetailsViewPadding];

  _scrollContainer = [DYScrollContainer newWithContent:_scrollViewContentContainer];
  _scrollContainer.size = [DYSize Same:DYDimension.Grow];
  NSScrollView *scrollView = _scrollContainer.scrollView;
  scrollView.drawsBackground = NO;
  [self.root addChild:_scrollContainer];

  // title
  {
    _titleField = [[DYLabel alloc]
      initWithAttributedString:titleAttributedString(NSLocalizedString(@"Title", @"Placeholder text"))];

    _titleField.useSingleLineMode = NO;
    _titleField.lineBreakMode = NSLineBreakByWordWrapping;
    _titleField.enableTruncation = NO;
    // This needs to be container to add padding
    DYNode *titleFieldNode = [DYContainer newWithView:_titleField];
    titleFieldNode.size = [DYSize W:DYDimension.Grow H:DYDimension.Auto];
    titleFieldNode.margins = [DYEdgeInsets Bottom:kDEPostTitlePadding];

    [_scrollViewContentContainer addChild:titleFieldNode];
  }

  // preview
  {
    _previewView = [DYView new];
    DYContainer *previewNode = [DYContainer newWithView:_previewView];
    previewNode.size = [DYSize W:DYDimension.Grow H:[DYDimension Fixed:kDEPreviewViewHeight]];
    previewNode.margins = [DYEdgeInsets Bottom:kDEPostPreviewSpacerHeight];
    previewNode.alignment = DYAlignmentCenter;
    _previewView.layer.cornerRadius = 8;
    _previewView.layer.borderWidth = 1;
    _previewView.layer.masksToBounds = true;
    [self setPreviewBorder];

    [_scrollViewContentContainer addChild:previewNode];

    // checkerboard layer
    _checkerboardLayer = [[DECheckerboardLayer alloc] init];
    [self setCheckerboardBackground];
    _checkerboardLayer.componentSize = 5;
    [_previewView.layer addSublayer:_checkerboardLayer];

    // add imageView
    _previewImageView = [DYImageView new];
    _previewImageView.imageScaling = NSImageScaleProportionallyDown;
    _previewImageNode = [DYNode newWithView:_previewImageView];
    _previewImageNode.size = [DYSize Same:DYDimension.Grow];
    [previewNode addChild:_previewImageNode];
  }

  // platform
  {
    DYContainer *platformNode = [DYContainer newWithView:[DYView new]];
    platformNode.direction = DYContainerDirectionHorizontal;
    platformNode.size = [DYSize W:DYDimension.Grow H:[DYDimension Fixed:kDEPlatformAndCategoryHeight]];
    platformNode.alignment = DYAlignmentCenter;
    platformNode.horizontalSpacing = [DYSpacing Between];

    [_scrollViewContentContainer addChild:platformNode];

    DYLabel *platformTextField = [[DYLabel alloc]
      initWithAttributedString:[[NSAttributedString alloc]
                                 initWithString:NSLocalizedString(@"Platform", @"Platform text")
                                     attributes:@ {
                                       NSForegroundColorAttributeName : [NSColor deTextPrimary],
                                       NSFontAttributeName : [NSFont systemFontOfSize:12 weight:NSFontWeightRegular],
                                     }]];
    [platformNode addChild:[DYNode newWithView:platformTextField]];

    _selectedPlatform = DRPlatformAny;
    _platformButton = [[DEFormDropdownField alloc]
      initWithOptions:[@[ _selectedPlatform ] arrayByAddingObjectsFromArray:DAllPlatforms()]
             selected:_selectedPlatform
             onChange:^(NSString *platform, NSUInteger index) {
               [self _onPlatformChange:platform index:index];
             }];

    DYNode *platformButtonNode = [DYNode newWithView:_platformButton];
    platformButtonNode.size = [DYSize fromCGSize: {
                                                    .width = kDEPlatformItemWidth,
                                                    .height = kDEPlatformAndCategoryAndKeywordsItemsHeight,
                                                  }];

    [platformNode addChild:platformButtonNode];
  }

  // category
  {
    DYContainer *catergoryNode = [DYContainer newWithView:[DYView new]];
    catergoryNode.direction = DYContainerDirectionHorizontal;
    catergoryNode.size = [DYSize W:DYDimension.Grow H:[DYDimension Fixed:kDEPlatformAndCategoryHeight]];
    catergoryNode.alignment = DYAlignmentCenter;
    catergoryNode.horizontalSpacing = [DYSpacing Between];
    catergoryNode.margins = [DYEdgeInsets Bottom:kDEPostCategorySpacerHeight];
    [_scrollViewContentContainer addChild:catergoryNode];

    DYLabel *categoryLabel = [[DYLabel alloc]
      initWithAttributedString:[[NSAttributedString alloc]
                                 initWithString:NSLocalizedString(@"Category", @"Category text")
                                     attributes:@ {
                                       NSForegroundColorAttributeName : [NSColor deTextPrimary],
                                       NSFontAttributeName : [NSFont systemFontOfSize:12 weight:NSFontWeightRegular],
                                     }]];

    [catergoryNode addChild:[DYNode newWithView:categoryLabel]];

    _categoryField = [[DEFormTextField alloc] initWithTitle:nil
                                                placeholder:@"Category Name"
                                            onTextDidChange:nil
                                            onDidEndEditing:^(NSString *category) {
                                              [self _onCategoryChange:category];
                                            }];

    DYNode *categoryFieldNode = [DYNode newWithView:_categoryField];
    categoryFieldNode.size = [DYSize fromCGSize: {
                                                   .width = kDECategoryItemWidth,
                                                   .height = kDEPlatformAndCategoryAndKeywordsItemsHeight,
                                                 }];
    [catergoryNode addChild:categoryFieldNode];
  }

  // keywords
  {
    DYContainer *keywordsNode = [DYContainer newWithView:[DYView new]];
    keywordsNode.direction = DYContainerDirectionVertical;
    keywordsNode.size = [DYSize W:DYDimension.Grow H:[DYDimension Fixed:kDEKeywordsViewHeight]];
    keywordsNode.alignment = DYAlignmentTopLeft;
    [_scrollViewContentContainer addChild:keywordsNode];

    DYLabel *keywordLabel = [[DYLabel alloc]
      initWithAttributedString:[[NSAttributedString alloc]
                                 initWithString:NSLocalizedString(@"Keywords", @"Keywords text")
                                     attributes:@ {
                                       NSForegroundColorAttributeName : [NSColor deTextPrimary],
                                       NSFontAttributeName : [NSFont systemFontOfSize:12 weight:NSFontWeightRegular],
                                     }]];
    DYNode *keyboardLabelNode = [DYNode newWithView:keywordLabel];
    keyboardLabelNode.margins = [DYEdgeInsets Bottom:kDEKeywordsAndDescriptionSpacerHeight];
    [keywordsNode addChild:keyboardLabelNode];

    _keywords = [NSArray new];
    _keywordsTokenField = [[DEFormTokenField alloc]
      initWithTokens:_keywords
         placeholder:NSLocalizedString(@"Keywords separated by Enter key", @"Title for the keywords of a component")
            onChange:^(NSArray<NSString *> *keywords) {
              [self _onKeywordsChange:keywords];
            }];

    DYNode *keyboardTokenFieldsNode = [DYNode newWithView:_keywordsTokenField];
    keyboardTokenFieldsNode.size = [DYSize W:DYDimension.Grow
                                           H:[DYDimension Fixed:kDEPlatformAndCategoryAndKeywordsItemsHeight]];
    [keywordsNode addChild:keyboardTokenFieldsNode];
  }

  // description
  {
    DYContainer *descriptionNode = [DYContainer newWithView:[DYView new]];
    descriptionNode.direction = DYContainerDirectionVertical;
    descriptionNode.size = [DYSize W:DYDimension.Grow H:DYDimension.Auto];
    descriptionNode.alignment = DYAlignmentTopLeft;
    [_scrollViewContentContainer addChild:descriptionNode];

    DYLabel *descriptionLabel = [[DYLabel alloc]
      initWithAttributedString:[[NSAttributedString alloc]
                                 initWithString:NSLocalizedString(@"Description", @"Description text")
                                     attributes:@ {
                                       NSForegroundColorAttributeName : [NSColor deTextPrimary],
                                       NSFontAttributeName : [NSFont systemFontOfSize:12 weight:NSFontWeightRegular],
                                     }]];
    DYNode *descriptionLabelNode = [DYNode newWithView:descriptionLabel];
    descriptionLabelNode.margins = [DYEdgeInsets Bottom:kDEKeywordsAndDescriptionSpacerHeight];
    [descriptionNode addChild:descriptionLabelNode];

    auto __weak weakSelf = self;

    _descriptionField = [[DYFormTextView alloc] initWithText:nil
      placeholder:@"Write description here\u2026"
      onTextDidChange:^(NSString *newDescription) {
        if (auto strongSelf = weakSelf) {
          [strongSelf.root setNeedsLayout];
        }
      }
      onDidEndEditing:^(NSString *newDescription) {
        [weakSelf _onDescriptionChange:newDescription];
      }];
    DYTextViewNode *descriptionFieldNode = [[DYTextViewNode alloc] initWithTextView:_descriptionField];
    descriptionFieldNode.size = [DYSize W:DYDimension.Grow H:[DYDimension.Auto withMinValue:kDEDescriptionMinHeight]];
    [descriptionNode addChild:descriptionFieldNode];
  }

  return self;
}

- (void)layout
{
  [super layout];
  _checkerboardLayer.frame = _previewView.bounds;
}

- (void)viewDidChangeEffectiveAppearance
{
  [super viewDidChangeEffectiveAppearance];
  [self setCheckerboardBackground];
  [self setPreviewBorder];
}

- (void)setCheckerboardBackground
{
  if ([NSColor deIsDarkMode]) {
    _checkerboardLayer.primaryColor = [NSColor deWashLightDarkMode];
    _checkerboardLayer.secondaryColor = [NSColor deWashLightestDarkMode];
  } else {
    _checkerboardLayer.primaryColor = [NSColor deWashLightLightMode];
    _checkerboardLayer.secondaryColor = [NSColor deWashLightestLightMode];
  }
}

- (void)setPreviewBorder
{
  if ([NSColor deIsDarkMode]) {
    _previewView.layer.borderColor = [[NSColor deUIBlack15DarkMode] CGColor];
  } else {
    _previewView.layer.borderColor = [[NSColor deUIBlack15LightMode] CGColor];
  }
}

- (void)_onPlatformChange:(NSString *)platform index:(NSUInteger)index
{
  if (index == 0) {
    self->_selectedPlatform = DRPlatformAny;
  } else {
    self->_selectedPlatform = platform;
  }
  [_delegate componentPublishingDetailsView:self didSetPlatform:_selectedPlatform forItem:_item];
}

- (void)_onCategoryChange:(NSString *)category
{
  _category = category;
  [_delegate componentPublishingDetailsView:self didSetCategory:_category forItem:_item];
}

- (void)_onKeywordsChange:(NSArray<NSString *> *)keywords
{
  _keywords = keywords;
  [_delegate componentPublishingDetailsView:self didSetKeywords:_keywords forItem:_item];
}

- (void)_onDescriptionChange:(NSString *)description
{
  _description = description;
  [_delegate componentPublishingDetailsView:self didSetDescription:_description forItem:_item];
}

- (void)setItem:(DEComponent *)item
{
  _item = item;
  DEPatchEditorDataLibraryInfo *libraryInfo = item.editorData.libraryInfo;
  [self _setTitleField:item.name];
  [self _setPlatform:libraryInfo.platform];
  [self _setCategory:libraryInfo.category];
  [self _setKeywords:libraryInfo.aliases];
  [self _setDescription:libraryInfo.about];
}

- (void)_setTitleField:(NSString *)titleText
{
  if (titleText) {
    [_titleField setAttributedString:titleAttributedString(NSLocalizedString(titleText, @"Title text"))];
  }
}

static NSAttributedString *titleAttributedString(NSString *text)
{
  NSMutableParagraphStyle *paragraphStyle = [NSMutableParagraphStyle new];
  paragraphStyle.lineBreakMode = NSLineBreakByWordWrapping;

  NSDictionary<NSAttributedStringKey, id> *attributes = @ {
    NSForegroundColorAttributeName : [NSColor deTextPrimary],
    NSFontAttributeName : [NSFont systemFontOfSize:24 weight:NSFontWeightBold],
    NSParagraphStyleAttributeName : paragraphStyle,
  };

  return [[NSAttributedString alloc] initWithString:text attributes:attributes];
}

- (void)_setPlatform:(NSString *)platform
{
  _selectedPlatform = (platform == nil || [platform isEqual:@""]) ? NSLocalizedString(DRPlatformAny, nil) : platform;
  [_platformButton selectItemWithTitle:_selectedPlatform];
}

- (void)_setCategory:(NSString *)category
{
  if (!category) {
    category = @"";
  }
  _category = category;
  [_categoryField setStringValue:_category];
}

- (void)_setKeywords:(NSArray<NSString *> *)keywords
{
  if (!keywords) {
    keywords = @[];
  }
  _keywords = keywords;
  [_keywordsTokenField updateTokens:_keywords];
}

- (void)_setDescription:(NSString *)description
{
  _description = (description == nil) ? @"" : description;
  [_descriptionField setString:_description];
}

- (void)setDRImage:(nullable DRImage *)image
{
  NSImage *nsImage;
  if (image != nil) {
    CGSize size = CGSizeMake(CGImageGetWidth(image.CGImage), CGImageGetHeight(image.CGImage));
    nsImage = [[NSImage alloc] initWithCGImage:image.CGImage size:size];
  }
  [self setNSImage:nsImage];
}

- (void)setNSImage:(nullable NSImage *)image
{
  _previewImageView.image = image;
  _previewImageNode.enable = (image != nil);
}

- (void)clearFocus
{
  // See if we can remove this
  // used to force the DidEndEditing methods to ensure any changes are saved
  [[_categoryField window] makeFirstResponder:nil];
  [[_keywordsTokenField window] makeFirstResponder:nil];
  [[_descriptionField window] makeFirstResponder:nil];
}

- (BOOL)hasFixedSize
{
  return NO;
}

- (CGSize)autoSize:(CGSize)availableSize
{
  self.root.size = [DYSize W:[DYDimension Fixed:kDEComponentPublishingDetailsViewWidth]
                           H:[DYDimension Fixed:availableSize.height]];

  return [self.root rootSizeComputingIfNecessary];
}

@end
