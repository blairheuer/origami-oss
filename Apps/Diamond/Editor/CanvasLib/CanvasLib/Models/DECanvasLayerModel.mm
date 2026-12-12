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

#import "DECanvasLayerModel.h"

#import <EditorModel/DEModel.h>
#import <EditorUtils/DECanvasProperty.h>
#import <Log/DLog.h>
#import <Model/DECommonPatches.h>
#import <Model/DECommonPorts.h>
#import <Model/DEPortBindingModel.h>
#import <Model/DEPortBindingsState.h>
#import <Model/DETypeInfo.h>
#import <Utils/DDefines.h>
#import <Utils/NSArray+DAdditions.h>

@implementation DECanvasLayerModel {
  NSArray<DECanvasProperty *> *_textProperties;
  DEPatchInstance *_patch;
  DEPortBindingsState *_bindingsState;
}

NS_INLINE BOOL portNameMatches(NSString *name, const std::set<NSString *> matches)
{
  // Standardize by lowercasing and triming any whitespace/newlines from start/end of string
  NSString *standardizedName =
    [name.lowercaseString stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
  return (matches.find(standardizedName) != matches.end());
}

NS_INLINE BOOL portNameContains(NSString *name, NSString *needle)
{
  // The old behavior used to compare 1:1 so don't sanitize here. We are looking for things like
  // 'X' or 'W' - they should be capitalized to match
  return [name rangeOfString:needle].location != NSNotFound;
}

NS_INLINE BOOL portNameIsPossiblyXAxis(NSString *name)
{
  return portNameContains(name, @"X") || portNameMatches(name, {@"x", @"position x"});
}

NS_INLINE BOOL portNameIsPossiblyYAxis(NSString *name)
{
  return portNameContains(name, @"Y") || portNameMatches(name, {@"y", @"position y"});
}

NS_INLINE BOOL portNameIsPossiblyWidth(NSString *name)
{
  return portNameContains(name, @"W") || portNameMatches(name, {@"width", @"size w", @"w"});
}

NS_INLINE BOOL portNameIsPossiblyHeight(NSString *name)
{
  return portNameContains(name, @"H") || portNameMatches(name, {@"height", @"size h", @"h"});
}

+ (instancetype)modelWithLayerPatch:(DEPatchInstance *)patch bindingsState:(DEPortBindingsState *)bindingsState
{
  return [[self alloc] initWithLayerPatch:patch bindingsState:bindingsState];
}

- (instancetype)initWithLayerPatch:(DEPatchInstance *)patch bindingsState:(DEPortBindingsState *)bindingsState
{
  self = [super init];
  if (!self) {
    return nil;
  }

  // Sanity check we got a proper layer
  if (patch.type != DEPatchTypeLayer) {
    return nil;
  }

  _identifier = patch.identifier;
  _patch = patch;
  _bindingsState = bindingsState;

  // Map all properties into DECanvasProperty models
  _canvasProperties = [patch.inputs map:^DECanvasProperty *(DEPortModel *port) {
#define NEW_BINDING_MODEL [bindingsState bindingForLayerPort:port.identifier onPatch:patch.identifier]

  // Lookup in the list of normal ports, set the property, and return because we are done
#define SET_AND_RETURN_CANVAS_PROPERTY(propertyName)                                                                   \
  {                                                                                                                    \
    self->propertyName = [DECanvasProperty propertyForLayerPort:port bindingModel:NEW_BINDING_MODEL];                  \
    return self->propertyName;                                                                                         \
  }
    D_NON_EXHAUSTIVE_SWITCH_BEGIN
    switch ((DELayerPortTag)port.tag) {
      D_NON_EXHAUSTIVE_SWITCH_END
      // Appearance
      case DELayerPortTag::Enable:
        SET_AND_RETURN_CANVAS_PROPERTY(_enabledProperty)
      case DELayerPortTag::Opacity:
        SET_AND_RETURN_CANVAS_PROPERTY(_opacityProperty)
      case DELayerPortTag::Radius:
        SET_AND_RETURN_CANVAS_PROPERTY(_cornerRadiusProperty)
      case DELayerPortTag::ForegroundColor:
        SET_AND_RETURN_CANVAS_PROPERTY(_foregroundColorProperty)
      case DELayerPortTag::BackgroundColor:
        SET_AND_RETURN_CANVAS_PROPERTY(_backgroundColorProperty)
      case DELayerPortTag::StrokeColor:
        SET_AND_RETURN_CANVAS_PROPERTY(_strokeColorProperty)
      case DELayerPortTag::StrokeWidth:
        SET_AND_RETURN_CANVAS_PROPERTY(_strokeWidthProperty)

      // Position/Size
      case DELayerPortTag::Anchor:
        SET_AND_RETURN_CANVAS_PROPERTY(_anchorProperty)
      case DELayerPortTag::PositionType:
        SET_AND_RETURN_CANVAS_PROPERTY(_positionTypeProperty)

      // Transform
      case DELayerPortTag::Scale:
        SET_AND_RETURN_CANVAS_PROPERTY(_scaleProperty)
      case DELayerPortTag::Rotation:
        SET_AND_RETURN_CANVAS_PROPERTY(_rotationProperty)
      case DELayerPortTag::Pivot:
        SET_AND_RETURN_CANVAS_PROPERTY(_pivotProperty)

      // Design Systems
      case DELayerPortTag::DesignSystem:
        SET_AND_RETURN_CANVAS_PROPERTY(_designSystemProperty)
      case DELayerPortTag::DesignSystemTextStyle:
        SET_AND_RETURN_CANVAS_PROPERTY(_textStyleProperty)

      // Text
      case DELayerPortTag::FontName:
        SET_AND_RETURN_CANVAS_PROPERTY(_fontNameProperty)
      case DELayerPortTag::FontSize:
        SET_AND_RETURN_CANVAS_PROPERTY(_fontSizeProperty)
      case DELayerPortTag::TextAttributes:
        SET_AND_RETURN_CANVAS_PROPERTY(_textAttributesProperty)
      case DELayerPortTag::AttributesOverride:
        SET_AND_RETURN_CANVAS_PROPERTY(_textAttributesOverridesProperty)
      case DELayerPortTag::ParagraphSpacing:
        SET_AND_RETURN_CANVAS_PROPERTY(_paragraphSpacingProperty)
      case DELayerPortTag::CharacterSpacing:
        SET_AND_RETURN_CANVAS_PROPERTY(_characterSpacingProperty)
      case DELayerPortTag::LineHeight:
        SET_AND_RETURN_CANVAS_PROPERTY(_lineHeightProperty)
      case DELayerPortTag::TextAlignment:
        SET_AND_RETURN_CANVAS_PROPERTY(_textAlignmentProperty)
      case DELayerPortTag::VerticalAlignment:
        SET_AND_RETURN_CANVAS_PROPERTY(_textVerticalAlignmentProperty)
      case DELayerPortTag::TextDecorator:
        SET_AND_RETURN_CANVAS_PROPERTY(_textDecoratorProperty)
      case DELayerPortTag::TextTransform:
        SET_AND_RETURN_CANVAS_PROPERTY(_textTransformProperty)

      // Layout
      case DELayerPortTag::FlexLayoutEnabled:
        SET_AND_RETURN_CANVAS_PROPERTY(_layoutEnabledProperty)
      case DELayerPortTag::FlexDirection:
        SET_AND_RETURN_CANVAS_PROPERTY(_layoutDirectionProperty)
      case DELayerPortTag::FlexAlignItems:
        SET_AND_RETURN_CANVAS_PROPERTY(_layoutAlignmentProperty)
      case DELayerPortTag::FlexMargin:
        SET_AND_RETURN_CANVAS_PROPERTY(_layoutMarginProperty)
      case DELayerPortTag::FlexPadding:
        SET_AND_RETURN_CANVAS_PROPERTY(_layoutPaddingProperty)
      case DELayerPortTag::FlexSpacing:
        SET_AND_RETURN_CANVAS_PROPERTY(_layoutSpacingProperty)
      case DELayerPortTag::LayoutWithCapHeightBaseline:
        SET_AND_RETURN_CANVAS_PROPERTY(_layoutWithCapHeightBaselineProperty)

      default:
        // Ok so we didn't find a standard setter, so keep going and check for special case ports
        break;
    }

    DECanvasProperty *p = nil;

    // Position
    if (port.tag == DELayerPortTag::Position) {
      if (port.typeInfo.type == DEValueType::VEC2 || port.typeInfo.type == DEValueType::VEC3) {
        p = [DECanvasProperty propertyForLayerPort:port bindingModel:NEW_BINDING_MODEL];
        self->_positionProperty = p;
      }
    }

    // Position(ish) ports
    if (port.typeInfo.type == DEValueType::FLOAT) {
      if (portNameIsPossiblyXAxis(port.name)) {
        p = [DECanvasProperty propertyForLayerPortComponent:port
                                               bindingModel:NEW_BINDING_MODEL
                                                       axis:DECanvasAxisHorizontal];
        self->_positionProperty = p;
      } else if (portNameIsPossiblyYAxis(port.name)) {
        p = [DECanvasProperty propertyForLayerPortComponent:port
                                               bindingModel:NEW_BINDING_MODEL
                                                       axis:DECanvasAxisVertical];
        self->_positionProperty = p;
      }
    }

    // Size
    if (port.tag == DELayerPortTag::Size) {
      if (port.typeInfo.type == DEValueType::DIMENSION_VEC2) {
        p = [DECanvasProperty propertyForLayerPort:port bindingModel:NEW_BINDING_MODEL];
        self->_sizeProperty = p;
      } else if (port.typeInfo.type == DEValueType::VEC2 || port.typeInfo.type == DEValueType::VEC3) {
        p = [DECanvasProperty propertyForLayerPort:port bindingModel:NEW_BINDING_MODEL];
        self->_sizeProperty = p;
      }
    }

    // Size(ish) ports
    if (port.typeInfo.type == DEValueType::FLOAT) {
      // Can we determine if this is a width or a height?
      if (portNameIsPossiblyWidth(port.name)) {
        p = [DECanvasProperty propertyForLayerPortComponent:port
                                               bindingModel:NEW_BINDING_MODEL
                                                       axis:DECanvasAxisHorizontal];
        self->_sizeProperty = p;
      } else if (portNameIsPossiblyHeight(port.name)) {
        p = [DECanvasProperty propertyForLayerPortComponent:port
                                               bindingModel:NEW_BINDING_MODEL
                                                       axis:DECanvasAxisVertical];
        self->_sizeProperty = p;
      }
    } else if (port.typeInfo.type == DEValueType::DIMENSION) {
      // Can we determine if this is a width or a height?
      if (portNameIsPossiblyWidth(port.name)) {
        p = [DECanvasProperty propertyForLayerPortComponent:port
                                               bindingModel:NEW_BINDING_MODEL
                                                       axis:DECanvasAxisHorizontal];
        self->_sizeProperty = p;
      } else if (portNameIsPossiblyHeight(port.name)) {
        p = [DECanvasProperty propertyForLayerPortComponent:port
                                               bindingModel:NEW_BINDING_MODEL
                                                       axis:DECanvasAxisVertical];
        self->_sizeProperty = p;
      }
    }

    // Text - Make sure this is only set on a Text Layer, external components might use this Text Tag for some properties, causing this to fail.
    if ((port.tag == DELayerPortTag::Text || [port.name isEqualToString:@"Text"]) &&
        [patch.prototype isEqualToString:DEPatchPrototypeTextLayer]) {
      p = [DECanvasProperty propertyForLayerPort:port bindingModel:NEW_BINDING_MODEL];
      self->_textProperty = p;
    }

    // Return whatever we found; can be nil if this doesn't map to a canvas port.
    return p;
  }];

  return self;
}

- (instancetype)copyWithZone:(NSZone *)zone
{
  return self;
}

- (NSArray<DECanvasProperty *> *)textProperties
{
  if (_textProperties == nil) {
    NSMutableArray<DECanvasProperty *> *textProperties = [[NSMutableArray alloc] initWithCapacity:11];
    if (_fontNameProperty) {
      [textProperties addObject:_fontNameProperty];
    }
    if (_fontSizeProperty) {
      [textProperties addObject:_fontSizeProperty];
    }
    if (_foregroundColorProperty) {
      [textProperties addObject:_foregroundColorProperty];
    }
    if (_backgroundColorProperty) {
      [textProperties addObject:_backgroundColorProperty];
    }
    if (_strokeColorProperty) {
      [textProperties addObject:_strokeColorProperty];
    }
    if (_strokeWidthProperty) {
      [textProperties addObject:_strokeWidthProperty];
    }
    if (_characterSpacingProperty) {
      [textProperties addObject:_characterSpacingProperty];
    }
    if (_lineHeightProperty) {
      [textProperties addObject:_lineHeightProperty];
    }
    if (_paragraphSpacingProperty) {
      [textProperties addObject:_paragraphSpacingProperty];
    }
    if (_textDecoratorProperty) {
      [textProperties addObject:_textDecoratorProperty];
    }
    if (_textTransformProperty) {
      [textProperties addObject:_textTransformProperty];
    }
    _textProperties = [textProperties copy];
  }
  return _textProperties;
}

- (BOOL)isEqual:(id)object
{
  return [object isKindOfClass:self.class] && [self isEqualToCanvasLayerModel:object];
}

- (BOOL)isEqualToCanvasLayerModel:(DECanvasLayerModel *)other
{
  return other && [_patch isEqual:other->_patch] && [_bindingsState isEqual:other->_bindingsState];
}

@end
