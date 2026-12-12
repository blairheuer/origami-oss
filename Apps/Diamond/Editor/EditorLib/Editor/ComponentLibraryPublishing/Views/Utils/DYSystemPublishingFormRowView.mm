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

#import "DYSystemPublishingFormRowView.h"

#import <DEReportObjC/DEReportObjC.h>
#import <DYDesktop/DYContainerView.h>
#import <DYDesktop/DYContainerView+Subclass.h>
#import <OrigamiStyles/NSColor+DEColors.h>
#import <OrigamiStyles/NSFont+DEFonts.h>
#import <Utils/NSEvent+DAdditions.h>
#import <ViewUtils/DEImageView.h>

@implementation DYSystemPublishingFormRowView {
  DYSystemPublishingFormRowViewType _type;
  DYLabel *_labelField;
  DYNode *_labelNode;
  NSString *_text;
  NSTextAlignment _textAlignment;
}

- (instancetype)initWithLabel:(NSString *)label type:(DYSystemPublishingFormRowViewType)type
{
  self = [super initWithFrame:CGRectZero];
  if (!self) {
    return nil;
  }

  _type = type;
  _text = label;
  _textAlignment = NSTextAlignmentRight;

  self.root.direction = DYContainerDirectionHorizontal;
  self.root.alignment = DYAlignmentLeft;

  // Label Field Container is to vertical align the label
  DYView *const labelFieldContainerView = [DYView new];
  DYContainer *const labelFieldContainer = [DYContainer newWithView:labelFieldContainerView];
  labelFieldContainer.size = [DYSize W:DYDimension.Auto H:DYDimension.Grow];
  labelFieldContainer.direction = DYContainerDirectionVertical;
  labelFieldContainer.alignment = _getLabelVerticalAlignmentForType(type);
  [self.root addChild:labelFieldContainer];

  _labelField = [[DYLabel alloc] initWithAttributedString:_labelAttributedString(label, _textAlignment)];
  _labelNode = [DYNode newWithView:_labelField];
  _labelNode.size = [DYSize fromCGSize:CGSize {
                                         .width = kDYSystemPublishingFormRowTitleWidth,
                                         .height = kDYSystemPublishingFormRowTitleHeight,
                                       }];

  _labelNode.margins = [DYEdgeInsets T:_getTopMarginLabelForType(type)
                                     R:kDYSystemPublishingFormRowViewTitleToFieldSpacerWidth
                                     B:0
                                     L:0];

  [labelFieldContainer addChild:_labelNode];

  return self;
}

- (void)setLabelSize:(CGSize)size
{
  _labelNode.size = [DYSize fromCGSize:size];
}

- (void)setTextAlignment:(NSTextAlignment)alignment
{
  if (_textAlignment == alignment) {
    return;
  }
  _textAlignment = alignment;
  [_labelField setAttributedString:_labelAttributedString(_text, alignment)];
}

static CGFloat _getTopMarginLabelForType(DYSystemPublishingFormRowViewType type)
{
  switch (type) {
    case DYSystemPublishingFormRowViewTypeTextView:
      return kDYTextViewTitleLabelTop;
    case DYSystemPublishingFormRowViewTypeImagePicker:
      return kDYImagePickerTitleLabelTop;
    case DYSystemPublishingFormRowViewTypeDropdown:
    case DYSystemPublishingFormRowViewTypeTextField:
      return 0;
    default:
      DE_SWITCH_UNEXPECTED_VALUE_REPORT_AND_ABORT(DYSystemPublishingFormRowViewType, type);
  }
}

static DYAlignment _getLabelVerticalAlignmentForType(DYSystemPublishingFormRowViewType type)
{
  switch (type) {
    case DYSystemPublishingFormRowViewTypeTextView:
    case DYSystemPublishingFormRowViewTypeImagePicker:
      return DYAlignmentTop;
    case DYSystemPublishingFormRowViewTypeTextField:
    case DYSystemPublishingFormRowViewTypeDropdown:
      return DYAlignmentCenter;
    default:
      DE_SWITCH_UNEXPECTED_VALUE_REPORT_AND_ABORT(DYSystemPublishingFormRowViewType, type);
  }
}

static NSAttributedString *_labelAttributedString(NSString *string, NSTextAlignment textAlignment)
{
  NSMutableParagraphStyle *const paragraphStyle = [NSMutableParagraphStyle new];
  paragraphStyle.alignment = textAlignment;
  NSDictionary<NSAttributedStringKey, id> *attributes = @ {
    NSFontAttributeName : [NSFont systemFontOfSize:12 weight:NSFontWeightRegular],
    NSForegroundColorAttributeName : [NSColor deTextPrimary],
    NSParagraphStyleAttributeName : paragraphStyle
  };
  return [[NSAttributedString alloc] initWithString:string attributes:attributes];
}

- (BOOL)hasFixedSize
{
  return NO;
}

- (CGFloat)getHeight
{
  DEReportMustFix(@"Must define height in child class");
  return 0;
}

- (CGSize)autoSize:(CGSize)availableSize
{
  return CGSize {
    .width = availableSize.width,
    .height = self.getHeight,
  };
}

@end
