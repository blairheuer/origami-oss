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

#import "DESemaphoreLayerWriter.h"
#import "DESemaphoreLayerWriter+Private.h"

#import <DEDevice/DEDeviceInfo.h>
#import <DEReportObjC/DEReportObjC.h>
#import <EditorLib/DERendererInspector+Utils.h>
#import <EditorLib/DESemaphoreConstants.h>
#import <EditorLib/DESemaphoreEnums.h>
#import <EditorLib/DESemaphoreWriterState.h>
#import <EditorModel/DESemaphoreWriterPatchSelection+Utils.h>
#import <EditorRemodel/DESemaphoreWriterPatchSelection.h>
#import <Model/DECommonPorts.h>
#import <Model/DEPatchModel.h>
#import <Model/DEPatchModel+Search.h>
#import <Model/DEPortEditorData.h>
#import <Model/DEPortModel.h>
#import <Model/DEPortModelArraySearch.h>
#import <Model/DETypeInfo.h>
#import <Model/DETypeInfo+Classifications.h>
#import <Model/DEValue.h>
#import <Renderer/DRConversions.h>
#import <Renderer/DREditingLayerInfo.h>
#import <Utils/NSArray+DAdditions.h>
#import <Utils/NSMutableDictionary+DAdditions.h>
#import <diamond/utils/math.h>

using diamond::engine::Float;
using diamond::engine::FloatVec2;
using diamond::engine::FloatVec3;
using diamond::engine::FloatVec4;

@implementation DESemaphoreLayerWriter {
  DREditingLayerInfo *_rendererInfo;

  BOOL _frameOriginComputed;
  CGPoint _frameOrigin;
  BOOL _frameSizeComputed;
  CGSize _frameSize;

  RenderLayerHierarchy _hierarchy;
}

+ (NSArray<NSString *> *)supportedPrototypes
{
  DEReportMustFix(@"Must implement supportedPrototypes in layer writer child classes.");
  return @[];
}

- (instancetype)initWithState:(DESemaphoreWriterState *)state
         targetPatchSelection:(DESemaphoreWriterPatchSelection *)targetPatchSelection
         sourcePatchSelection:(DESemaphoreWriterPatchSelection *)sourcePatchSelection
                  renderLayer:(const RenderLayer &)renderLayer
                    hierarchy:(const RenderLayerHierarchy &)hierarchy
{
  self = [super init];
  if (!self) {
    return nil;
  }

  _state = state;

  _targetPatchSelection = targetPatchSelection;
  _sourcePatchSelection = sourcePatchSelection ?: targetPatchSelection;
  _renderLayer = renderLayer;
  _hierarchy = hierarchy;

  _screenScale = _state.device.screenScale;
  _scaleFactor = (CGVector) {
    .dx = state.inheritedScale.dx * _renderLayer.scale.x * _screenScale,
    .dy = state.inheritedScale.dy * _renderLayer.scale.y * _screenScale,
  };
  // NOTE: For some things like corner radius and borders, it is not clear
  // how to apply different scale factors, so we just apply the maximum.
  _maxScaleFactor = MAX(_scaleFactor.dx, _scaleFactor.dy);

  return self;
}

- (const RenderLayerHierarchy *)hierarchy
{
  return &_hierarchy;
}

- (NSDictionary *)semaphore
{
  NSMutableDictionary *result = [NSMutableDictionary new];

  // Calls all the property generators and adds them to our semaphore result.

  void (^addAttributes)(NSDictionary *) = ^void(NSDictionary *attributes) {
    [result deepAddEntriesFromDictionary:attributes];
  };

  addAttributes(self.baseAttributes);
  addAttributes(self.typeAttribute);
  addAttributes(self.nameAttribute);
  addAttributes(self.frameAttribute);
  addAttributes(self.fillAttribute);
  addAttributes(self.cornerRadiusAttribute);
  addAttributes(self.cornerRadiiAttribute);
  addAttributes(self.opacityAttribute);
  addAttributes(self.borderAttribute);
  addAttributes(self.shadowAttribute);
  addAttributes(self.maskAttributes);
  addAttributes(self.layoutAttributes);
  addAttributes(self.customAttributes);

  return result;
}

- (BOOL)shouldIncludeSemaphore
{
  return !diamond::math::FloatsEqualWithTolerance(_renderLayer.scale.x, 0.0, 0.01) &&
    !diamond::math::FloatsEqualWithTolerance(_renderLayer.scale.y, 0.0, 0.01) &&
    !diamond::math::FloatsEqualWithTolerance(_renderLayer.opacity, 0.0, 0.01);
}

- (BOOL)canContainSublayers
{
  return NO;
}

- (const std::vector<RenderLayerHierarchy> &)sublayers
{
  return self.hierarchy->sublayers;
}

- (const std::vector<RenderLayerHierarchy> &)maskedLayers
{
  return self.hierarchy->maskedLayers;
}

- (CGSize)layerComputedSize
{
  return self.frameSize;
}

- (CGVector)layerSpecifiedScale
{
  return {_renderLayer.scale.x, _renderLayer.scale.y};
}

- (DREditingLayerInfo *)rendererInfo
{
  if (_rendererInfo == nil) {
    _rendererInfo =
      [self.state.rendererInspector layerInfoForEditingForLayerPatch:self.renderLayer.layerPath.legacyPatchID()
                                                           loopIndex:self.renderLayer.layerPath.legacyLoopIndex()];
  }
  return _rendererInfo;
}

- (DEValue *)_valueForPortWithTag:(PortTag)portTag
                     inInputPorts:(NSArray<DEPortModel *> *)inputPorts
                   andOutputPorts:(NSArray<DEPortModel *> *)outputPorts
{
  DEPortModel *port = [DEPortModelArraySearch findPortByTag:portTag inPorts:inputPorts];
  if (!port) {
    port = [DEPortModelArraySearch findPortByTag:portTag inPorts:outputPorts];
  }

  if (!port) {
    return nil;
  }

  return _state.portValues[@(port.identifier)] ?: port.defaultValue;
}

- (DEValue *)valueForPortWithTag:(PortTag)portTag onPatchSelection:(DESemaphoreWriterPatchSelection *)patchSelection
{
  return [self _valueForPortWithTag:portTag inInputPorts:patchSelection.inputs andOutputPorts:patchSelection.outputs];
}

- (DEValue *)valueForPortWithTag:(PortTag)portTag
{
  return [self valueForPortWithTag:portTag onPatchSelection:self.targetPatchSelection];
}

#pragma mark - Base

- (NSDictionary<NSString *, id> *)baseAttributes
{
  // Attributes that should apply to all layers
  return @{
    kDESemaphoreKeyMetadata : @ {
      kDESemaphoreKeyIdentifier : self.semaphoreLayerIdentifier,
    },
  };
}

- (NSString *)semaphoreLayerIdentifier
{
  // Scope the identifier to the canvas state so that layers that exist in multiple states
  // will have unique identifiers. Also include loop index for uniqueness.
  return [NSString stringWithFormat:@"%llu-%llu-%lu",
                                    self.state.canvasState.stateID,
                                    self.targetPatchSelection.identifier,
                                    self.renderLayer.layerPath.legacyLoopIndex()];
}

#pragma mark - Type

- (NSString *)semaphoreLayerType
{
  DEReportMustFix(@"Must be implemented in child classes.");
  return nil;
}

- (NSDictionary *)typeAttribute
{
  return @{
    kDESemaphoreKeyType : self.semaphoreLayerType,
  };
}

#pragma mark - Name

- (NSString *)semaphoreLayerName
{
  return self.sourcePatchSelection.name ?: @"";
}

- (NSDictionary *)nameAttribute
{
  return @{
    kDESemaphoreKeyName : self.semaphoreLayerName,
  };
}

#pragma mark - Frame

- (NSDictionary *)frameAttribute
{
  return @{
    kDESemaphoreKeyFrame : self.semaphoreFrame,
  };
}

- (CGPoint)frameOrigin
{
  if (!_frameOriginComputed) {
    const CGPoint rawOrigin = self.rendererInfo.boundingRectInRoot.origin;
    const CGPoint parentOrigin = self.rendererInfo.parentBoundingRectInRoot.origin;
    const CGFloat screenScale = self.screenScale;

    // Subtract the parent origin to get relative position and then adjust for screen scale.
    _frameOrigin = (CGPoint) {
      .x = (rawOrigin.x - parentOrigin.x) * screenScale,
      .y = (rawOrigin.y - parentOrigin.y) * screenScale,
    };

    _frameOriginComputed = YES;
  }

  return _frameOrigin;
}

- (CGSize)frameSize
{
  if (!_frameSizeComputed) {
    const CGSize rawSize = self.rendererInfo.boundingRectInRoot.size;
    const CGFloat screenScale = self.screenScale;

    // Adjust for the screen scale.
    _frameSize = (CGSize) {
      .width = rawSize.width * screenScale,
      .height = rawSize.height * screenScale,
    };

    _frameSizeComputed = YES;
  }
  return _frameSize;
}

- (NSDictionary *)semaphoreFrame
{
  CGPoint origin = self.frameOrigin;
  CGSize size = self.frameSize;

  return @{
    kDESemaphoreKeyPointX : @(origin.x),
    kDESemaphoreKeyPointY : @(origin.y),
    kDESemaphoreKeySizeWidth : @(size.width),
    kDESemaphoreKeySizeHeight : @(size.height),
  };
}

#pragma mark - Fill

- (NSDictionary *)fillAttribute
{
  NSDictionary *fill = self.semaphoreFill;
  if (!fill.count) {
    return nil;
  }

  return @{
    kDESemaphoreKeyFill : self.semaphoreFill,
  };
}

- (NSDictionary *)semaphoreFill
{
  if (!_renderLayer.backgroundColor.getFirstColor().alpha()) {
    return nil;
  }
  return @{
    kDESemaphoreKeyFillType : kDESemaphoreFillTypeColor,
    kDESemaphoreKeyColor : deSemaphoreWriterColor(_renderLayer.backgroundColor.getFirstColor()),
  };
}

#pragma mark - Corner Radius

// We still use this cornerRadiusAttribute as a fallback option for backwards compatibility
- (NSDictionary<NSString *, NSNumber *> *)cornerRadiusAttribute
{
  NSNumber *cornerRadius = self.semaphoreCornerRadius;
  if ([cornerRadius floatValue] == 0.0) {
    return nil;
  }
  return @{
    kDESemaphoreKeyCornerRadius : cornerRadius,
  };
}

- (NSNumber *)semaphoreCornerRadius
{
  return @(_renderLayer.radius() * self.maxScaleFactor);
}

- (NSDictionary<NSString *, NSArray<NSNumber *> *> *)cornerRadiiAttribute
{
  if (_renderLayer.radius() < 0.0) {
    return nil;
  }

  return @{
    kDESemaphoreKeyCornerRadii : self.semaphoreCornerRadii,
  };
}

- (NSArray<NSNumber *> *)semaphoreCornerRadii
{
  // In Origami we store the corner radius as: TL, TR, BL, BR
  // But CSS and Sketch have them as TL, TR, BR, BL
  // That's why we swith the components here in the semaphore writer. (w, z)
  FloatVec4 cornerRadii = _renderLayer.cornerRadius;
  return @[
    @(cornerRadii.x * self.maxScaleFactor),
    @(cornerRadii.y * self.maxScaleFactor),
    @(cornerRadii.w * self.maxScaleFactor),
    @(cornerRadii.z * self.maxScaleFactor)
  ];
}

#pragma mark - Opacity

- (NSDictionary *)opacityAttribute
{
  NSNumber *opacity = self.semaphoreOpacity;
  if ([opacity floatValue] == 1.0) {
    return nil;
  }

  return @{
    kDESemaphoreKeyOpacity : opacity,
  };
}

- (NSNumber *)semaphoreOpacity
{
  return @(_renderLayer.opacity);
}

#pragma mark - Border

- (NSDictionary *)borderAttribute
{
  NSDictionary *border = self.semaphoreBorder;
  if (!border.count) {
    return nil;
  }

  return @{
    kDESemaphoreKeyBorder : self.semaphoreBorder,
  };
}

- (NSDictionary *)semaphoreBorder
{
  const auto &stroke = _renderLayer.stroke;
  if (!stroke.has_value()) {
    return nil;
  }

  // TODO(blair): Border start/end are ignored as there are no equivalents in semaphore.

  NSString *borderPosition;
  switch (stroke->borderPosition) {
    case diamond::engine::BorderPosition::Inside:
      borderPosition = kDESemaphoreBorderPositionInside;
      break;
    case diamond::engine::BorderPosition::Center:
      borderPosition = kDESemaphoreBorderPositionCenter;
      break;
    case diamond::engine::BorderPosition::Outside:
      borderPosition = kDESemaphoreBorderPositionOutside;
      break;
    default:
      DE_SWITCH_UNEXPECTED_VALUE_REPORT(diamond::engine::BorderPosition, stroke->borderPosition);
      break;
  }

  return @{
    kDESemaphoreKeyBorderType : kDESemaphoreBorderTypeColor,
    kDESemaphoreKeyBorderThickness : @(stroke->strokeWidth * self.maxScaleFactor),
    kDESemaphoreKeyBorderPosition : borderPosition,
    kDESemaphoreKeyColor : deSemaphoreWriterColor(stroke->strokeColor.getFirstColor()),
  };
}

#pragma mark - Shadows

- (NSDictionary *)shadowAttribute
{
  NSDictionary *shadow = self.semaphoreShadow;
  if (!shadow.count) {
    return nil;
  }

  return @{
    kDESemaphoreKeyShadows : @[
      shadow,
    ]
  };
}

- (NSDictionary *)semaphoreShadow
{
  const auto &shadow = self.renderLayer.shadow;
  if (!shadow.has_value()) {
    return nil;
  }

  const FloatVec2 scaledOffset = {
    .x = shadow->offset.x * self.scaleFactor.dx,
    .y = shadow->offset.y * self.scaleFactor.dy,
  };

  // Apply opacity to the shadow color because semaphore doesn't have opacity.
  FloatVec4 color = shadow->color.getFirstColor();
  if (shadow->opacity) {
    color.w *= shadow->opacity;
  }

  return @{
    kDESemaphoreKeyShadowOffset : deSemaphoreWriterPoint(scaledOffset),
    kDESemaphoreKeyShadowColor : deSemaphoreWriterColor(color),
    kDESemaphoreKeyShadowBlur : @(shadow->radius * self.maxScaleFactor),
  };
}

#pragma mark - Mask

- (NSDictionary *)maskAttributes
{
  // Bail if this layer has no masked layers.
  if (self.maskedLayers.empty()) {
    return nil;
  }

  // If we didn't bail, then this is layer is a mask.
  return @{
    @"mask" : @YES,
  };
}

#pragma mark - Layout

- (NSDictionary *)layoutAttributes
{
  NSMutableDictionary *result = [NSMutableDictionary new];

  NSDictionary *layout = self.semaphoreLayout;
  if (layout.count) {
    result[kDESemaphoreKeyLayout] = layout;
  }

  NSDictionary *metadata = self.semaphoreLayoutMetadata;
  if (metadata.count) {
    result[kDESemaphoreKeyMetadata] = @{kDESemaphoreKeyLayout : metadata};
  }

  if (!result.count) {
    result = nil;
  }

  return result;
}

- (BOOL)layoutEnabled
{
  return [[self valueForPortWithTag:DELayerPortTag::FlexLayoutEnabled] boolValue];
}

- (diamond::engine::SpacingVec2)layoutSpacing
{
  diamond::engine::SpacingVec2 spacing = [[self valueForPortWithTag:DELayerPortTag::FlexSpacing] spacingVec2Value];
  spacing.x.value *= self.scaleFactor.dx;
  spacing.y.value *= self.scaleFactor.dy;
  return spacing;
}

- (FloatVec4)layoutPadding
{
  DEFloatVec4 paddingRaw = [[self valueForPortWithTag:DELayerPortTag::FlexPadding] floatVec4Value];
  FloatVec4 padding = (FloatVec4) {
    .x = paddingRaw.x * self.scaleFactor.dy, // Top
    .y = paddingRaw.y * self.scaleFactor.dx, // Right
    .z = paddingRaw.z * self.scaleFactor.dy, // Bottom
    .w = paddingRaw.w * self.scaleFactor.dx, // Left
  };
  return padding;
}

- (FloatVec4)layoutMargin
{
  DEFloatVec4 marginRaw = [[self valueForPortWithTag:DELayerPortTag::FlexMargin] floatVec4Value];
  FloatVec4 margin = (FloatVec4) {
    .x = marginRaw.x * self.scaleFactor.dy, // Top
    .y = marginRaw.y * self.scaleFactor.dx, // Right
    .z = marginRaw.z * self.scaleFactor.dy, // Bottom
    .w = marginRaw.w * self.scaleFactor.dx, // Left
  };
  return margin;
}

- (NSDictionary *)semaphoreLayout
{
  NSMutableDictionary<NSString *, id> *result = [NSMutableDictionary new];

  // LAYOUT CONTAINER ATTRIBUTES
  BOOL layoutEnabled = [self layoutEnabled];
  if (layoutEnabled) {
    // Enabled
    result[kDESemaphoreKeyLayoutEnabled] = @YES;

    // Wrap (if Grid is selected)
    BOOL wrap =
      (FlexDirection)[[self valueForPortWithTag:DELayerPortTag::FlexDirection] integerValue] == FlexDirection::GRID;
    result[kDESemaphoreKeyLayoutWrap] = deSemaphoreLayoutWrapWrite(wrap);

    // Direction
    // TODO! What about REVERSE?!
    FlexDirection direction = (FlexDirection)[[self valueForPortWithTag:DELayerPortTag::FlexDirection] integerValue];
    if (direction != FlexDirection::COLUMN) {
      result[kDESemaphoreKeyLayoutDirection] = deSemaphoreLayoutDirectionWrite(direction);
    }

    DEFloatVec2 alignment = [[self valueForPortWithTag:DELayerPortTag::FlexAlignItems] floatVec2Value];
    result[kDESemaphoreKeyLayoutAlignItems] = deSemaphoreLayoutAlignItemsWrite(alignment.y);
    result[kDESemaphoreKeyLayoutJustifyContent] = deSemaphoreLayoutJustifyContentWrite(alignment.x);
  }

  // LAYOUT CHILD ATTRIBUTES
  BOOL inLayout = _state.inLayout;
  if (inLayout) {
    // AlignSelf
    FlexAlignSelf alignSelf = (FlexAlignSelf)[[self valueForPortWithTag:DELayerPortTag::FlexAlignSelf] integerValue];
    if (alignSelf != FlexAlignSelf::AUTO) {
      result[kDESemaphoreKeyLayoutAlignSelf] = deSemaphoreLayoutAlignSelfWrite(alignSelf);
    }

    // Margin
    FloatVec4 margin = [self layoutMargin];

    NSDictionary *parentMetadata = _state.parentSemaphore[kDESemaphoreKeyMetadata];
    diamond::engine::FloatVec2 spacing = [self layoutSpacing].asFloatVec2();
    diamond::engine::FloatVec2 spacingAdjustment = (diamond::engine::FloatVec2) {
      .x = [(NSNumber *)parentMetadata[kDESemaphoreKeyLayoutMetadataSpacingX] floatValue] - spacing.x,
      .y = [(NSNumber *)parentMetadata[kDESemaphoreKeyLayoutMetadataSpacingY] floatValue] - spacing.y,
    };

    if (margin.x) { // Top
      result[kDESemaphoreKeyLayoutMarginTop] = @(margin.x);
    }
    if (margin.y + spacingAdjustment.x) { // Right
      result[kDESemaphoreKeyLayoutMarginRight] = @(margin.y + spacingAdjustment.x);
    }
    if (margin.z + spacingAdjustment.y) { // Bottom
      result[kDESemaphoreKeyLayoutMarginBottom] = @(margin.z + spacingAdjustment.y);
    }
    if (margin.w) {
      result[kDESemaphoreKeyLayoutMarginLeft] = @(margin.w);
    }

    // Padding
    FloatVec4 padding = [self layoutPadding];
    if (padding.x) { // Top
      result[kDESemaphoreKeyLayoutPaddingTop] = @(padding.x);
    }
    if (padding.y) { // Right
      result[kDESemaphoreKeyLayoutPaddingRight] = @(padding.y);
    }
    if (padding.z) { // Bottom
      result[kDESemaphoreKeyLayoutPaddingBottom] = @(padding.z);
    }
    if (padding.w) {
      result[kDESemaphoreKeyLayoutPaddingLeft] = @(padding.w);
    }

    // Absolute Position
    BOOL absolutePosition = [[self valueForPortWithTag:DELayerPortTag::PositionType] boolValue];
    if (absolutePosition) {
      result[kDESemaphoreKeyLayoutPosition] = deSemaphoreLayoutPositionWrite(absolutePosition);
    }
  }

  // COMMON ATTRIBUTES
  if (layoutEnabled || inLayout) {
    // Size
    CGSize computedSize = self.frameSize;
    if (computedSize.width != 0) {
      result[kDESemaphoreKeySizeWidth] = @(computedSize.width);
    }
    if (computedSize.height != 0) {
      result[kDESemaphoreKeySizeHeight] = @(computedSize.height);
    }
  }

  return result;
}

- (NSDictionary *)semaphoreLayoutMetadata
{
  NSMutableDictionary<NSString *, id> *result = [NSMutableDictionary new];

  // LAYOUT CONTAINER ATTRIBUTES
  BOOL layoutEnabled = [self layoutEnabled];
  if (layoutEnabled) {
    // Enabled
    result[@"IsEnabled"] = @YES; // NOTE: Sketch expects a capital I here.

    // Direction
    // TODO! What about REVERSE?!
    FlexDirection direction = (FlexDirection)[[self valueForPortWithTag:DELayerPortTag::FlexDirection] integerValue];
    if (direction != FlexDirection::COLUMN) {
      result[kDESemaphoreKeyLayoutMetadataDirection] = deSemaphoreLayoutDirectionWrite(direction);
    }

    // Spacing
    diamond::engine::SpacingVec2 spacing = [self layoutSpacing];

    if (spacing.x.type == diamond::engine::SpacingType::FIXED) {
      result[kDESemaphoreKeyLayoutMetadataSpacingX] = @(spacing.x.value);
    } else {
      // LayoutKit only supports space between so for now we downcast space evenly to also be between
      result[kDESemaphoreKeyLayoutMetadataSpacingBetweenX] = @YES;
    }
    if (spacing.y.type == diamond::engine::SpacingType::FIXED) {
      result[kDESemaphoreKeyLayoutMetadataSpacingY] = @(spacing.y.value);
    } else {
      // LayoutKit only supports space between so for now we downcast space evenly to also be between
      result[kDESemaphoreKeyLayoutMetadataSpacingBetweenY] = @YES;
    }

    // Padding
    result[kDESemaphoreKeyLayoutMetadataPadding] = deSemaphoreWriteBox([self layoutPadding]);
  }

  // LAYOUT CHILD ATTRIBUTES
  BOOL inLayout = _state.inLayout;
  if (inLayout) {
    // Margin
    result[kDESemaphoreKeyLayoutMetadataMargin] = deSemaphoreWriteBox([self layoutMargin]);
  }

  // COMMON ATTRIBUTES
  if (layoutEnabled || inLayout) {
    // Read the Dimension to determine how to set our sizing
    using namespace diamond::engine;
    DimensionVec2 dimension = [[self valueForPortWithTag:DELayerPortTag::Size] dimensionVec2Value];

    // Helper Fn to write the correct value to the layout data
    void (^setValueForDimension)(const Dimension &, NSString *, CGFloat) =
      ^(const Dimension &d, NSString *key, CGFloat computedSize) {
        id semValue = kDESemaphoreLayoutSizeFixed;

        // Check for auto and grow
        if (d.type == DimensionType::GROW) {
          semValue = kDESemaphoreLayoutSizeGrow;
        } else if (d.type == DimensionType::AUTO) {
          semValue = kDESemaphoreLayoutSizeAuto;
        }

        // Write the result
        result[key] = semValue;
      };

    // Size
    setValueForDimension(dimension.x, kDESemaphoreKeySizeWidth, self.frameSize.width);
    setValueForDimension(dimension.y, kDESemaphoreKeySizeHeight, self.frameSize.height);
  }

  return result;
}

@end

#pragma mark - Helpers

NSDictionary<NSString *, NSNumber *> *deSemaphoreWriterColor(diamond::engine::FloatVec4 vector)
{
  return @{
    kDESemaphoreKeyColorR : @(vector.x),
    kDESemaphoreKeyColorG : @(vector.y),
    kDESemaphoreKeyColorB : @(vector.z),
    kDESemaphoreKeyColorA : @(vector.w),
  };
}

NSString *deSemaphoreWriteString(std::string str)
{
  return [NSString stringWithUTF8String:str.c_str()];
}

NSDictionary<NSString *, NSNumber *> *deSemaphoreWriterPoint(diamond::engine::FloatVec2 vector)
{
  return @{
    kDESemaphoreKeyPointX : @(vector.x),
    kDESemaphoreKeyPointY : @(vector.y),
  };
}

NSArray<NSNumber *> *deSemaphoreWriteBox(diamond::engine::FloatVec4 vector)
{
  if (vector.x == vector.y && vector.x == vector.z && vector.x == vector.w) {
    if (vector.x == 0) {
      return @[];
    } else {
      return @[
        @(vector.x), // Top/Right/Bottom/Left
      ];
    }
  } else if (vector.x == vector.z && vector.y == vector.w) {
    return @[
      @(vector.x), // Top/Bottom
      @(vector.y), // Right/Left
    ];
  } else if (vector.y == vector.w) {
    return @[
      @(vector.x), // Top
      @(vector.y), // Right/Left
      @(vector.z), // Bottom
    ];
  } else {
    return @[
      @(vector.x), // Top
      @(vector.y), // Right
      @(vector.z), // Bottom
      @(vector.w), // Left
    ];
  }
}
