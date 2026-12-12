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

#import "DYFormRowField.h"

#import <DEReportObjC/DEReportObjC.h>
#import <DYDesktop/DYLabel.h>
#import <DYLayout/DYLayout.h>
#import <OrigamiStyles/NSColor+DEColors.h>
#import <ViewUtils/DEFormDropdownField.h>

static const CGFloat DYFormRowFieldLeftColumnWidthWide = 96.f;
static const CGFloat DYFormRowFieldLeftColumnWidthCompact = 66.f;
static const CGFloat DYFormRowFieldLeftMarginTopCompact = 3.f;
static const CGFloat DYFormRowFieldLeftMarginTopWide = 3.f;

static CGFloat _widthFromRowStyle(DYFormRowFieldStyle style)
{
  switch (style) {
    case DYFormRowFieldStyleCompact:
      return DYFormRowFieldLeftColumnWidthCompact;
    case DYFormRowFieldStyleWide:
      return DYFormRowFieldLeftColumnWidthWide;
    default:
      DE_SWITCH_UNEXPECTED_VALUE_REPORT_AND_ABORT(DYFormRowFieldStyle, style);
  }
}

static CGFloat _marginTopFromStyle(DYFormRowFieldStyle style)
{
  switch (style) {
    case DYFormRowFieldStyleCompact:
      return DYFormRowFieldLeftMarginTopCompact;
    case DYFormRowFieldStyleWide:
      return DYFormRowFieldLeftMarginTopWide;
    default:
      DE_SWITCH_UNEXPECTED_VALUE_REPORT_AND_ABORT(DYFormRowFieldStyle, style);
  }
}

DYContainer *DYMakeFormRowFieldContainer(NSString *title,
                                         DYFormRowFieldTitlePosition titlePosition,
                                         DYFormRowFieldStyle style,
                                         DYNode *content)
{
  DYContainer *const root = [DYContainer newWithView:[DYView new]];
  if (titlePosition == DYFormRowFieldTitlePositionLeft) {
    root.horizontalSpacing = [DYSpacing Fixed:16.f];
    root.direction = DYContainerDirectionHorizontal;
    root.alignment = DYAlignmentLeft;
  } else {
    root.verticalSpacing = [DYSpacing Fixed:9.f];
    root.direction = DYContainerDirectionVertical;
    root.alignment = DYAlignmentTopLeft;
  }
  // Title Field
  DYLabel *const titleField = [[DYLabel alloc]
    initWithAttributedString:[[NSAttributedString alloc]
                               initWithString:title
                                   attributes:@ {
                                     NSFontAttributeName : [NSFont systemFontOfSize:12 weight:NSFontWeightMedium],
                                     NSForegroundColorAttributeName : NSColor.deTextPrimary,
                                   }]];
  DYNode *const fieldNode = [DYNode newWithView:titleField];
  if (titlePosition == DYFormRowFieldTitlePositionLeft) {
    fieldNode.size = [DYSize W:[DYDimension Fixed:_widthFromRowStyle(style)] H:DYDimension.Grow];
    fieldNode.margins = [DYEdgeInsets T:_marginTopFromStyle(style) R:0 B:0 L:0];
  } else {
    fieldNode.size = [DYSize W:DYDimension.Auto H:DYDimension.Auto];
    fieldNode.margins = [DYEdgeInsets T:_marginTopFromStyle(style) R:0 B:9. L:0];
  }

  [root addChild:fieldNode];
  [root addChild:content];
  return root;
}
