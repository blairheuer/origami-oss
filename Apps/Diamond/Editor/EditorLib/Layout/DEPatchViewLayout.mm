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

#import "DEPatchViewLayout.h"

#import <DEReportObjC/DEReportObjC.h>
#import <DebugCore/DebugCore.h>
#import <EditorLib/DEGraphComponentLayoutQueries.h>
#import <EditorLib/DELayerResizeGestureRecognizer.h>
#import <EditorLib/DEPatchLayoutInformation.h>
#import <EditorLib/DEPatchViewLayout+Styling.h>
#import <EditorLib/DEPortViewLayout.h>
#import <EditorLib/DEPortViewLayout+Utils.h>
#import <EditorLib/DEStyle.h>
#import <Model/DECommonPatches.h>
#import <Model/DEPatchEditorData.h>
#import <Model/DEPatchModel.h>
#import <Model/DEPatchModel+Classifications.h>
#import <Model/DEPatchModel+Utils.h>
#import <Model/DEPortModel.h>
#import <Model/DETypeInfo.h>
#import <DiamondPreferences/DEPreferences.h>
#import <Utils/CGGeometry+DAdditions.h>
#import <diamond/text/DTTextBuilder.h>

#import "DELayout.h"

NS_ASSUME_NONNULL_BEGIN

static const CGFloat kMediaPatchDimension = 8 * deGrid - 1;

@interface DEPatchViewLayout ()
@property (nonatomic, readwrite, strong) DEPatchInstance *patch;
@property (nonatomic, readwrite, assign) NSRect frame;
@property (nonatomic, readwrite, assign) CGRect portContainerViewFrame;

@end

@implementation DEPatchViewLayout

- (instancetype)initWithPatch:(DEPatchInstance *)patch
                       origin:(NSPoint)origin
                         size:(CGSize)size
                        title:(nullable NSString *)title
                     subtitle:(nullable NSString *)subtitle
                     typeName:(nullable NSString *)typeName
                prototypeName:(nullable NSString *)prototypeName
               layoutDelegate:(nullable id<DEPatchViewLayoutDelegate>)delegate
{
  self = [super init];
  if (self) {
    _layoutDelegate = delegate;
    _size = size;

    _patch = patch;
    _typeName = typeName;
    _prototypeName = prototypeName;

    // Store the origin in the frame to start.
    _frame = (NSRect) {
      .origin = origin,
      .size = NSZeroSize,
    };

    [self _setAndMeasureDebugText:[self _determineDebugText]];
    [self _setAndMeasureTitle:[self _determineTitle:title]];
    [self _setAndMeasureSubtitle:[self _determineSubtitle:subtitle]];

    [self createPortLayouts];
    [self measureBoundaries];
    [self setPortLayoutExtraWidths];
    [self setPortLayoutOrigins];
  }
  return self;
}

- (void)measureBoundaries
{
  [self measureMediaBoundaries];
}

static void recordMinimumExtraWidth(DEPortViewLayout *port, std::unordered_map<NSUInteger, CGFloat> &minExtraWidthMap)
{
  // Skip if no extra width.
  if (diamond::math::FloatIsZero(port.extraWidth)) {
    return;
  }

  // Make sure that all ports with the same component count use the same extra width.
  // Note that this will group Vec2, Vec3, and Vec4 types (e.g. Size and Point).
  const NSUInteger componentCount = DEValueTypeNumberOfComponents(port.portModel.typeInfo.type);
  if (componentCount > 1) {
    // Record the minimum and store the count, so we can ignore if only one for this type.
    auto it = minExtraWidthMap.find(componentCount);
    if (it == minExtraWidthMap.end()) {
      minExtraWidthMap[componentCount] = port.extraWidth;
    } else {
      it->second = MIN(it->second, port.extraWidth);
    }
  }
}

static void applyMinimumExtraWidth(NSMutableArray<DEPortViewLayout *> *portLayouts,
                                   const std::unordered_map<NSUInteger, CGFloat> &minExtraWidthMap)
{
  // Update each port to use the minimum extra width if there is one.
  for (NSUInteger idx = 0; idx < portLayouts.count; ++idx) {
    DEPortViewLayout *const port = portLayouts[idx];

    // Skip if no extra width on this port.
    if (diamond::math::FloatIsZero(port.extraWidth)) {
      continue;
    }

    const NSUInteger componentCount = DEValueTypeNumberOfComponents(port.portModel.typeInfo.type);
    if (componentCount > 1) {
      const auto it = minExtraWidthMap.find(componentCount);
      if (it != minExtraWidthMap.end()) {
        portLayouts[idx] = [port withExtraWidth:it->second];
      }
    }
  }
}

- (void)setPortLayoutExtraWidths
{
  // Maps that track the minimum extra width by component count so we can make
  // sure that vector ports use the same extra width.
  std::unordered_map<NSUInteger, CGFloat> inputMinExtraWidthMap;
  std::unordered_map<NSUInteger, CGFloat> outputMinExtraWidthMap;

  NSMutableArray<DEPortViewLayout *> *inputPortLayouts = [self.inputPortLayouts mutableCopy];
  NSMutableArray<DEPortViewLayout *> *outputPortLayouts = [self.outputPortLayouts mutableCopy];

  // Inform the ports of the extra width available to each, if any.
  const CGFloat portMaxWidth = self.portContainerViewFrame.size.width;
  const NSUInteger maxCount = MAX(inputPortLayouts.count, outputPortLayouts.count);
  for (NSUInteger idx = 0; idx < maxCount; ++idx) {
    DEPortViewLayout *inputPort = idx < inputPortLayouts.count ? inputPortLayouts[idx] : nil;
    DEPortViewLayout *outputPort = idx < outputPortLayouts.count ? outputPortLayouts[idx] : nil;

    // Determine available extra width for this row of ports.
    const CGFloat extraWidth = MAX(0.,
                                   floor(
                                     // The extra width available is the full width of the patch minus:
                                     portMaxWidth
                                     // Minus the default width used by the input, if any.
                                     - inputPort.frame.size.width
                                     // Minus the default width used by the output, if any.
                                     - outputPort.frame.size.width
                                     // Minus the default spacing between inputs and outputs if both,
                                     // otherwise, minus any special adjustment for this patch layout.
                                     - (inputPort && outputPort ? [DEStyle spacingBetweenInputOutputPortViews]
                                                                : self.availableExtraWidthAdjustment)));

    if (extraWidth > 0.) {
      CGFloat inputPortExtraWidth = 0.;
      CGFloat outputPortExtraWidth = 0.;

      const BOOL inputPortCanUseExtraWidth = inputPort.canUseExtraWidth;
      const BOOL outputPortCanUseExtraWidth = outputPort.canUseExtraWidth;
      if (inputPortCanUseExtraWidth && !outputPortCanUseExtraWidth) {
        // Input port takes all of the extra width that it can.
        inputPortExtraWidth = extraWidth;
      } else if (outputPortCanUseExtraWidth && !inputPortCanUseExtraWidth) {
        // Output port takes all of the extra width that it can.
        outputPortExtraWidth = extraWidth;
      } else if (inputPortCanUseExtraWidth && outputPortCanUseExtraWidth) {
        // Input and output ports split the extra width.
        const CGFloat extraWidthEach = floor(extraWidth / 2);
        inputPortExtraWidth = extraWidthEach;
        outputPortExtraWidth = extraWidthEach;
      }

      // Update ports with extra widths.
      if (inputPortExtraWidth > 0.) {
        inputPort = [inputPort withExtraWidth:inputPortExtraWidth];
        inputPortLayouts[idx] = inputPort;
      }
      if (outputPortExtraWidth > 0.) {
        outputPort = [outputPort withExtraWidth:outputPortExtraWidth];
        outputPortLayouts[idx] = outputPort;
      }
    }

    // Record minimum extra widths.
    recordMinimumExtraWidth(inputPort, inputMinExtraWidthMap);
    recordMinimumExtraWidth(outputPort, outputMinExtraWidthMap);
  }

  // Apply minimum extra widths.
  applyMinimumExtraWidth(inputPortLayouts, inputMinExtraWidthMap);
  applyMinimumExtraWidth(outputPortLayouts, outputMinExtraWidthMap);

  _inputPortLayouts = [inputPortLayouts copy];
  _outputPortLayouts = [outputPortLayouts copy];
}

- (CGFloat)availableExtraWidthAdjustment
{
  // An extra magical amount to avoid inputs and outputs getting too close.
  return (2 * deGrid);
}

- (void)setPortLayoutOrigins
{
  CGFloat nextInputY = kPatchComponentSpacingAbovePorts;
  const CGFloat portContainerViewWidth = self.portContainerViewFrame.size.width;
  for (NSUInteger i = 0; i < MAX(self.inputPortLayouts.count, self.outputPortLayouts.count); ++i) {
    const auto inputPortLayout = (i < self.inputPortLayouts.count) ? self.inputPortLayouts[i] : nullptr;
    const auto outputPortLayout = (i < self.outputPortLayouts.count) ? self.outputPortLayouts[i] : nullptr;
    if (inputPortLayout) {
      [inputPortLayout setOrigin:{0, nextInputY}];
    }
    if (outputPortLayout) {
      [outputPortLayout setOrigin:{portContainerViewWidth - outputPortLayout.frame.size.width, nextInputY}];
    }

    const auto inputPortHeight = (inputPortLayout == nil) ? 0 : inputPortLayout.frame.size.height;
    const auto outputPortHeight = (outputPortLayout == nil) ? 0 : outputPortLayout.frame.size.height;
    nextInputY += MAX(inputPortHeight, outputPortHeight);
  }
}

#pragma mark - Debug Text

- (BOOL)includeDebugText
{
  return YES;
}

- (nullable NSString *)_determineDebugText
{
  if (self.includeDebugText && DEPreferences.showPatchAndPortIdentifiers) {
    return debug::stringIdentifier(_patch.identifier);
  }
  return nil;
}

- (void)_setAndMeasureDebugText:(nullable NSString *)debugText
{
  _debugText = debugText;
  if (_debugText.length) {
    _debugTextAttributed = [[NSAttributedString alloc] initWithString:_debugText
                                                           attributes:[DEPatchViewLayout debugTextAttributes]];
  } else {
    _debugTextAttributed = nil;
  }
}

#pragma mark - Title

- (NSString *)_determineTitle:(nullable NSString *)title
{
  if (title.length > 0) {
    return title;
  }

  title = self.defaultPatchTitle;
  if (_debugText.length) {
    title = [title stringByAppendingFormat:@" %@", _debugText];
  }

  return title;
}

- (void)_setAndMeasureTitle:(NSString *)title
{
  _title = title;

  NSDictionary<NSAttributedStringKey, id> *attributes = nil;
  if ([_patch isMediaPatch]) {
    attributes = [DEPatchViewLayout mediaAssetNameAttributes];
  } else if ([_patch isComment]) {
    attributes = [DEPatchViewLayout commentTextFieldAttributes];
  } else {
    attributes = [DEPatchViewLayout defaultTitleAttributes];
  }
  _titleAttributed = [[NSAttributedString alloc] initWithString:_title attributes:attributes];
}

- (NSString *)defaultPatchTitle
{
  // Title defaults to patch name
  NSString *title = _patch.name ?: @"";

  if ([_patch isMediaPatch]) {
    if ([_patch.prototype isEqualToString:DEPatchPrototypeKeyframes]) {
      title = [NSString stringWithFormat:@"%@.kf", _patch.name];
    } else if ([_patch.prototype isEqualToString:DEPatchPrototypeSound]) {
      title = _patch.name;
    } else {
      title = @"";
    }
  }
  return title;
}

#pragma mark - Subtitle

- (nullable NSString *)_determineSubtitle:(nullable NSString *)subtitle
{
  if (subtitle.length > 0) {
    return subtitle;
  }

  if (_prototypeName && [self.patch shouldShowSubtitleInPatch] && ![_prototypeName isEqualToString:self.patch.name]) {
    return _prototypeName;
  }

  return nil;
}

- (void)_setAndMeasureSubtitle:(nullable NSString *)subtitle
{
  _subtitle = subtitle;
  _subtitleAttributed = _subtitle
    ? [[NSAttributedString alloc] initWithString:_subtitle attributes:[DEPatchViewLayout defaultSubtitleAttributes]]
    : nil;
}

#pragma mark - Ports

- (void)createPortLayouts
{
  // Inputs
  NSArray<DEPortModel *> *visibleInputs =
    DEPreferences.showHiddenPatchesAndPorts ? self.patch.inputs : self.patch.visibleInputs;
  NSMutableArray<DEPortViewLayout *> *inputLayouts = [NSMutableArray new];
  for (DEPortModel *input in visibleInputs) {
    [inputLayouts addObject:[[DEPortViewLayout alloc] initWithPortModel:input
                                                                isInput:YES
                                                               location:DEPortValueLocationPatch
                                                             extraWidth:0.
                                                    overrideHiddenValue:NO]];
  }
  _inputPortLayouts = [inputLayouts copy];

  // Outputs
  NSArray<DEPortModel *> *visibleOutputs =
    DEPreferences.showHiddenPatchesAndPorts ? self.patch.outputs : self.patch.visibleOutputs;
  NSMutableArray<DEPortViewLayout *> *outputLayouts = [NSMutableArray new];
  for (DEPortModel *output in visibleOutputs) {
    [outputLayouts addObject:[[DEPortViewLayout alloc] initWithPortModel:output
                                                                 isInput:NO
                                                                location:DEPortValueLocationPatch
                                                              extraWidth:0.
                                                     overrideHiddenValue:NO]];
  }
  _outputPortLayouts = [outputLayouts copy];
}

#pragma mark - Media Patch Layout

- (BOOL)hasPreviewImage
{
  return [self.patch.prototype isEqualToString:DEPatchPrototypeImage] ||
    [self.patch.prototype isEqualToString:DEPatchPrototypeVideo] ||
    [self.patch.prototype isEqualToString:DEPatchPrototypeLottieAnimation] ||
    [self.patch.prototype isEqualToString:DEPatchPrototypeSound] ||
    [self.patch.prototype isEqualToString:DEPatchPrototypeModel3D];
}

- (CGRect)assetNameViewFrame
{
  if ([self hasPreviewImage]) {
    return CGRectZero;
  } else {
    const CGSize strSize = self.titleAttributed.size;
    const CGFloat assetNameYStart = kMediaPatchDimension / 2 - ceil(strSize.height / 2);
    return CGRectMake(
      2, assetNameYStart, ceil(strSize.width) + [DEStyle spacingBetweenAssetNameAndPortDot], ceil(strSize.height));
  }
}

- (CGRect)mediaBackgroundLayerFrame
{
  return CGRectInset({CGPointZero, self.frame.size}, [DEStyle patchBorderPadding], [DEStyle patchBorderPadding]);
}

- (CGRect)mediaImagePreviewFrame
{
  if ([self hasPreviewImage]) {
    const CGRect rect = CGRectInset(
      CGRectMake([DEStyle mediaPatchPreviewInsetOffset], 0, CGRectGetHeight(_frame), CGRectGetHeight(_frame)),
      [DEStyle mediaPatchPreviewInset],
      [DEStyle mediaPatchPreviewInset]);
    return CGRectMake(rect.origin.x, rect.origin.y - 5, rect.size.width, rect.size.height);
  } else {
    return CGRectZero;
  }
}

- (CGRect)mediaTypeIconFrameWithSize:(CGSize)size
{
  return {CGPointMake(CGRectGetWidth(_frame) - [DEStyle spacingBetweenPortDotAndEdge],
                      CGRectGetHeight(_frame) - [DEStyle spacingBetweenPortDotAndEdge]),
          size};
}

- (CGRect)mediaAssetFileNameViewFrame
{
  return {CGPointMake(0, CGRectGetHeight(_frame) - [DEStyle mediaAssetFileNameVerticalInset]),
          CGSizeMake(CGRectGetWidth(_frame) - [DEStyle mediaAssetFileNameHorizontalInset],
                     [DEStyle mediaAssetFileNameHeight])};
}

- (void)measureMediaBoundaries
{
  CGFloat width;
  DEPortViewLayout *firstOutputPortLayout = _outputPortLayouts.firstObject;

  DEReportMustFixIfNil(
    firstOutputPortLayout,
    @"There should be an output port when it hits here. If this happens, need to debug why. (patch:%@)",
    self.patch);

  CGRect outputPortFrame = firstOutputPortLayout ? firstOutputPortLayout.frame : CGRectZero;

  if ([self hasPreviewImage]) {
    width = kMediaPatchDimension + [DEStyle spacingBetweenMediaAndPortDot] + CGRectGetWidth(outputPortFrame);
  } else {
    width = CGRectGetWidth([self assetNameViewFrame]) + [DEStyle spacingBetweenAssetNameAndPortDot] +
      CGRectGetWidth(outputPortFrame);
  }
  const CGSize size = CGSizeMake(width, kMediaPatchDimension);
  const CGSize roundedSize = roundSizeToGrid(size, DEGraphGrid);
  _frame = {_frame.origin, roundedSize};

  _portContainerViewFrame = {
    CGPointMake(CGRectGetWidth(_frame) - CGRectGetWidth(outputPortFrame), [DEStyle verticalPaddingForMediaPortDot]),
    outputPortFrame.size};
}

- (nullable DEPortViewLayout *)portLayoutForModel:(DEPortModel *)model
{
  for (DEPortViewLayout *layout in _inputPortLayouts) {
    if (layout.portModel.identifier == model.identifier) {
      return layout;
    }
  }
  for (DEPortViewLayout *layout in _outputPortLayouts) {
    if (layout.portModel.identifier == model.identifier) {
      return layout;
    }
  }
  return nil;
}

- (CGPoint)positionInGraph
{
  return self.patch.editorData.position;
}

// convenience method for enumerating both input and output port layouts
- (void)enumeratePortLayouts:(void (^)(DEPortViewLayout *))block
{
  for (DEPortViewLayout *layout in _inputPortLayouts) {
    block(layout);
  }
  for (DEPortViewLayout *layout in _outputPortLayouts) {
    block(layout);
  }
}

- (CGPoint)originForPortLayoutInParent:(DEPortViewLayout *)layout
{
  return (layout.frame.origin + self.frame.origin) + self.portContainerViewFrame.origin;
}

- (DEPatchLayoutInformation *)patchLayoutInformation
{
  // should be called on main thread
  DEReportMustFixIfNotMainThread();
  NSMutableArray<DEPortModel *> *inputs = [NSMutableArray new];
  NSMutableArray<DEPortModel *> *outputs = [NSMutableArray new];

  [self enumeratePortLayouts:^(DEPortViewLayout *_Nonnull layout) {
    if (layout.isInput) {
      [inputs addObject:layout.portModel];
    } else {
      [outputs addObject:layout.portModel];
    }
  }];

  // convert size to grid size since position is also in grid units
  CGSize size = self.frame.size;
  size.width = size.width / DEGraphGrid.width;
  size.height = size.height / DEGraphGrid.height;

  return [[DEPatchLayoutInformation alloc] initWithPosition:self.patch.editorData.position
                                                       size:size
                                                     inputs:[inputs copy]
                                                    outputs:[outputs copy]];
}

- (instancetype)layoutWithPrototypeName:(nullable NSString *)prototypeName
{
  if (_prototypeName == prototypeName || [_prototypeName isEqual:prototypeName]) {
    return self;
  }
  return [[[self class] alloc] initWithPatch:self.patch
                                      origin:self.frame.origin
                                        size:self.size
                                       title:self.title
                                    subtitle:self.subtitle
                                    typeName:self.typeName
                               prototypeName:prototypeName
                              layoutDelegate:self.layoutDelegate];
}

- (instancetype)layoutWithOrigin:(NSPoint)origin
{
  if (CGPointEqualToPoint(origin, self.frame.origin)) {
    return self;
  }

  DEPatchViewLayout *result = [[[self class] alloc] initWithPatch:self.patch
                                                           origin:origin
                                                             size:self.size
                                                            title:self.title
                                                         subtitle:self.subtitle
                                                         typeName:self.typeName
                                                    prototypeName:self.prototypeName
                                                   layoutDelegate:self.layoutDelegate];

  return result;
}

- (instancetype)layoutWithTitle:(NSString *)title
{
  if (title == _title || [_title isEqual:title]) {
    return self;
  }

  DEPatchViewLayout *result = [[[self class] alloc] initWithPatch:self.patch
                                                           origin:self.frame.origin
                                                             size:self.size
                                                            title:title
                                                         subtitle:self.subtitle
                                                         typeName:self.typeName
                                                    prototypeName:self.prototypeName
                                                   layoutDelegate:self.layoutDelegate];

  return result;
}

- (instancetype)layoutWithSubtitle:(NSString *)subtitle
{
  if (subtitle == _subtitle || [_subtitle isEqual:subtitle]) {
    return self;
  }

  DEPatchViewLayout *result = [[[self class] alloc] initWithPatch:self.patch
                                                           origin:self.frame.origin
                                                             size:self.size
                                                            title:self.title
                                                         subtitle:subtitle
                                                         typeName:self.typeName
                                                    prototypeName:self.prototypeName
                                                   layoutDelegate:self.layoutDelegate];
  return result;
}

- (instancetype)layoutWithTypeName:(nullable NSString *)typeName
{
  if (typeName == _typeName || [_typeName isEqual:typeName]) {
    return self;
  }

  DEPatchViewLayout *result = [[[self class] alloc] initWithPatch:self.patch
                                                           origin:self.frame.origin
                                                             size:self.size
                                                            title:self.title
                                                         subtitle:self.subtitle
                                                         typeName:typeName
                                                    prototypeName:self.prototypeName
                                                   layoutDelegate:self.layoutDelegate];
  return result;
}

@end

NS_ASSUME_NONNULL_END
