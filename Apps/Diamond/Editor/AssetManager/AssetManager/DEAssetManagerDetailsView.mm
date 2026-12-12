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

#import "DEAssetManagerDetailsView.h"

#import <DEResourceInfo+AssetManager.h>
#import <DYDesktop/DYContainerView+Subclass.h>
#import <DYDesktop/DYImageView.h>
#import <DYDesktop/DYLabel.h>
#import <DYDesktop/DYScrollContainer.h>
#import <DesktopUIUtils/NSImage+Color.h>
#import <DesktopUIUtils/NSImage+Transformations.h>
#import <EditorLib/NSImage+LayerIcons.h>
#import <EditorUtils/NSURL+ContentTypes.h>
#import <Model/DEResourceInfo.h>
#import <Model/DEResourceInfo+Utils.h>
#import <OrigamiStyles/NSColor+DEColors.h>
#import <OrigamiStyles/NSFont+DEFonts.h>
#import <Utils/NSString+DAdditions.h>
#import <ViewUtils/DEScrollView.h>

#import "DEAssetManagerConstants.h"
#import "DEAssetManagerImageFetcher.h"
#import "DEAssetResourceUsageViewItem.h"

@implementation DEAssetManagerDetailsView {
  DYScrollContainer *_scrollContainer;
  DYContainer *_scrollViewContentContainer;
  // Header information
  DYView *_previewView;
  DYContainer *_previewViewContainer;
  DYLabel *_nameTextField;
  DYContainer *_folderAndTextView;
  DYImageView *_folderIcon;
  DYLabel *_subTextField;

  // File Information Section
  DYContainer *_fileInformationContainer;

  DYContainer *_dimensionsDetailContainer;
  DYLabel *_dimensionsLabel;

  DYContainer *_durationDetailContainer;
  DYLabel *_durationLabel;

  DYContainer *_codecDetailContainer;
  DYLabel *_codecLabel;

  DYContainer *_resolutionDetailContainer;
  DYLabel *_resolutionLabel;

  DYContainer *_profileDetailContainer;
  DYLabel *_profileLabel;

  DYContainer *_colorProfileDetailContainer;
  DYLabel *_colorProfileLabel;

  DYContainer *_placesUsed;
  DYContainer *_placesUsedItemsContainer;
  DYLabel *_placesUsedHeader;
}

- (instancetype)initWithFrame:(NSRect)frameRect
{
  self = [super initWithFrame:frameRect];
  if (!self) {
    return nil;
  }
  [self setupViews];
  [self _setUpFileInformationView];
  [self _setUpPlacesUsed];
  return self;
}

- (void)setupViews
{
  self.root.direction = DYContainerDirectionVertical;
  self.root.alignment = DYAlignmentCenter;

  NSScrollView *scrollView = [[NSScrollView alloc] initWithFrame:CGRectZero];
  scrollView.hasVerticalScroller = YES;

  DYView *scrollViewContentView = [DYView new];
  _scrollViewContentContainer = [[DYContainer alloc] initWithView:scrollViewContentView];
  _scrollViewContentContainer.direction = DYContainerDirectionVertical;
  _scrollViewContentContainer.size = [DYSize W:[DYDimension Percentage:100] H:DYDimension.Auto];
  _scrollViewContentContainer.paddings = [DYEdgeInsets T:0 R:8 B:0 L:8];
  scrollViewContentView.backgroundColor = [NSColor deDarkWash];

  _scrollContainer = [DYScrollContainer newWithCustomScrollView:scrollView withContent:_scrollViewContentContainer];
  _scrollContainer.direction = DYContainerDirectionVertical;
  _scrollContainer.size = [DYSize Same:[DYDimension Percentage:100]];
  _scrollContainer.scrollView.backgroundColor = [NSColor deDarkWash];
  [self.root addChild:_scrollContainer];

  _previewView = [[DYView alloc] initWithFrame:NSZeroRect];
  _previewView.layer.cornerRadius = 8.;
  _previewViewContainer = [DYContainer newWithView:_previewView];
  _previewViewContainer.size = [DYSize W:[DYDimension Percentage:100] H:[DYDimension Fixed:92.]];
  _previewViewContainer.margins = [DYEdgeInsets T:kDEAssetManagerSpacingDouble R:0 B:kDEAssetManagerSpacingDouble L:0];
  _previewViewContainer.alignment = DYAlignmentCenter;
  [_scrollViewContentContainer addChild:_previewViewContainer];

  _nameTextField = [[DYLabel alloc] initWithAttributedString:[NSAttributedString new]];
  DYNode *const nameFieldNode = [DYNode newWithView:_nameTextField];
  nameFieldNode.size = [DYSize W:[DYDimension Percentage:100] H:DYDimension.Auto];
  [_scrollViewContentContainer addChild:nameFieldNode];

  _folderAndTextView = [DYContainer newWithView:[DYView new]];
  _folderAndTextView.size = [DYSize W:[DYDimension Percentage:100] H:[DYDimension Fixed:15]];
  _folderAndTextView.direction = DYContainerDirectionHorizontal;
  _folderAndTextView.margins = [DYEdgeInsets Top:4.];

  _folderIcon = [[DYImageView alloc] initWithFrame:NSZeroRect];
  [self _setFolderIcon];
  DYNode *folderIconNode = [DYNode newWithView:_folderIcon];
  folderIconNode.size = [DYSize Same:[DYDimension Fixed:15]];
  folderIconNode.margins = [DYEdgeInsets T:0 R:1 B:0 L:1];
  [_folderAndTextView addChild:folderIconNode];

  _subTextField = [[DYLabel alloc] initWithAttributedString:[NSAttributedString new]];
  DYNode *subTextFieldNode = [[DYNode alloc] initWithView:_subTextField];
  subTextFieldNode.size = [DYSize W:[DYDimension Percentage:100] H:DYDimension.Auto];
  [_folderAndTextView addChild:subTextFieldNode];

  [_scrollViewContentContainer addChild:_folderAndTextView];
}

- (void)_setUpFileInformationView
{
  _fileInformationContainer = [DYContainer newWithView:[DYView new]];
  _fileInformationContainer.size = [DYSize W:[DYDimension Percentage:100] H:DYDimension.Auto];
  _fileInformationContainer.alignment = DYAlignmentCenter;
  _fileInformationContainer.direction = DYContainerDirectionVertical;

  DYNode *divider = [self dividerView];
  [_fileInformationContainer addChild:divider];

  DYLabel *title = [[DYLabel alloc]
    initWithAttributedString:[[NSAttributedString alloc]
                               initWithString:NSLocalizedString(@"File Information",
                                                                @"Asset Manager File information title.")
                                   attributes:_sectionTitleAttributes()]];
  DYNode *titleNode = [[DYNode alloc] initWithView:title];
  titleNode.size = [DYSize W:[DYDimension Percentage:100] H:DYDimension.Auto];
  titleNode.margins = [DYEdgeInsets Bottom:10];
  [_fileInformationContainer addChild:titleNode];

  _dimensionsLabel = [[DYLabel alloc] initWithAttributedString:[NSAttributedString new]];
  _durationLabel = [[DYLabel alloc] initWithAttributedString:[NSAttributedString new]];
  _codecLabel = [[DYLabel alloc] initWithAttributedString:[NSAttributedString new]];
  _resolutionLabel = [[DYLabel alloc] initWithAttributedString:[NSAttributedString new]];
  _profileLabel = [[DYLabel alloc] initWithAttributedString:[NSAttributedString new]];
  _colorProfileLabel = [[DYLabel alloc] initWithAttributedString:[NSAttributedString new]];

  _dimensionsDetailContainer = [self _createFileDetailPairWithLabel:@"Dimensions" valueField:_dimensionsLabel];
  _durationDetailContainer = [self _createFileDetailPairWithLabel:@"Duration" valueField:_durationLabel];
  _codecDetailContainer = [self _createFileDetailPairWithLabel:@"Codec" valueField:_codecLabel];
  _resolutionDetailContainer = [self _createFileDetailPairWithLabel:@"Resolution" valueField:_resolutionLabel];
  _profileDetailContainer = [self _createFileDetailPairWithLabel:@"Profile" valueField:_profileLabel];
  _colorProfileDetailContainer = [self _createFileDetailPairWithLabel:@"Color profile" valueField:_colorProfileLabel];

  [_fileInformationContainer addChild:_dimensionsDetailContainer];
  [_fileInformationContainer addChild:_durationDetailContainer];
  [_fileInformationContainer addChild:_codecDetailContainer];
  [_fileInformationContainer addChild:_resolutionDetailContainer];
  [_fileInformationContainer addChild:_profileDetailContainer];
  [_fileInformationContainer addChild:_colorProfileDetailContainer];

  [_scrollViewContentContainer addChild:_fileInformationContainer];
}

- (void)_setUpPlacesUsed
{
  _placesUsed = [DYContainer newWithView:[DYView new]];
  _placesUsed.size = [DYSize W:[DYDimension Percentage:100] H:DYDimension.Auto];
  [_placesUsed addChild:[self dividerView]];

  _placesUsedHeader = [[DYLabel alloc]
    initWithAttributedString:[[NSAttributedString alloc]
                               initWithString:NSLocalizedString(@"Places Used",
                                                                @"Asset Manager File information title.")
                                   attributes:_sectionTitleAttributes()]];
  DYNode *placedUsedHeaderNode = [[DYNode alloc] initWithView:_placesUsedHeader];
  placedUsedHeaderNode.size = [DYSize W:[DYDimension Percentage:100] H:DYDimension.Auto];
  placedUsedHeaderNode.margins = [DYEdgeInsets Bottom:10];
  [_placesUsed addChild:placedUsedHeaderNode];

  _placesUsedItemsContainer = [DYContainer newWithView:[DYView new]];
  _placesUsedItemsContainer.size = [DYSize W:[DYDimension Percentage:100] H:DYDimension.Auto];
  _placesUsedItemsContainer.direction = DYContainerDirectionVertical;
  _placesUsedItemsContainer.alignment = DYAlignmentCenter;
  [_placesUsed addChild:_placesUsedItemsContainer];

  [_scrollViewContentContainer addChild:_placesUsed];
}

- (void)setInfoForLottieAnimationWithDimensions:(CGSize)dimensions duration:(NSString *)duration
{
  [_dimensionsLabel
    setAttributedString:[[NSAttributedString alloc]
                          initWithString:[NSString
                                           stringWithFormat:@"%d x %d", (int)dimensions.width, (int)dimensions.height]
                              attributes:_fileInformationValueAttributes()]];

  [_durationLabel setAttributedString:[[NSAttributedString alloc] initWithString:duration
                                                                      attributes:_fileInformationValueAttributes()]];
  _durationDetailContainer.enable = YES;

  _codecDetailContainer.enable = NO;
  _profileDetailContainer.enable = NO;
  _resolutionDetailContainer.enable = NO;
  _colorProfileDetailContainer.enable = NO;
}

- (void)setInfoForImageWithDimensions:(CGSize)dimensions
                           resolution:(NSString *)resolution
                         colorProfile:(NSString *)colorProfile
{
  [_dimensionsLabel
    setAttributedString:[[NSAttributedString alloc]
                          initWithString:[NSString
                                           stringWithFormat:@"%d x %d", (int)dimensions.width, (int)dimensions.height]
                              attributes:_fileInformationValueAttributes()]];

  [_resolutionLabel setAttributedString:[[NSAttributedString alloc] initWithString:resolution
                                                                        attributes:_fileInformationValueAttributes()]];
  _resolutionDetailContainer.enable = YES;

  [_colorProfileLabel
    setAttributedString:[[NSAttributedString alloc] initWithString:colorProfile
                                                        attributes:_fileInformationValueAttributes()]];
  _colorProfileDetailContainer.enable = YES;

  _durationDetailContainer.enable = NO;
  _codecDetailContainer.enable = NO;
  _profileDetailContainer.enable = NO;
}

- (void)setInfoForVideoWithDimensions:(CGSize)dimensions
                             duration:(NSString *)duration
                                codec:(NSString *)codec
                              profile:(NSString *)profile
{
  [_dimensionsLabel
    setAttributedString:[[NSAttributedString alloc]
                          initWithString:[NSString
                                           stringWithFormat:@"%d x %d", (int)dimensions.width, (int)dimensions.height]
                              attributes:_fileInformationValueAttributes()]];

  [_durationLabel setAttributedString:[[NSAttributedString alloc] initWithString:duration
                                                                      attributes:_fileInformationValueAttributes()]];
  _durationDetailContainer.enable = YES;

  [_codecLabel setAttributedString:[[NSAttributedString alloc] initWithString:codec
                                                                   attributes:_fileInformationValueAttributes()]];
  _codecDetailContainer.enable = YES;

  [_profileLabel setAttributedString:[[NSAttributedString alloc] initWithString:profile
                                                                     attributes:_fileInformationValueAttributes()]];
  _profileDetailContainer.enable = YES;

  _resolutionDetailContainer.enable = NO;
  _colorProfileDetailContainer.enable = NO;
}

- (void)setDetailsForAssets:(NSArray<DEResourceInfo *> *)assets
          usingImageFetcher:(DEAssetManagerImageFetcher *)imgFetcher
         usingResourceUsage:(nullable DEResourceUsage *)usage
{
  const BOOL oneAssetSelected = assets.count == 1;
  const BOOL multipleAssetSelected = assets.count > 1;

  // Update with asset if one selected
  if (oneAssetSelected) {
    DEResourceInfo *resourceInfo = assets.firstObject;
    [self _removeImagePile];
    auto __weak weakSelf = self;
    [_previewViewContainer addChild:[self _imageViewFromImage:[NSImage imageNamed:@"icon_document_small"]]];

    [imgFetcher fetchImageFromResource:resourceInfo
           completionBlockOnMainThread:^(NSImage *_Nullable img) {
             if (!img) {
               return;
             }
             if (auto strongSelf = weakSelf) {
               [strongSelf _removeImagePile];
               [strongSelf->_previewViewContainer addChild:[strongSelf _imageViewFromImage:img]];
             }
           }];

    if (resourceInfo.name) {
      [_nameTextField
        setAttributedString:[[NSAttributedString alloc]
                              initWithString:resourceInfo.name
                                  attributes:@{NSForegroundColorAttributeName : [NSColor deTextPrimary]}]];
    }
    NSString *subtext =
      [NSString stringWithFormat:@"%@ | %@",
                                 [NSURL descriptionForUTType:resourceInfo.fileUTType],
                                 [NSString stringFromBytes:resourceInfo.fileSize.unsignedLongLongValue]];
    [_subTextField setAttributedString:[[NSAttributedString alloc]
                                         initWithString:subtext
                                             attributes:@{NSForegroundColorAttributeName : [NSColor deTextSecondary]}]];

    _fileInformationContainer.enable = YES;
    if (resourceInfo.type == DEResourceTypeImage) {
      [self setInfoForImageWithDimensions:resourceInfo.size
                               resolution:[resourceInfo resolution]
                             colorProfile:[resourceInfo colorProfile]];
    } else if (resourceInfo.type == DEResourceTypeVideo) {
      [self setInfoForVideoWithDimensions:resourceInfo.size
                                 duration:[resourceInfo formattedDuration]
                                    codec:[resourceInfo codec]
                                  profile:[resourceInfo videoProfile]];
    } else if (resourceInfo.type == DEResourceTypeLottieAnimation) {
      [self setInfoForLottieAnimationWithDimensions:resourceInfo.size duration:[resourceInfo formattedDuration]];
    } else {
      _fileInformationContainer.enable = NO;
    }

    [self _prepPlacedUsedForNewItems];
    if (usage) {
      [_placesUsedHeader
        setAttributedString:[[NSAttributedString alloc]
                              initWithString:[NSString stringWithFormat:@"Places Used (%lu)", usage.containers.count]
                                  attributes:_sectionTitleAttributes()]];
      for (DEPatchContainer *container in usage.containers) {
        DEAssetResourceUsageViewItem *useditem = [DEAssetResourceUsageViewItem new];
        [useditem setResourceUsageContainer:container];
        [_placesUsedItemsContainer addChild:useditem.root];
      }
      [_placesUsed setEnable:YES];
    }
  } else if (multipleAssetSelected) {
    unsigned long long totalSize = 0;
    for (DEResourceInfo *resource in assets) {
      totalSize += resource.fileSize.unsignedLongLongValue;
    }
    [_previewViewContainer addChild:[self _imagePileFromResources:assets usingImageFetcher:imgFetcher]];
    [_nameTextField
      setAttributedString:[[NSAttributedString alloc]
                            initWithString:[NSString stringWithFormat:@"%lu items", (unsigned long)assets.count]
                                attributes:@{NSForegroundColorAttributeName : [NSColor deTextPrimary]}]];
    [_subTextField setAttributedString:[[NSAttributedString alloc]
                                         initWithString:[NSString stringFromBytes:totalSize]
                                             attributes:@{NSForegroundColorAttributeName : [NSColor deTextSecondary]}]];
    _fileInformationContainer.enable = !multipleAssetSelected;
    _placesUsed.enable = !multipleAssetSelected;
  }

  self.root.enable = oneAssetSelected || multipleAssetSelected;

  [self layout];
}

#pragma mark - Helpers
- (DYContainer *)_createFileDetailPairWithLabel:(NSString *)title valueField:(DYLabel *)textField
{
  DYContainer *fileDetail = [DYContainer newWithView:[DYView new]];
  fileDetail.size = [DYSize W:[DYDimension Percentage:100] H:[DYDimension Fixed:15.]];
  fileDetail.direction = DYContainerDirectionHorizontal;
  fileDetail.alignment = DYAlignmentCenter;
  fileDetail.margins = [DYEdgeInsets Top:4.];
  fileDetail.horizontalSpacing = [DYSpacing Between];

  NSAttributedString *labelString =
    [[NSAttributedString alloc] initWithString:title
                                    attributes:@{
                                      NSForegroundColorAttributeName : [NSColor deTextSecondary],
                                      NSFontAttributeName : [NSFont fbeAssetManagerDetailsFileItem]
                                    }];
  DYLabel *label = [[DYLabel alloc] initWithAttributedString:labelString];
  DYNode *labelNode = [[DYNode alloc] initWithView:label];
  [fileDetail addChild:labelNode];

  DYContainer *valuesCol = [DYContainer newWithView:[DYView new]];
  valuesCol.direction = DYContainerDirectionHorizontal;
  valuesCol.alignment = DYAlignmentCenter;

  DYContainer *valueContainer = [[DYContainer alloc] initWithView:textField];
  valueContainer.alignment = DYAlignmentRight;
  valueContainer.size = [DYSize W:DYDimension.Auto H:[DYDimension Fixed:13.]];
  [valuesCol addChild:valueContainer];

  [fileDetail addChild:valuesCol];
  return fileDetail;
}

- (void)viewDidChangeEffectiveAppearance
{
  [self _setFolderIcon];
}

- (void)_setFolderIcon
{
  NSImage *folderIcon = [NSImage imageNamed:@"icon_folder_dark_mode"];
  _folderIcon.image =
    [NSColor deIsDarkMode] ? folderIcon : [folderIcon tintWithColor:[NSColor fbeInsertLayerIconPreviewTintColor]];
}

- (DYNode *)dividerView
{
  DYView *dividerView = [DYView new];
  dividerView.backgroundColor = [NSColor fbePatchPickerPopoverDivider];
  DYNode *dividerNode = [[DYNode alloc] initWithView:dividerView];
  dividerNode.size = [DYSize W:[DYDimension Percentage:100] H:[DYDimension Fixed:1]];
  dividerNode.margins = [DYEdgeInsets T:kDEAssetManagerSpacingDouble R:0 B:kDEAssetManagerSpacingDouble L:0];
  return dividerNode;
}

- (DYNode *)_imageViewFromImage:(NSImage *)image
{
  DYImageView *view = [DYImageView new];
  DYNode *imageNode = [[DYNode alloc] initWithView:view];
  imageNode.size = [DYSize Same:[DYDimension Percentage:100]];
  view.layer.cornerRadius = 8.;
  view.imageScaling = NSImageScaleProportionallyUpOrDown;
  view.image = image;
  return imageNode;
}

- (void)_clearSubviewsInParentViewContainer:(DYContainer *)parentViewContainer
{
  NSArray<DYNode __kindof *> *const children = parentViewContainer.children;
  for (DYNode __kindof *child in children) {
    [parentViewContainer removeChild:child];
  }

  [self.root setNeedsLayout];
}

- (void)_removeImagePile
{
  [self _clearSubviewsInParentViewContainer:_previewViewContainer];
}

- (void)_prepPlacedUsedForNewItems
{
  [self _clearSubviewsInParentViewContainer:_placesUsedItemsContainer];
}

- (DYContainer *)_imagePileFromResources:(NSArray<DEResourceInfo *> *)assets
                       usingImageFetcher:(DEAssetManagerImageFetcher *)imgFetcher
{
  [self _removeImagePile];
  float degrees = 10;

  DYView *pileView = [DYView new];
  DYContainer *pileContainer = [[DYContainer alloc] initWithView:pileView];
  pileContainer.size = [DYSize Same:[DYDimension Percentage:100]];

  // Only pile the last 5 images to save time
  NSRange endRange = NSMakeRange(assets.count >= 5 ? assets.count - 5 : 0, MIN(assets.count, 5));
  NSArray *assetsToPile = [assets subarrayWithRange:endRange];
  for (DEResourceInfo *resource in assetsToPile) {
    bool isLastObject = (resource == assets.lastObject);
    NSImage __block *rotatedImage =
      [[NSImage imageNamed:@"icon_document_small"] rotateImageByDegrees:(isLastObject ? 0 : degrees)];
    auto __weak weakSelf = self;
    [imgFetcher fetchImageFromResource:resource
           completionBlockOnMainThread:^(NSImage *_Nullable img) {
             if (!img) {
               return;
             }
             if (auto strongSelf = weakSelf) {
               rotatedImage = [img rotateImageByDegrees:(isLastObject ? 0 : degrees)];
             }
           }];

    if (degrees > 0) {
      degrees -= (degrees * 2);
    } else if (degrees < 0) {
      degrees += (degrees * -2);
    }
    [pileContainer addChild:[self _imageViewFromImage:rotatedImage]];
  }
  return pileContainer;
}

static NSDictionary<NSAttributedStringKey, id> *_fileInformationValueAttributes()
{
  static NSDictionary<NSAttributedStringKey, id> *attrs;
  static dispatch_once_t onceToken;
  dispatch_once(&onceToken, ^{
    NSMutableParagraphStyle *paragraphStyle = [NSMutableParagraphStyle new];
    paragraphStyle.alignment = NSTextAlignmentCenter;
    paragraphStyle.lineBreakMode = NSLineBreakByTruncatingMiddle;
    attrs = @ {
      NSForegroundColorAttributeName : [NSColor deTextPrimary],
      NSFontAttributeName : [NSFont fbeAssetManagerDetailsFileItem]
    };
  });
  return attrs;
}

static NSDictionary<NSAttributedStringKey, id> *_sectionTitleAttributes()
{
  static NSDictionary<NSAttributedStringKey, id> *attrs;
  static dispatch_once_t onceToken;
  dispatch_once(&onceToken, ^{
    NSMutableParagraphStyle *paragraphStyle = [NSMutableParagraphStyle new];
    paragraphStyle.alignment = NSTextAlignmentCenter;
    paragraphStyle.lineBreakMode = NSLineBreakByTruncatingMiddle;
    attrs = @ {
      NSForegroundColorAttributeName : [NSColor deTextPrimary],
      NSFontAttributeName : [NSFont fbeAssetManagerDetailsSectionTitle]
    };
  });
  return attrs;
}

- (CGSize)autoSize:(CGSize)availableSize
{
  return {kDEAssetManagerDetailsWidth, availableSize.height};
}

- (BOOL)hasFixedSize
{
  return NO;
}

@end
