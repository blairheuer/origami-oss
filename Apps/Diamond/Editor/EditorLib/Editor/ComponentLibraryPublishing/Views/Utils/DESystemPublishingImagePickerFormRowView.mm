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

#import "DESystemPublishingImagePickerFormRowView.h"

#import <DYDesktop/DYContainerView+Subclass.h>
#import <DYDesktop/DYPushButton.h>
#import <EditorUtils/NSBundle+ImageLoading.h>
#import <ViewUtils/DEImageView.h>

@implementation DESystemPublishingImagePickerFormRowView {
  NSClickGestureRecognizer *_doubleClickIconGestureRecognizer;
  DYPushButton *_imageSelectionButton;
}

- (instancetype)initImagePickerWithLabel:(NSString *)label
                            currentImage:(NSImage *)currentImage
                         recommendedSize:(NSString *)recommendedSize
                           imageDelegate:(nullable id<DEImageViewDelegate>)imageDelegate
                                  target:(nullable id)target
                                  action:(nullable SEL)action
{
  CGSize imageSize = CGSize {
    .width = kDYSystemPublishingFormRowImagePickerViewSize,
    .height = kDYSystemPublishingFormRowImagePickerViewSize,
  };
  return [self initImagePickerWithLabel:label
                           currentImage:currentImage
                              imageSize:imageSize
                        recommendedSize:recommendedSize
                          imageDelegate:imageDelegate
                                 target:target
                                 action:action];
}

- (instancetype)initImagePickerWithLabel:(NSString *)label
                            currentImage:(NSImage *)currentImage
                               imageSize:(CGSize)imageSize
                         recommendedSize:(NSString *)recommendedSize
                           imageDelegate:(nullable id<DEImageViewDelegate>)imageDelegate
                                  target:(nullable id)target
                                  action:(nullable SEL)action
{
  self = [super initWithLabel:label type:DYSystemPublishingFormRowViewTypeImagePicker];
  if (!self) {
    return nil;
  }

  _imageView = [[DEImageView alloc] initWithFrame:NSZeroRect];
  _imageView.delegate = imageDelegate;
  _imageView.editable = YES;
  _imageView.canAcceptImageData = NO;
  _imageView.showFocusRingWhenDropTarget = YES;
  if (auto checkeredImage = [self.class bundleImageNamed:@"CheckeredPreview"]) {
    _imageView.backgroundColor = [NSColor colorWithPatternImage:checkeredImage];
  }

  _imageView.layer.cornerRadius = 8;
  _imageView.layer.borderWidth = 1;
  _imageView.layer.masksToBounds = YES;
  _imageView.layer.contentsGravity = kCAGravityResizeAspectFill;
  _imageView.image = currentImage;
  _imageView.wantsLayer = YES;

  DYNode *const imageNode = [DYNode newWithView:_imageView];
  imageNode.size = [DYSize fromCGSize:imageSize];
  imageNode.margins = [DYEdgeInsets Right:kDYSystemPublishingFormRowViewTitleToFieldSpacerWidth];

  _doubleClickIconGestureRecognizer = [[NSClickGestureRecognizer alloc] initWithTarget:target action:action];
  _doubleClickIconGestureRecognizer.numberOfClicksRequired = 2;
  [_imageView addGestureRecognizer:_doubleClickIconGestureRecognizer];

  [self setImageViewBorder];
  [self.root addChild:imageNode];

  // Upload icon button view.

  DYView *const imageSelectionContainerView = [DYView new];
  DYContainer *const imageSelectionContainerNode = [DYContainer newWithView:imageSelectionContainerView];
  imageSelectionContainerNode.direction = DYContainerDirectionVertical;
  imageSelectionContainerNode.size = [DYSize W:[DYDimension Fixed:kDYImageUploadViewWidth] H:DYDimension.Grow];
  imageSelectionContainerNode.alignment = DYAlignmentCenter;
  [self.root addChild:imageSelectionContainerNode];

  // Upload button.
  _imageSelectionButton = [DYPushButton new];
  _imageSelectionButton.attributedTitle = [[NSAttributedString alloc]
    initWithString:NSLocalizedString(@"Choose file...", @"Description for choose file button")];
  _imageSelectionButton.target = target;
  _imageSelectionButton.action = action;

  DYNode *const imageSelectionButtonNode = [DYNode newWithView:_imageSelectionButton];
  if (@available(macOS 26.0, *)) {
  } else {
    imageSelectionButtonNode.margins = [DYEdgeInsets T:0
                                                     R:kDYPushButtonAdjustmentMarginValue
                                                     B:kDYPushButtonAdjustmentMarginValue
                                                     L:kDYPushButtonAdjustmentMarginValue];
  }
  [imageSelectionContainerNode addChild:imageSelectionButtonNode];

  // Recommended Size Label.
  DYLabel *recommendedSizeLabel =
    [[DYLabel alloc] initWithAttributedString:_recommendedAttributedString(recommendedSize)];
  DYNode *recommendedSizeLabelNode = [DYNode newWithView:recommendedSizeLabel];
  recommendedSizeLabelNode.size = [DYSize W:DYDimension.Auto H:[DYDimension Fixed:kDYRecommendedSizeHeight]];
  [imageSelectionContainerNode addChild:recommendedSizeLabelNode];

  return self;
}

static NSAttributedString *_recommendedAttributedString(NSString *string)
{
  NSDictionary<NSAttributedStringKey, id> *attributes = @ {
    NSFontAttributeName : [NSFont systemFontOfSize:11 weight:NSFontWeightRegular],
    NSForegroundColorAttributeName : [NSColor deTextSecondary],
    NSParagraphStyleAttributeName : [DYLabel centeredParagraph],
  };
  return [[NSAttributedString alloc] initWithString:string attributes:attributes];
}

- (void)viewDidChangeEffectiveAppearance
{
  [self setImageViewBorder];
}

- (void)setImageViewBorder
{
  if ([NSColor deIsDarkMode]) {
    _imageView.layer.borderColor = [[NSColor deUIBlack15DarkMode] CGColor];
  } else {
    _imageView.layer.borderColor = [[NSColor deUIBlack15LightMode] CGColor];
  }
}

- (CGFloat)getHeight
{
  return kDYSystemPublishingFormRowImagePickerViewSize;
}

@end
