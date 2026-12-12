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

#import "DEInspectorPortModelMatching.h"

#import <Engine/builtins/layers.h>
#import <Engine/util/layer_port_creation.h>
#import <EngineTypeAdapter/objc_interop.h>
#import <Model/DECommonPorts.h>
#import <Model/DEPortEditorData.h>
#import <Model/DEPortModel.h>
#import <Model/DEPortModel+Classifications.h>
#import <Model/DETypeInfo.h>
#import <Model/DEValueType.h>
#import <folly/MapUtil.h>

namespace diamond::inspector {
NS_INLINE BOOL integerSubtypeIsEnum(DETypeInfo *info)
{
  return info.subtype.integerSubtype == DEValueSubtypeInteger::Enum ||
    info.subtype.integerSubtype == DEValueSubtypeInteger::PositionTypeEnum;
}

BOOL color(DEPortModel *port)
{
  DETypeInfo *typeInfo = port.typeInfo;
  DEValueType type = typeInfo.type;
  if (type == DEValueType::COLOR) {
    return YES;
  }

  return NO;
}

BOOL cornerRadius(DEPortModel *port)
{
  DETypeInfo *typeInfo = port.typeInfo;
  DEValueType type = typeInfo.type;
  DEValueSubtype subtype = typeInfo.subtype;
  return (subtype.floatSubtype == DEValueSubtypeFloat::CornerRadius) && (type == DEValueType::VEC4);
}

BOOL json(DEPortModel *port)
{
  DEValueType type = port.typeInfo.type;
  DEValueSubtype subtype = port.typeInfo.subtype;
  // Font ports are UNSTRUCTURED(Font) but handled by `font()`; keep the predicates mutually exclusive.
  return (type == DEValueType::UNSTRUCTURED && subtype.unstructuredSubtype != DEValueSubtypeUnstructured::LayerID &&
          subtype.unstructuredSubtype != DEValueSubtypeUnstructured::Font);
}

BOOL font(DEPortModel *port)
{
  DETypeInfo *typeInfo = port.typeInfo;
  // Font ports are UNSTRUCTURED(Font) now; also accept the legacy STRING(Font) form.
  return (typeInfo.type == DEValueType::UNSTRUCTURED &&
          typeInfo.subtype.unstructuredSubtype == DEValueSubtypeUnstructured::Font) ||
    (typeInfo.type == DEValueType::STRING && typeInfo.subtype.stringSubtype == DEValueSubtypeString::Font);
}

static BOOL _isGenericAnchorPort(DEPortModel *port)
{
  DETypeInfo *typeInfo = port.typeInfo;
  DEValueType type = typeInfo.type;
  return typeInfo.subtype.floatSubtype == DEValueSubtypeFloat::Anchor &&
    (type == DEValueType::VEC2 || type == DEValueType::VEC3);
}

BOOL anchor(DEPortModel *port)
{
  return _isGenericAnchorPort(port);
}

BOOL pivot(DEPortModel *port)
{
  if (_isGenericAnchorPort(port)) {
    return port.tag == DELayerPortTag::Pivot;
  }
  return NO;
}

BOOL vector(DEPortModel *port)
{
  DEValueType type = port.typeInfo.type;
  return type == DEValueType::VEC2 || type == DEValueType::VEC3 || type == DEValueType::VEC4;
}

BOOL sound(DEPortModel *port)
{
  return port.typeInfo.type == DEValueType::SOUND;
}

BOOL media(DEPortModel *port)
{
  DEValueType type = port.typeInfo.type;
  return type == DEValueType::IMAGE || type == DEValueType::VIDEO || type == DEValueType::SOUND;
}

BOOL pulse(DEPortModel *port)
{
  return port.isPulse;
}

static BOOL _isGenericCheckboxPort(DEPortModel *port)
{
  return port.typeInfo.type == DEValueType::BOOLEAN;
}

BOOL checkbox(DEPortModel *port)
{
  return (_isGenericCheckboxPort(port) && port.tag != DELayerPortTag::FlexLayoutEnabled);
}

BOOL enableLayout(DEPortModel *port)
{
  return (_isGenericCheckboxPort(port) && port.tag == DELayerPortTag::FlexLayoutEnabled);
}

static BOOL _hasExpectedEnumOptionsFromPort(DEPortModel *port, diamond::engine::Port expectedPort)
{
  auto enumOptions = folly::get_default(expectedPort.editorData, "enumOptions", {});
  NSArray *expectedEnumOptions = diamond::unstructuredFromCppType(enumOptions);
  if (!expectedEnumOptions || port.typeInfo.type != DEValueType::INTEGER ||
      port.typeInfo.subtype.integerSubtype != DEValueSubtypeInteger::Enum ||
      ![port.editorData.enumOptions isEqualToArray:expectedEnumOptions]) {
    return NO;
  }
  return YES;
}

BOOL supportsSegmentedControl(DEPortModel *port)
{
  switch (port.tag) {
    case DELayerPortTag::FlexDirection: // Layout direction
      return _hasExpectedEnumOptionsFromPort(port, diamond::engine::makeFlexDirectionPort());
    case DELayerPortTag::TextAlignment: // Typography horizontal alignment
      return _hasExpectedEnumOptionsFromPort(port, diamond::engine::makeTextAlignmentPort());
    case DELayerPortTag::TextDecorator: // Typography underline or strikeThrough
      return _hasExpectedEnumOptionsFromPort(port, diamond::engine::makeTextDecoratorStylePort(0));
    case DELayerPortTag::TextTransform: // Typography casing
      return _hasExpectedEnumOptionsFromPort(port, diamond::engine::makeTextTransformPort());
    case DELayerPortTag::VerticalAlignment: // Typography vertical alignment
      return _hasExpectedEnumOptionsFromPort(port, diamond::engine::makeVerticalAlignmentPort());
    case DELayerPortTag::SublayerStacking: // Content sublayer stacking
      return _hasExpectedEnumOptionsFromPort(port, diamond::engine::makeSublayerStackingPort());
    default:
      return NO;
  }
}

BOOL enumeration(DEPortModel *port)
{
  return port.isEnum && !supportsSegmentedControl(port);
}

BOOL segmentedEnumeration(DEPortModel *port)
{
  return supportsSegmentedControl(port);
}

BOOL layerID(DEPortModel *port)
{
  return port.isLayerID;
}

BOOL path(DEPortModel *port)
{
  return port.typeInfo.type == DEValueType::PATH;
}

BOOL designSystem(DEPortModel *port)
{
  return port.tag == DELayerPortTag::DesignSystem;
}

BOOL textStyle(DEPortModel *port)
{
  return port.tag == DELayerPortTag::DesignSystemTextStyle;
}

BOOL colorStyle(DEPortModel *port)
{
  return port.tag == DELayerPortTag::ColorStyle;
}

BOOL textAttributes(DEPortModel *port)
{
  return port.typeInfo.type == DEValueType::TEXT_ATTRIBUTES;
}

BOOL percent(DEPortModel *port)
{
  DETypeInfo *typeInfo = port.typeInfo;
  return (typeInfo.type == DEValueType::FLOAT && typeInfo.subtype.floatSubtype == DEValueSubtypeFloat::Percent);
}

BOOL duration(DEPortModel *port)
{
  DETypeInfo *typeInfo = port.typeInfo;
  return (typeInfo.type == DEValueType::FLOAT && typeInfo.subtype.floatSubtype == DEValueSubtypeFloat::Duration);
}

BOOL number(DEPortModel *port)
{
  DETypeInfo *typeInfo = port.typeInfo;
  DEValueType type = typeInfo.type;
  DEValueSubtype subtype = typeInfo.subtype;
  return (type == DEValueType::FLOAT && subtype.floatSubtype == DEValueSubtypeFloat::Generic) ||
    (type == DEValueType::INTEGER && subtype.integerSubtype == DEValueSubtypeInteger::Generic);
}

BOOL text(DEPortModel *port)
{
  DETypeInfo *typeInfo = port.typeInfo;
  DEValueType type = typeInfo.type;
  return type == DEValueType::FLOAT || type == DEValueType::VEC2 || type == DEValueType::VEC3 ||
    type == DEValueType::VEC4
    // Make sure we don't match enum subtypes here
    || (type == DEValueType::INTEGER && !integerSubtypeIsEnum(typeInfo)) || type == DEValueType::STRING ||
    type == DEValueType::BOOLEAN;
}

BOOL positionType(DEPortModel *port)
{
  return port.isPositionType;
}

BOOL dimension(DEPortModel *port)
{
  return port.typeInfo.type == DEValueType::DIMENSION;
}

BOOL size(DEPortModel *port)
{
  return port.typeInfo.type == DEValueType::DIMENSION_VEC2;
}

BOOL spacing(DEPortModel *port)
{
  return port.typeInfo.type == DEValueType::SPACING;
}

BOOL spacingVec2(DEPortModel *port)
{
  return port.typeInfo.type == DEValueType::SPACING_VEC2;
}

BOOL keyframesFile(DEPortModel *port)
{
  return port.typeInfo.type == DEValueType::KEYFRAMES;
}

BOOL model3DFile(DEPortModel *port)
{
  return port.typeInfo.type == DEValueType::MODEL_3D;
}

BOOL layerEffects(DEPortModel *port)
{
  return port.typeInfo.type == DEValueType::LAYER_EFFECTS;
}

BOOL lottieAnimation(DEPortModel *port)
{
  return port.typeInfo.type == DEValueType::LOTTIE_ANIMATION;
}

BOOL connection(DEPortModel *port)
{
  return DEValueTypeIsConnection(port.typeInfo.type, port.typeInfo.subtype);
}

BOOL rawData(DEPortModel *port)
{
  return port.typeInfo.type == DEValueType::RAW_DATA;
}
} // namespace diamond::inspector
