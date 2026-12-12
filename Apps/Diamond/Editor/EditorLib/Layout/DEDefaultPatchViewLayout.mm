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

#import "DEDefaultPatchViewLayout.h"

#import <unordered_map>

#import <EditorLib/DEGraphComponentLayoutQueries.h>
#import <EditorLib/DEPatchViewLayout+Styling.h>
#import <EditorLib/DEPortViewLayout.h>
#import <EditorLib/DEStyle.h>
#import <Model/DEGlobalVariableConnection.h>
#import <Model/DEPatchEditorData.h>
#import <Model/DEPatchModel+Classifications.h>
#import <Model/DEPatchModel+Search.h>
#import <Model/DEPatchModel+Utils.h>
#import <Model/DEPortModel.h>
#import <Model/DEWirelessReceiverOrigin+GlobalVariables.h>
#import <OrigamiStyles/DEColor.h>

NS_ASSUME_NONNULL_BEGIN

static const CGFloat kHackSpaceBetweenTitleAndSubtitle = -4;
static const CGFloat kHackSpaceBetweenTypeArrowsAndPatchBorder = 9.5;

// This is the default line fragment text padding for NSTextContainer.
// If this changes, our measurements will be inaccurate.
static const CGFloat kNSTextContainerDefaultPadding = 5 * 2;

static const CGFloat kPatchComponentTitleHeight = deGrid * 3;
static const CGFloat kPatchComponentSpacingBottom = floor(deGrid * 0.2);
static const CGFloat kPatchComponentSubtitleHeight = deGrid * 2;
static const CGSize kPortChangeSize = CGSizeMake(30, 7);
static const CGSize kTypeArrowSize = CGSizeMake(5, 9);
static const CGFloat kTypeOptionRectWidth = 2 * deGrid;
static const NSInteger kWirelessBroadcasterImageSize = 16;
static const NSInteger kWirelessBroadcasterImageSizeOld = 12;
static NSString *const kWirelessBroadcasterPatchDefaultName = @"Name Broadcaster";

@implementation DEDefaultPatchViewLayout

+ (CGSize)patchSizeForInsertion
{
  // Pure function to return a logical size of a patch for insertion
  // By default leave space for 3 rows of ports + title + bottom spacing
  const CGFloat insertPatchHeight =
    kPatchComponentTitleHeight + kPatchComponentSpacingAbovePorts + kPatchComponentSpacingBottom + (3 * (2 * deGrid));
  return CGSizeMake(10, insertPatchHeight);
}

- (NSArray<DEWirelessReceiverOrigin *> *)localBroadcasters
{
  NSMutableArray<DEWirelessReceiverOrigin *> *finalLocalBroadcasters = [NSMutableArray new];

  NSArray<DEWirelessReceiverOrigin *> *localPatches = [[self.layoutDelegate localBroadcasterPatches]
    sortedArrayUsingComparator:^NSComparisonResult(DEWirelessReceiverOrigin *a, DEWirelessReceiverOrigin *b) {
      NSString *nameA = [a getNameOfWirelessReceiverOrigin];
      NSString *nameB = [b getNameOfWirelessReceiverOrigin];
      return [nameA compare:nameB options:NSCaseInsensitiveSearch | NSDiacriticInsensitiveSearch];
    }];

  // Add the local broadcaster options
  if (localPatches.count) {
    DEWirelessReceiverOrigin *origin = [self.layoutDelegate receiverOriginForReceiverPatch:self.patch.identifier];
    for (DEWirelessReceiverOrigin *localPatch in localPatches) {
      if (![localPatch isValid:origin]) {
        continue;
      }
      [finalLocalBroadcasters addObject:localPatch];
    }
  }

  return [finalLocalBroadcasters copy];
}

- (NSArray<DEWirelessReceiverOrigin *> *)globalBroadcasters
{
  NSMutableArray<DEWirelessReceiverOrigin *> *finalGlobalBroadcasters = [NSMutableArray new];

  NSArray<NSString *> *orderedContainers = [self.layoutDelegate componentPrototypesInDependencyOrder];

  // Sort the global broadcasters by descending container order
  NSArray<DEWirelessReceiverOrigin *> *availableGlobalBroadcasters = [[self.layoutDelegate globalBroadcasterPatches]
    sortedArrayUsingComparator:^NSComparisonResult(DEWirelessReceiverOrigin *a, DEWirelessReceiverOrigin *b) {
      NSString *containerA = [a getContainerOfWirelessReceiverOrigin];
      if ([containerA isEqualToString:@"root"]) {
        return NSOrderedAscending;
      }

      NSString *containerB = [b getContainerOfWirelessReceiverOrigin];
      if ([containerB isEqualToString:@"root"]) {
        return NSOrderedDescending;
      }

      const NSUInteger containerIndexA = [orderedContainers indexOfObject:containerA];
      const NSUInteger containerIndexB = [orderedContainers indexOfObject:containerB];
      return [@(containerIndexB) compare:@(containerIndexA)];
    }];

  // Add the global broadcaster options
  if (availableGlobalBroadcasters.count) {
    NSMutableSet<DEGlobalVariableConnection *> *displayedBroadcasters = [NSMutableSet new];
    DEWirelessReceiverOrigin *receiverOrigin =
      [self.layoutDelegate receiverOriginForReceiverPatch:self.patch.identifier];
    for (DEWirelessReceiverOrigin *globalPatch in availableGlobalBroadcasters.reverseObjectEnumerator) {
      NSString *broadcasterName = [globalPatch getNameOfWirelessReceiverOrigin];
      DETypeInfo *broadcasterTypeInfo = [globalPatch getTypeOfWirelessReceiverOrigin];
      DEGlobalVariableConnection *connection =
        [[DEGlobalVariableConnection alloc] initWithPatchName:broadcasterName patchTypeInfo:broadcasterTypeInfo];

      if (![displayedBroadcasters containsObject:connection]) {
        if (![globalPatch isValid:receiverOrigin]) {
          continue;
        }
        [finalGlobalBroadcasters addObject:globalPatch];
        [displayedBroadcasters addObject:connection];
      } else {
        // Skip this broadcaster.  We know that the global broadcaster that has already been added is closer to the receiver because we ordered the global broadcasters in descending container order and traverse the list in reverse.
        continue;
      }
    }
  }

  return [finalGlobalBroadcasters.reverseObjectEnumerator.allObjects copy];
}

- (void)measureBoundaries
{
  const CGSize titleBackgroundSize = [self titleBackgroundSize];
  const CGSize portContainerSize = [self portContainerSize];
  const CGSize layerAreaSize = [self layerAreaSize];
  const CGFloat titleAndPortsWidth = MAX(titleBackgroundSize.width, portContainerSize.width);
  const CGSize totalSize = CGSizeMake(titleAndPortsWidth + layerAreaSize.width,
                                      MAX(titleBackgroundSize.height + portContainerSize.height, layerAreaSize.height));
  const CGSize roundedTotalSize = roundSizeToGrid(totalSize, DEGraphGrid);
  const CGFloat roundedTitleAndPortsWidth = roundedTotalSize.width - layerAreaSize.width;

  self.frame = {self.frame.origin, roundedTotalSize};
  _backgroundLayer =
    CGRectInset({CGPointZero, self.frame.size}, [DEStyle patchBorderPadding], [DEStyle patchBorderPadding]);
  CGFloat leftOffset = 0;
  if ([self.patch isProducer]) {
    leftOffset = [self measurePreviewLayerAndBorder:leftOffset layerAreaWidth:layerAreaSize.width];
  }
  _titleBackgroundViewFrame = {{leftOffset, 0}, {roundedTitleAndPortsWidth, titleBackgroundSize.height}};
  self.portContainerViewFrame = {
    {leftOffset, titleBackgroundSize.height},
    {roundedTitleAndPortsWidth, CGRectGetHeight(_backgroundLayer) - titleBackgroundSize.height}};
  leftOffset = leftOffset + CGRectGetWidth(_titleBackgroundViewFrame);
  if ([self.patch isConsumer] && ![self.patch isWirelessBroadcaster]) {
    [self measurePreviewLayerAndBorder:leftOffset layerAreaWidth:layerAreaSize.width];
  }
  const CGFloat titleHeight = self.titleAttributed.size.height;
  const CGFloat leftAlignAdjustment = deColorEnabled() ? 1 : 0;
  _titleViewFrame =
    (CGRect) {.origin =
                (CGPoint) {
                  .x = (_titleBackgroundViewFrame.origin.x + [DEStyle patchBorderPadding] +
                        kHackSpaceBetweenTypeArrowsAndPatchBorder + leftAlignAdjustment),
                  .y = (_titleBackgroundViewFrame.origin.y + (kPatchComponentTitleHeight - titleHeight) / 2),
                },
              .size = (CGSize) {
                .width = (_titleBackgroundViewFrame.size.width - 2 * kHackSpaceBetweenTypeArrowsAndPatchBorder -
                          leftAlignAdjustment),
                .height = titleHeight,
              }};

  if (self.subtitle.length) {
    _subtitleViewFrame = (CGRect) {
      .origin =
        (CGPoint) {
          .x = (_titleBackgroundViewFrame.origin.x + [DEStyle patchBorderPadding] +
                kHackSpaceBetweenTypeArrowsAndPatchBorder + leftAlignAdjustment),
          .y = (_titleBackgroundViewFrame.origin.y + kPatchComponentTitleHeight + kHackSpaceBetweenTitleAndSubtitle),
        },
      .size = (CGSize) {.width = (_titleBackgroundViewFrame.size.width - 2 * kHackSpaceBetweenTypeArrowsAndPatchBorder -
                                  leftAlignAdjustment),
                        .height = kPatchComponentSubtitleHeight},
    };
  } else {
    _subtitleViewFrame = {_titleBackgroundViewFrame.origin, CGSizeZero};
  }

  // Place type arrows inline with output port dots
  CGFloat typeOptionOriginX = CGRectGetMaxX(_titleBackgroundViewFrame);

  // If the patch has no output ports, don't consider preview layer since it will be on the right
  if (self.outputPortLayouts && self.outputPortLayouts.count > 0) {
    typeOptionOriginX += CGRectGetMaxX(_previewLayerFrame);
  }
  const CGPoint typeOptionOrigin = CGPointMake(typeOptionOriginX, _titleBackgroundViewFrame.origin.y);

  _typeOptionFrame = {{
                        typeOptionOrigin.x - kHackSpaceBetweenTypeArrowsAndPatchBorder,
                        typeOptionOrigin.y + ((_titleBackgroundViewFrame.size.height - kTypeArrowSize.height) / 2),
                      },
                      kTypeArrowSize};
  _typeOptionRect = {
    {
      typeOptionOrigin.x - kTypeOptionRectWidth,
      typeOptionOrigin.y,
    },
    {kTypeOptionRectWidth, _titleBackgroundViewFrame.size.height},
  };

  _variablePortDragBackgroundFrame = {
    {
      (_backgroundLayer.size.width - kPortChangeSize.width) / 2,
      CGRectGetHeight(self.frame) -
        (deColorEnabled() ? (ceil(kPortChangeSize.height / 2) + 1) : ([DEStyle patchSelectionBorderWidth] - 1)),
    },
    kPortChangeSize};
  _variablePortDragFrame = {{
                              [DEStyle patchChangePortCountDragBorderWidth],
                              [DEStyle patchChangePortCountDragBorderWidth],
                            },
                            {kPortChangeSize.width - (2 * [DEStyle patchChangePortCountDragBorderWidth]),
                             kPortChangeSize.height - (2 * [DEStyle patchChangePortCountDragBorderWidth])}};

  if ([self.patch isWirelessBroadcaster] || [self.patch isWirelessReceiver]) {
    const CGFloat spacingSide =
      [self.patch isGlobalWirelessBroadcaster] || [self.patch isGlobalWirelessReceiver] ? 3 : 1;
    if (deColorEnabled()) {
      const CGFloat xOffset = [self.patch isWirelessReceiver]
        ? (layerAreaSize.width + _backgroundLayer.origin.x + spacingSide)
        : (CGRectGetMaxX(_backgroundLayer) - kWirelessBroadcasterImageSize - spacingSide);
      _wirelessImageFrame = {{xOffset, CGRectGetMaxY(_backgroundLayer) - kWirelessBroadcasterImageSize - 3},
                             {kWirelessBroadcasterImageSize, kWirelessBroadcasterImageSize}};
    } else {
      const CGFloat xOffset = [self.patch isWirelessReceiver]
        ? (layerAreaSize.width + _backgroundLayer.origin.x + spacingSide)
        : (CGRectGetMaxX(_backgroundLayer) - kWirelessBroadcasterImageSizeOld - spacingSide);
      _wirelessImageFrame = {{xOffset, CGRectGetMaxY(_backgroundLayer) - kWirelessBroadcasterImageSizeOld - 3},
                             {kWirelessBroadcasterImageSizeOld, kWirelessBroadcasterImageSizeOld}};
    }
    if ([self.patch isWirelessReceiver]) {
      const CGSize wirelessReceiverArrowSize = {5, 9};
      _wirelessReceiverArrowFrame = {
        {
          CGRectGetMaxX(_titleViewFrame),
          _titleBackgroundViewFrame.origin.y +
            ((_titleBackgroundViewFrame.size.height - wirelessReceiverArrowSize.height) / 2),
        },
        wirelessReceiverArrowSize};
    }
  }
}

- (CGSize)titleBackgroundSize
{
  const CGSize titleSize = self.titleAttributed.size;
  const CGFloat titleHeight =
    kPatchComponentTitleHeight + (self.subtitle ? kPatchComponentSubtitleHeight : 0) - [DEStyle patchBorderPadding];
  const CGFloat widthPadding = kNSTextContainerDefaultPadding + 2 * kHackSpaceBetweenTypeArrowsAndPatchBorder;
  CGFloat headerWidth = titleSize.width + widthPadding;

  // Only count the subtitle width if it's not just the prototype name.
  // This ensures patches with the same structure have the same width,
  // regardless of prototype name length.
  BOOL subtitleIsPrototype = [self.subtitle isEqualToString:self.patch.prototype];
  if (self.subtitle.length && !subtitleIsPrototype) {
    const CGSize subtitleSize = self.subtitleAttributed.size;
    headerWidth = MAX(headerWidth, subtitleSize.width + widthPadding);
  }

  if ([self.patch isWirelessBroadcaster] || [self.patch isWirelessReceiver]) {
    headerWidth += [DEStyle patchBorderPadding] * 2;
  }
  return CGSizeMake(headerWidth, titleHeight);
}

- (CGSize)portContainerSize
{
  CGFloat maxWidth = 0;
  CGFloat totalPortHeights = 0;
  for (NSUInteger i = 0; i < MAX(self.inputPortLayouts.count, self.outputPortLayouts.count); ++i) {
    const CGSize inputSize = (i < self.inputPortLayouts.count) ? self.inputPortLayouts[i].frame.size : CGSizeZero;
    const CGSize outputSize = (i < self.outputPortLayouts.count) ? self.outputPortLayouts[i].frame.size : CGSizeZero;
    const auto rowWidth = inputSize.width + outputSize.width + [DEStyle spacingBetweenInputOutputPortViews];
    maxWidth = MAX(maxWidth, rowWidth);
    totalPortHeights += MAX(inputSize.height, outputSize.height);
  }
  const CGSize size = CGSizeMake(maxWidth,
                                 totalPortHeights + kPatchComponentSpacingAbovePorts +
                                   kPatchComponentSpacingAbovePorts + [DEStyle patchBorderPadding] * 2);

  return CGSizeMake(size.width + self.portContainerWidthAdjustment, size.height);
}

- (CGFloat)availableExtraWidthAdjustment
{
  const CGFloat result = self.portContainerWidthAdjustment;
  if (result > 0) {
    return result + deGrid; // wireless icon plus some extra spacing
  }
  return [super availableExtraWidthAdjustment];
}

- (CGFloat)portContainerWidthAdjustment
{
  if ([self.patch isWirelessBroadcaster] || [self.patch isWirelessReceiver]) {
    return deColorEnabled() ? kWirelessBroadcasterImageSize : kWirelessBroadcasterImageSizeOld;
  }
  return 0;
}

- (CGSize)layerAreaSize
{
  BOOL shouldDisplayLayerPreview = NO;
  if ([self.patch isProducer]) {
    shouldDisplayLayerPreview = [self.patch firstInputPortOfTypeLayer] || self.patch.editorData.layerId;
  } else {
    shouldDisplayLayerPreview =
      [self.patch isLayerBinding] && ![self.patch isWirelessBroadcaster] && ![self.patch isWirelessReceiver];
  }

  return shouldDisplayLayerPreview ? [DEStyle previewSizeForContext:DEPreviewContextPatch] : CGSizeZero;
}

- (CGFloat)measurePreviewLayerAndBorder:(CGFloat)leftOffset layerAreaWidth:(CGFloat)layerAreaWidth
{
  _previewLayerFrame = {{leftOffset, 0}, CGSizeMake(layerAreaWidth, CGRectGetHeight(_backgroundLayer))};
  const BOOL isRightBorder = leftOffset == 0;
  const CGFloat borderWidth = [DEStyle patchPreviewLayerBorderWidth];
  CGFloat x;
  if (isRightBorder) {
    x = CGRectGetWidth(_previewLayerFrame) - borderWidth;
    _previewBorderTransform = CATransform3DMakeRotation(M_PI / 2, 0, 0, 1);
  } else {
    x = 0;
    _previewBorderTransform = CATransform3DMakeRotation(3 * M_PI / 2, 0, 0, 1);
  }
  _previewLayerBorderFrame = {{x, 0}, CGSizeMake(borderWidth, CGRectGetHeight(_previewLayerFrame))};
  return leftOffset + CGRectGetWidth(_previewLayerFrame);
}

- (NSString *)defaultPatchTitle
{
  NSString *title = self.patch.name;

  if ([self.patch isWirelessReceiver]) {
    title = NSLocalizedString(@"None", @"");

    // For global wireless receivers, use the name that is on the receiver
    if ([self.patch isGlobalWirelessReceiver]) {
      title = self.patch.name;
    } else if (DEWirelessReceiverOrigin *origin =
                 [self.layoutDelegate receiverOriginForReceiverPatch:self.patch.identifier]) {
      title = [origin getNameOfWirelessReceiverOrigin];
    }
  } else if ([self.patch isWirelessBroadcaster]) {
    if (![self.patch hasBeenRenamed] || !self.patch.name.length) {
      title = kWirelessBroadcasterPatchDefaultName;
    }
  } else if (NSString *layerName = [self.layoutDelegate layerNameForPatch:self.patch]) {
    title = layerName;
  }

  return title;
}

@end

NS_ASSUME_NONNULL_END
