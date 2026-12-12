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

#import "DEValueInspectorRowItemView.h"

#import <QuartzCore/QuartzCore.h>

#import <DYDesktop/DYContainerView+Subclass.h>
#import <DYDesktop/DYLabel.h>
#import <EditorLib/DEMediaValueViewController.h>
#import <EditorLib/DEModelController.h>
#import <EditorLib/DEPortValueViewController.h>
#import <EditorLib/DEPortValueViewController+Internal.h>
#import <EditorLib/DEPulseValueViewController.h>
#import <EditorLib/DETextFieldValueViewController.h>
#import <EditorLib/DEValueInspectorDesignConstants.h>
#import <EditorUtils/DEComponentIndexPath.h>
#import <Model/DETypeInfo.h>
#import <Model/DEValue+DefaultValue.h>
#import <Model/DEValueFormatter.h>
#import <Model/DEValueType.h>
#import <OrigamiStyles/DEColor.h>
#import <OrigamiStyles/NSColor+DEColors.h>
#import <OrigamiStyles/NSFont+DEFonts.h>
#import <Utils/DESafeAccess.h>

// offsets
const CGFloat kIndexPlacesWidth = 9.0;
const CGFloat kSingleValueExtraOffset = 4.0;
const CGFloat kTextFieldOffset = 2.0;

@implementation DEValueInspectorRowItem {
  DEValueInspectorRowItemView *_view;
}

- (instancetype)initWithValue:(DEValue *)value
                    loopIndex:(NSUInteger)loopIndex
                    loopCount:(NSUInteger)loopCount
                     typeInfo:(DETypeInfo *)typeInfo
           currentContainerID:(DEIdentifier)currentContainerID
              modelController:(DEModelController *)modelController
              resourceManager:(DEResourceManager *)resourceManager
               valueFormatter:(DEValueFormatter *)valueFormatter
                    portModel:(DEPortModel *)portModel
              patchIdentifier:(DEIdentifier)patchIdentifier
                isLoopedValue:(BOOL)isLoopedValue
                      isInput:(BOOL)isInput
                  rowItemSize:(CGSize)rowItemSize
{
  self = [super initWithNibName:nil bundle:nil];
  if (!self) {
    return nil;
  }

  _view = [[DEValueInspectorRowItemView alloc] initWithValue:value
                                                   loopIndex:loopIndex
                                                   loopCount:loopCount
                                                    typeInfo:typeInfo
                                          currentContainerID:currentContainerID
                                             modelController:modelController
                                             resourceManager:resourceManager
                                              valueFormatter:valueFormatter
                                                   portModel:portModel
                                             patchIdentifier:patchIdentifier
                                               isLoopedValue:isLoopedValue
                                                     isInput:isInput
                                                 rowItemSize:rowItemSize];
  return self;
}

- (void)loadView
{
  self.view = _view;
  self.view.wantsLayer = YES;
}

- (void)prepareForReuse
{
  [super prepareForReuse];
  _view.hovered = NO;
}

- (void)setHovered:(BOOL)hovered
{
  _view.hovered = hovered;
  [_view updateHighlightBackground];
}

- (CGFloat)layoutAndReturnPreferredHeightForWidth:(CGFloat)width
{
  return kRowHeight;
}

- (void)enableVideoPreviewInteraction
{
  if ([_view respondsToSelector:@selector(enableVideoPreviewInteraction)]) {
    [_view enableVideoPreviewInteraction];
  }
}

- (void)updateValue:(DEValue *)value
{
  [_view updateValue:value];
}

@end

@implementation DEValueInspectorRowItemView {
  CALayer *_highlightBackground;
  DEPortValueViewController *_portValueViewController;
  DETypeInfo *_typeInfo;
  BOOL _isLoopedValue;
}

- (instancetype)initWithValue:(DEValue *)value
                    loopIndex:(NSUInteger)loopIndex
                    loopCount:(NSUInteger)loopCount
                     typeInfo:(DETypeInfo *)typeInfo
           currentContainerID:(DEIdentifier)currentContainerID
              modelController:(DEModelController *)modelController
              resourceManager:(DEResourceManager *)resourceManager
               valueFormatter:(DEValueFormatter *)valueFormatter
                    portModel:(DEPortModel *)portModel
              patchIdentifier:(DEIdentifier)patchIdentifier
                isLoopedValue:(BOOL)isLoopedValue
                      isInput:(BOOL)isInput
                  rowItemSize:(CGSize)rowItemSize
{
  self = [super initWithFrame:CGRectZero];
  if (!self) {
    return nil;
  }

  _typeInfo = typeInfo;
  _isLoopedValue = isLoopedValue;

  // layer for background highlight
  _highlightBackground = [CALayer new];
  [self setHighlightBackground];
  _highlightBackground.cornerRadius = 4;
  _highlightBackground.autoresizingMask = kCALayerWidthSizable | kCALayerHeightSizable;
  _highlightBackground.hidden = YES;
  [self.layer addSublayer:_highlightBackground];

  // layer for index
  DYLabel *indexField = [[DYLabel alloc]
    initWithAttributedString:[[NSAttributedString alloc]
                               initWithString:[@(loopIndex) description]
                                   attributes:@{
                                     NSFontAttributeName : [NSFont fbeValuePopoverIndexFont],
                                     NSForegroundColorAttributeName :
                                       deColorOr([NSColor tertiaryLabelColor], [NSColor fbeLoopIndexColor]),
                                   }]];

  CGSize indexSize = CGSize {kIndexPlacesWidth, kRowHeight};
  if (loopCount > 100) {
    indexSize.width = 3 * kIndexPlacesWidth;
  } else if (loopCount > 10) {
    indexSize.width = 2 * kIndexPlacesWidth;
  } else if (loopCount == 1) {
    indexSize.width = 0;
  }

  [self addSubview:indexField];

  DYNode *indexNode = [DYNode newWithView:(id<DYViewProtocol>)indexField];
  indexNode.origin = [DYPosition X:kHighlightInnerPadding - kTextFieldOffset Y:0 alignment:DYAlignmentLeft];
  indexNode.size = [DYSize W:[DYDimension Fixed:indexSize.width + kTextFieldOffset] H:[DYDimension Auto]];
  [self.root addChild:indexNode];

  // Horizontal Offsets
  CGFloat horizontalOffset = indexSize.width;
  if (!isLoopedValue) {
    horizontalOffset += kSingleValueExtraOffset;
  } else {
    horizontalOffset += kHighlightInnerPadding + kIndexToValuePadding;
  }

  // value
  Class typeClass = [DEPortValueViewController valueTypeClass:portModel];

  const DEPortValueLocation location =
    isLoopedValue ? DEPortValueLocationLoopPopover : DEPortValueLocationValueInspectorPopover;
  const DEPortValueComponentStylingAttributes styling = getStyling({
    .location = location,
    .supportsSimplifiedStyling = [typeClass supportsSimplifiedStyling],
  });

  std::optional<CGSize> customSize = std::nullopt;
  if ([typeClass supportsCustomSize]) {
    if (typeInfo.type == DEValueType::STRING && !isLoopedValue) {
      // Row Item size is based on the text height
      customSize = (CGSize) {
        rowItemSize.width,
        rowItemSize.height,
      };
    } else if (typeInfo.type == DEValueType::IMAGE || typeInfo.type == DEValueType::VIDEO) {
      // For media types, use the full row item size minus padding for the preview
      const CGFloat mediaPadding = 3;
      customSize = (CGSize) {
        rowItemSize.width - (horizontalOffset * 2),
        rowItemSize.height - (mediaPadding * 2),
      };
    } else {
      // For all other types, use the standard field height from styling
      customSize = (CGSize) {
        rowItemSize.width - (horizontalOffset * 2),
        styling.fieldHeight(),
      };
    }
  }

  if (typeClass != nil) {
    _portValueViewController =
      [[typeClass alloc] initWithPort:portModel
                           identifier:portModel.identifier
                              isInput:NO
                             location:location
                           customSize:customSize
                         bindingModel:nil
                                style:styling
                            component:NSNotFound
                              editing:NO
                       editingSubport:NSNotFound
                   currentContainerID:currentContainerID
                      modelController:modelController
                                 path:[DEComponentIndexPath responder:DEEditorResponderPatchEditor
                                                                patch:patchIdentifier
                                                                 port:portModel.identifier
                                                              isInput:isInput]
                      resourceManager:resourceManager
                       valueFormatter:valueFormatter
                  overrideHiddenValue:YES
                  shouldOverrideValue:isLoopedValue
                        overrideValue:value];
  }

  if (_portValueViewController != nil) {
    DYNode *valueNode = [DYNode newWithView:(id<DYViewProtocol>)_portValueViewController.view];
    CGSize viewSize = _portValueViewController.view.frame.size;
    valueNode.size = [DYSize fromCGSize:viewSize];

    CGFloat centeredY = MAX(0, (rowItemSize.height - viewSize.height) / 2);
    valueNode.origin = [DYPosition fromCGPoint:CGPointMake(horizontalOffset, centeredY)];

    [self.root addChild:valueNode];
  }

  return self;
}

- (void)layout
{
  [super layout];

  // Resize text detached windows
  if (_portValueViewController && _typeInfo.type == DEValueType::STRING && !_isLoopedValue) {
    CGSize newSize = (CGSize) {
      self.bounds.size.width,
      self.bounds.size.height,
    };

    // Notify text field view controllers that size changes
    DETextFieldValueViewController *textFieldVC =
      static_cast<DETextFieldValueViewController *>(_portValueViewController);
    if (textFieldVC) {
      const DEPortValueComponentStylingAttributes styling = getStyling({});
      [textFieldVC viewSizeDidUpdate:newSize withStyle:styling];
    }
  }

  // Resize video/image views in detached windows
  if (_portValueViewController && (_typeInfo.type == DEValueType::IMAGE || _typeInfo.type == DEValueType::VIDEO) &&
      !_isLoopedValue) {
    CGSize newSize = self.bounds.size;
    if (newSize.width > 0 && newSize.height > 0) {
      _portValueViewController.view.frame = CGRectMake(0, 0, newSize.width, newSize.height);
    }
  }
}

- (void)viewDidChangeEffectiveAppearance
{
  [self setHighlightBackground];
}

- (void)setHighlightBackground
{
  if (deColorEnabled()) {
    _highlightBackground.backgroundColor = [DEColor backgroundHighlightGreen].CGColor;
  } else if ([NSColor deIsDarkMode]) {
    _highlightBackground.backgroundColor = [NSColor fbeLoopHighlightDarkMode].CGColor;
  } else {
    _highlightBackground.backgroundColor = [NSColor fbeLoopHighlightLightMode].CGColor;
  }
}

- (CGFloat)layoutAndReturnPreferredHeightForWidth:(CGFloat)width
{
  return kRowHeight;
}

- (void)updateHighlightBackground
{
  if (_hovered) {
    _highlightBackground.hidden = NO;
  } else {
    _highlightBackground.hidden = YES;
  }
}

- (void)enableVideoPreviewInteraction
{
  if ([_portValueViewController isKindOfClass:[DEMediaValueViewController class]]) {
    [DESafeCastToClass(_portValueViewController, DEMediaValueViewController) enableVideoPreviewInteraction];
  }
}

- (void)updateValue:(DEValue *)value
{
  _portValueViewController.value = value;
}

@end
