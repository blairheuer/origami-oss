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

#import "DEDebugGenerateDSLCommand.h"

#import <optional>

#import <DEReportObjC/DEReportObjC.h>
#import <EditorLib/DECanvasLayerModel.h>
#import <EditorLib/DECanvasProperty.h>
#import <EditorLib/DECanvasPropertyValues.h>
#import <EditorLib/DECanvasPropertyValuesInterface.h>
#import <EditorLib/DEModelController.h>
#import <EditorLib/DEModelController+Query.h>
#import <EngineTypeAdapter/objc_interop.h>
#import <EngineTypeAdapter/textAttributesFromJSON.h>
#import <Model/DECommonPatches.h>
#import <Model/DECommonPorts.h>
#import <Model/DEComposition.h>
#import <Model/DEConnectionModel.h>
#import <Model/DELayer.h>
#import <Model/DELayerHierarchy.h>
#import <Model/DELayerLayoutContextUtils.h>
#import <Model/DEModelWireModel.h>
#import <Model/DEPatchAndValuesModel.h>
#import <Model/DEPatchContainer+Traversal.h>
#import <Model/DEPatchEditorData.h>
#import <Model/DEPatchGraph.h>
#import <Model/DEPatchModel+Classifications.h>
#import <Model/DEPatchModel+Search.h>
#import <Model/DEPortModel.h>
#import <Model/DEValue+WireDefs.h>
#import <Renderer/DREditingLayerInfo.h>
#import <Utils/NSArray+DAdditions.h>

#import "DEEditorViewController+DebugConsole.h"

struct DEDebugDSLCommandParamsStruct {
  id<DECanvasPropertyValuesInterface> propertyValuesInterface = nil;
  NSUInteger truncate = NSUIntegerMax;
  BOOL usePrototype = NO;
};

@implementation DEDebugGenerateDSLCommand

+ (DDebugCommandDefinition *)commandDefinition
{
  DDebugCommandDefinition *definition =
    [DDebugCommandDefinition definitionWithInvocationCommand:@"writemytest"
                                                        type:DDebugCommandTypeDocument
                                                 description:@"Writes a Test DSL with the current composition"];

  [definition addArgumentWithType:DDebugArgumentTypeNumber
                             name:@"truncate"
                        shortName:@"t"
                         optional:YES
                      description:@"Pass the max number to truncate identifiers, 0 does nothing."];

  [definition addArgumentWithType:DDebugArgumentTypeNumber
                             name:@"withvalues"
                        shortName:@"v"
                         optional:YES
                      description:@"Pass 1 to use values and 0 to exclude them"];

  [definition addArgumentWithType:DDebugArgumentTypeNumber
                             name:@"withidentifiers"
                        shortName:@"i"
                         optional:YES
                      description:@"Pass 1 to use identifiers and 0 to exclude them"];

  [definition addArgumentWithType:DDebugArgumentTypeNumber
                             name:@"withprototype"
                        shortName:@"p"
                         optional:YES
                      description:@"Pass 1 to use the component prototype rather than the name"];

  return definition;
}

static BOOL _graphPatchIsSupported(DEPatchInstance *patch)
{
  // If not a supported prototype, then not supported.
  if (![patch.prototype hasPrefix:@"builtin.math"]) {
    return NO;
  }

  // If we cannot output any of the input types (using the default to check), then not supported.
  if ([patch.inputs de_firstObjectPassingTest:^BOOL(DEPortModel *input, NSUInteger idx, BOOL *stop) {
        return _valueDSL(input.defaultValue) == nil;
      }]) {
    return NO;
  }

  return YES;
}

static BOOL _patchIsSupported(DEPatchInstance *patch)
{
  return (_graphPatchIsSupported(patch) || [patch.prototype isEqualToString:DEPatchPrototypeRectangleLayer] ||
          patch.isArtboard || patch.isLocalComponent || patch.isGroup || patch.isText || patch.isGroupInputOrOutput ||
          patch.isLayerBindingOrCombiner || patch.editorData.hidden);
}

static NSString *_indentStr(NSUInteger indent)
{
  return [@"" stringByPaddingToLength:indent * 2 withString:@" " startingAtIndex:0];
}

static NSString *_Nullable _containerIsSupported(DEPatchContainer *const container)
{
  auto unsupportedPrototypes = [container.patchGraph.patches map:^NSString *_Nullable(DEPatchInstance *patch) {
    return _patchIsSupported(patch) ? nil : patch.prototype;
  }];
  return unsupportedPrototypes.count ? [unsupportedPrototypes componentsJoinedByString:@", "] : nil;
}

static NSString *_truncateIdentifier(DEIdentifier identifier, NSUInteger length)
{
  if (length == 0) {
    return @"";
  }

  NSString *s = [NSString stringWithFormat:@"%llu", identifier];
  if (length == NSUIntegerMax) {
    return s;
  }

  return [s substringToIndex:MIN(length, s.length)];
}

static BOOL _verifyConnectionForBasicLayerComponent(DEIdentifier tag,
                                                    DEPatchContainer *const component,
                                                    DEPatchInstance *const group)
{
  DEPortModel *componentPort = [component findInputPortWithTag:tag];
  if (!componentPort) {
    return NO;
  }

  DEPortModel *groupPort = [group findInputPortWithTag:tag];
  if (!groupPort) {
    return NO;
  }

  DEConnectionModel *bindingConnection = [component findConnectionToInputPort:groupPort.identifier];
  if (!bindingConnection) {
    return NO;
  }

  auto bindingPatch = [component findPatchWithIdentifier:bindingConnection.fromPatch];
  if (!bindingPatch) {
    return NO;
  }

  // Bindings use port tag 1 for the input port and legacy combiners use port tag 3.
  const DEIdentifier inputPortTag = [bindingPatch isLayerBinding] ? 1 : 3;
  auto bindingInputPort = [bindingPatch findInputPortWithTag:inputPortTag];
  if (!bindingInputPort) {
    return NO;
  }

  DEConnectionModel *middleConnection = [component findConnectionToInputPort:bindingInputPort.identifier];
  if (!middleConnection) {
    return NO;
  }

  auto inputPatch = [component findPatchWithIdentifier:middleConnection.fromPatch];
  if (!inputPatch) {
    return NO;
  }

  auto inputPatchInputPort = [inputPatch findInputPortWithTag:1];
  if (!inputPatchInputPort) {
    return NO;
  }

  DEConnectionModel *inputConnection = [component findConnectionToInputPort:inputPatchInputPort.identifier];
  if (!inputConnection) {
    return NO;
  }

  if (inputConnection.fromPatch != component.identifier) {
    return NO;
  }

  if (inputConnection.fromPort != componentPort.identifier) {
    return NO;
  }

  return YES;
}

static BOOL _canPatchBeExpressedByBasicLayerComponent(DEPatchContainer *const component)
{
  // In order to be able to be written as a basic layer component in the DSL
  // the component must comply with:
  // Being a layer component
  // Have only one layer at the top level
  // The top level layer should be a group
  // It has to have these 4 Inputs:
  // Enable
  // Position
  // Position Type
  // Anchor
  // Those inputs should be bound to the main group properties.

  if (!component.isLayer) {
    return NO;
  }

  if (component.layerHierarchy.root.sublayers.count != 1) {
    return NO;
  }

  DEIdentifier mainComponentLayerID = component.layerHierarchy.root.sublayers.firstObject.identifier;
  DEPatchInstance *mainComponentLayer = [component.patchGraph findPatchWithIdentifier:mainComponentLayerID];

  if (!mainComponentLayer.isGroup) {
    return NO;
  }

  if (!_verifyConnectionForBasicLayerComponent(DELayerPortTag::Enable, component, mainComponentLayer)) {
    return NO;
  }

  if (!_verifyConnectionForBasicLayerComponent(DELayerPortTag::Position, component, mainComponentLayer)) {
    return NO;
  }

  if (!_verifyConnectionForBasicLayerComponent(DELayerPortTag::PositionType, component, mainComponentLayer)) {
    return NO;
  }

  if (!_verifyConnectionForBasicLayerComponent(DELayerPortTag::Anchor, component, mainComponentLayer)) {
    return NO;
  }

  return YES;
}

static NSString *_Nullable _positionDSL(DECanvasLayerModel *layer,
                                        const BOOL layoutEnabledOnParent,
                                        id<DECanvasPropertyValuesInterface> propertyValuesInterface,
                                        const NSUInteger indent)
{
  DEValue *position = [propertyValuesInterface valueFromProperty:layer.positionProperty];
  DEValue *positionType = [propertyValuesInterface valueFromProperty:layer.positionTypeProperty];

  if (position && positionType &&
      (![position isEqualToDEValue:layer.positionProperty.layerPort.defaultValue] ||
       ![positionType isEqualToDEValue:layer.positionTypeProperty.layerPort.defaultValue])) {
    NSString *indentStr = _indentStr(indent);
    if (static_cast<diamond::engine::PositionType>(positionType.integerValue) ==
          diamond::engine::PositionType::RELATIVE &&
        layoutEnabledOnParent) {
      DREditingLayerInfo *renderInfo = [propertyValuesInterface layerInfoForEditingForLayerPatch:layer.identifier
                                                                                       loopIndex:0];

      return [NSString stringWithFormat:@"%@.position(DTRelative(%.2f, %.2f))\n",
                                        indentStr,
                                        renderInfo.position.x,
                                        renderInfo.position.y];
    } else {
      return [NSString stringWithFormat:@"%@.position(DTAbsolute(%.2f, %.2f))\n",
                                        indentStr,
                                        position.floatVec2Value.x,
                                        position.floatVec2Value.y];
    }
  }
  return nil;
}

static NSString *_dimensionDSL(diamond::engine::Dimension d, CGFloat v)
{
  switch (d.type) {
    case diamond::engine::DimensionType::FIXED:
      return [NSString stringWithFormat:@"%.2f", d.asScalar()];
    case diamond::engine::DimensionType::AUTO:
      return [NSString stringWithFormat:@"DTAuto(%.2f)", v];
    case diamond::engine::DimensionType::GROW:
      return [NSString stringWithFormat:@"DTGrow(%.2f)", v];
    case diamond::engine::DimensionType::PERCENTAGE:
      return [NSString stringWithFormat:@"DTPercentage(%.2f)", d.asPercentageToOneHundred()];
    default:
      DE_SWITCH_UNEXPECTED_VALUE_REPORT_AND_ABORT(diamond::engine::DimensionType, d.type);
  }
}

static NSString *_Nullable _sizeDSL(DECanvasLayerModel *layer,
                                    id<DECanvasPropertyValuesInterface> propertyValuesInterface,
                                    const NSUInteger indent)
{
  DEValue *size = [propertyValuesInterface valueFromProperty:layer.sizeProperty];
  if (size && ![size isEqualToDEValue:layer.sizeProperty.layerPort.defaultValue]) {
    diamond::engine::DimensionVec2 dimensionVec2 = size.dimensionVec2Value;

    DREditingLayerInfo *renderInfo = [propertyValuesInterface layerInfoForEditingForLayerPatch:layer.identifier
                                                                                     loopIndex:0];

    return [NSString stringWithFormat:@"%@.size(DTSize(%@, %@))\n",
                                      _indentStr(indent),
                                      _dimensionDSL(dimensionVec2.x, renderInfo.boundingRectInRoot.size.width),
                                      _dimensionDSL(dimensionVec2.y, renderInfo.boundingRectInRoot.size.height)];
  }
  return nil;
}

static NSString *_Nullable _anchorDSL(DECanvasLayerModel *layer,
                                      id<DECanvasPropertyValuesInterface> propertyValuesInterface,
                                      const NSUInteger indent)
{
  DEValue *anchor = [propertyValuesInterface valueFromProperty:layer.anchorProperty];
  if (anchor && ![anchor isEqualToDEValue:layer.anchorProperty.layerPort.defaultValue]) {
    return [NSString stringWithFormat:@"%@.anchor({%.1f, %.1f})\n",
                                      _indentStr(indent),
                                      anchor.floatVec2Value.x,
                                      anchor.floatVec2Value.y];
  }
  return nil;
}

static NSString *_layoutDirectionFromValue(DEValue *v)
{
  if (v.integerValue == 2) {
    return @"FlexDirection::GRID";
  } else if (v.integerValue == 1) {
    return @"FlexDirection::ROW";
  }
  return @"FlexDirection::COLUMN";
}

static NSString *_layoutAlignmentFromValue(DEValue *v)
{
  DEFloatVec2 aligmentValue = v.floatVec2Value;
  if (aligmentValue.x < 1.0 / 3) {
    if (aligmentValue.y < 1.0 / 3) {
      return @"DTAlign::TopLeft";
    } else if (aligmentValue.y > 2.0 / 3) {
      return @"DTAlign::BottomLeft";
    } else {
      return @"DTAlign::LeftMiddle";
    }
  } else if (aligmentValue.x > 2.0 / 3) {
    if (aligmentValue.y < 1.0 / 3) {
      return @"DTAlign::TopRight";
    } else if (aligmentValue.y > 2.0 / 3) {
      return @"DTAlign::BottomRight";
    } else {
      return @"DTAlign::RightMiddle";
    }
  } else {
    if (aligmentValue.y < 1.0 / 3) {
      return @"DTAlign::TopCenter";
    } else if (aligmentValue.y > 2.0 / 3) {
      return @"DTAlign::BottomCenter";
    } else {
      return @"DTAlign::Center";
    }
  }
}

static NSString *_Nullable _layoutInfoDSL(DECanvasLayerModel *layer,
                                          id<DECanvasPropertyValuesInterface> propertyValuesInterface,
                                          const NSUInteger indent)
{
  DEValue *layout = [propertyValuesInterface valueFromProperty:layer.layoutEnabledProperty];

  if (layout && layout.boolValue) {
    NSString *extraProps = @"";

    NSString *propsIndent = _indentStr(indent + 1);

    DEValue *direction = [propertyValuesInterface valueFromProperty:layer.layoutDirectionProperty];
    if (direction && ![direction isEqualToDEValue:layer.layoutDirectionProperty.layerPort.defaultValue]) {
      extraProps = [NSString
        stringWithFormat:@"%@%@.direction = %@,\n", extraProps, propsIndent, _layoutDirectionFromValue(direction)];
    }

    DEValue *alignment = [propertyValuesInterface valueFromProperty:layer.layoutAlignmentProperty];
    if (alignment && ![alignment isEqualToDEValue:layer.layoutAlignmentProperty.layerPort.defaultValue]) {
      extraProps = [NSString
        stringWithFormat:@"%@%@.alignment = %@,\n", extraProps, propsIndent, _layoutAlignmentFromValue(alignment)];
    }

    DEValue *padding = [propertyValuesInterface valueFromProperty:layer.layoutPaddingProperty];
    if (padding && ![padding isEqualToDEValue:layer.layoutPaddingProperty.layerPort.defaultValue]) {
      DEFloatVec4 paddingValue = padding.floatVec4Value;
      extraProps = [NSString stringWithFormat:@"%@%@.padding = {%.2f, %.2f, %.2f, %.2f},\n",
                                              extraProps,
                                              propsIndent,
                                              paddingValue.x,
                                              paddingValue.y,
                                              paddingValue.z,
                                              paddingValue.w];
    }

    NSString *indentStr = _indentStr(indent);

    if (extraProps.length > 0) {
      return [NSString
        stringWithFormat:@"%@.layout({\n%@.enable = true,\n%@%@})\n", indentStr, propsIndent, extraProps, indentStr];
    }

    return [NSString stringWithFormat:@"%@.layout({.enable = true})\n", indentStr];
  }
  return nil;
}

static NSString *_Nullable _textDSL(DECanvasLayerModel *layer,
                                    id<DECanvasPropertyValuesInterface> propertyValuesInterface,
                                    const NSUInteger indent)
{
  DEValue *text = [propertyValuesInterface valueFromProperty:layer.textProperty];
  if (text) {
    NSString *strTxtProps = [NSString stringWithFormat:@"%@.text(\"%@\")\n", _indentStr(indent), text.stringValue];

    DEValue *attributes = [propertyValuesInterface valueFromProperty:layer.textAttributesProperty];
    if (attributes && ![attributes isEqualToDEValue:layer.textAttributesProperty.layerPort.defaultValue]) {
      diamond::engine::Value v = attributes.wireValue;

      NSArray<NSDictionary<NSString *, id> *> *textAttributesJSON = @[
        @{
          @"range" : @ {
            @"location" : @0,
            @"length" : @(text.stringValue.length),
          },
          @"fontPostscriptName" : @"System-Regular",
          @"decorator" : @"None",
          @"fontSize" : @14.0,
          @"textColor" : @ {@"r" : @0.0, @"g" : @0.0, @"b" : @0.0, @"a" : @1.0},
          @"backgroundColor" : @ {@"r" : @0.5, @"g" : @0.5, @"b" : @0.5, @"a" : @0.0},
          @"strokeColor" : @ {@"r" : @0.0, @"g" : @0.0, @"b" : @0.0, @"a" : @1.0},
          @"characterSpacing" : @-10000,
          @"paragraphSpacing" : @0,
          @"strokeWidth" : @0,
          @"transform" : @"None",
          @"textTransform" : @"none",
          @"underline" : @"none",
        },
      ];

      diamond::engine::TextAttributes defaultAttributes =
        diamond::engine::textAttributesFromJSON(text.stringValue, textAttributesJSON);

      if (defaultAttributes == (diamond::engine::TextAttributes)v) {
        return strTxtProps;
      }

      const auto uu = v.asUnstructuredRefOrCopy();
      NSString *strAttributes = diamond::toNSString(uu.unstructured.asPrettyString());
      NSString *attrIndent = _indentStr(indent + 1);
      strAttributes =
        [strAttributes stringByReplacingOccurrencesOfString:@"\n"
                                                 withString:[NSString stringWithFormat:@"\n%@", attrIndent]];
      strTxtProps = [NSString stringWithFormat:@"%@%@.attributes(R\"(%@)\")\n", strTxtProps, attrIndent, strAttributes];
    }
    return strTxtProps;
  }
  return nil;
}

static NSString *_layerValues(DEPatchInstance *const patch,
                              const BOOL layoutEnabledOnParent,
                              id<DECanvasPropertyValuesInterface> propertyValuesInterface,
                              const NSUInteger indent)
{
  NSMutableString *str = [NSMutableString string];
  DECanvasLayerModel *layerModel = [propertyValuesInterface canvasLayerModelForIdentifier:patch.identifier];
  if (auto positionStr = _positionDSL(layerModel, layoutEnabledOnParent, propertyValuesInterface, indent)) {
    [str appendString:positionStr];
  }

  if (auto sizeStr = _sizeDSL(layerModel, propertyValuesInterface, indent)) {
    [str appendString:sizeStr];
  }

  if (auto anchorStr = _anchorDSL(layerModel, propertyValuesInterface, indent)) {
    [str appendString:anchorStr];
  }

  if (auto layoutStr = _layoutInfoDSL(layerModel, propertyValuesInterface, indent)) {
    [str appendString:layoutStr];
  }

  if (auto textStr = _textDSL(layerModel, propertyValuesInterface, indent)) {
    [str appendString:textStr];
  }

  return str;
}

static NSString *_Nullable _valueDSL(DEValue *const value, DETypeInfo *const typeInfo = nullptr)
{
  DEValueType valueType = typeInfo ? typeInfo.type : value.type;
  switch (valueType) {
    case DEValueType::FLOAT:
      return [NSString stringWithFormat:@"(Float)%.3f", value.floatValue];
    case DEValueType::VEC2: {
      const auto floatVec2 = value.floatVec2Value;
      return [NSString stringWithFormat:@"(FloatVec2){%.3f, %.3f}", floatVec2.x, floatVec2.y];
    }
    case DEValueType::VEC3: {
      const auto floatVec3 = value.floatVec3Value;
      return [NSString stringWithFormat:@"(FloatVec3){%.3f, %.3f, %.3f}", floatVec3.x, floatVec3.y, floatVec3.z];
    }
    case DEValueType::VEC4: {
      const auto floatVec4 = value.floatVec4Value;
      return [NSString
        stringWithFormat:@"(FloatVec4){%.3f, %.3f, %.3f, %.3f}", floatVec4.x, floatVec4.y, floatVec4.z, floatVec4.w];
    }
    case DEValueType::INTEGER:
      return [NSString stringWithFormat:@"(Integer)%lld", value.integerValue];
    case DEValueType::BOOLEAN:
      return value.boolValue ? @"(Bool)true" : @"(Bool)false";
    case DEValueType::STRING:
      return [NSString stringWithFormat:@"(String)\"%@\"", value.stringValue];
    case DEValueType::DIMENSION:
      return [NSString stringWithFormat:@"(Value)%@", _dimensionDSL(value.dimensionValue, 0)];
    case DEValueType::IMAGE:
    case DEValueType::VIDEO:
    case DEValueType::SOUND:
    case DEValueType::PATH:
    case DEValueType::PATCH_INDEX_PATH:
    case DEValueType::DATAFILE:
    case DEValueType::SCRIPT:
    case DEValueType::DIMENSION_VEC2:
    case DEValueType::TEXT_ATTRIBUTES:
    case DEValueType::KEYFRAMES:
    case DEValueType::UNSTRUCTURED:
    case DEValueType::SPACING:
    case DEValueType::SPACING_VEC2:
    case DEValueType::PHOTO_LIBRARY_ASSET:
    case DEValueType::SPARK_EFFECT:
    case DEValueType::LAYER_EFFECTS:
    case DEValueType::LOTTIE_ANIMATION:
    case DEValueType::RAW_DATA:
    case DEValueType::MODEL_3D:
    case DEValueType::COLOR:
      return nil;
    default:
      DE_SWITCH_UNEXPECTED_VALUE_REPORT_AND_ABORT(DEValueType, valueType);
  }
}

static NSString *_valueTypeDSL(DEValueType valueType)
{
  return [@"Type::" stringByAppendingString:diamond::toNSString(std::string(EnumNameType(valueType)))];
}

static NSString *_testDSLFromLayer(DELayer *const layer,
                                   DEPatchContainer *const root,
                                   DEModelController *const modelController,
                                   const NSUInteger indent,
                                   const DEDebugDSLCommandParamsStruct &params)
{
  DEPatchInstance *patch = [root findPatchWithIdentifier:layer.identifier];

  const auto layoutContext = layoutInfoForLayer(static_cast<DEPatchInstance *>(patch),
                                                static_cast<DEPatchContainer *>(root),
                                                modelController.portValuesManager,
                                                modelController.mainLookup);

  NSString *basePatchStr;
  if (patch.isReusableComponentContainer) {
    // For debug DSL, treat Perspective Group and Reflective containers as DTGroup (swap) - good enough for test comparisons
    basePatchStr = @"DTGroup(";
  } else if (patch.isLocalComponent) {
    basePatchStr = [NSString stringWithFormat:@"DTLayerComponentInstance(\"%@\"%@",
                                              params.usePrototype ? patch.prototype : patch.name,
                                              (params.truncate == 0) ? @"" : @", "];
  } else if (patch.isArtboard) {
    basePatchStr = @"DTScreen(";
  } else if (patch.isText) {
    basePatchStr = @"DTText(";
  } else {
    basePatchStr = @"DTRectangle(";
  }

  NSString *layerStr = [NSString stringWithFormat:@"%@%@%@)\n",
                                                  _indentStr(indent),
                                                  basePatchStr,
                                                  _truncateIdentifier(layer.identifier, params.truncate)];
  if (params.propertyValuesInterface) {
    layerStr =
      [NSString stringWithFormat:@"%@%@",
                                 layerStr,
                                 _layerValues(
                                   patch, layoutContext.layoutEnabledOnParent, params.propertyValuesInterface, indent)];
  }

  return layerStr;
}

static NSString *_Nullable _testDSLFromGraphPatch(DEPatchInstance *const patch,
                                                  DEModelController *const modelController,
                                                  const NSUInteger indent,
                                                  const DEDebugDSLCommandParamsStruct &params)
{
  if (!_graphPatchIsSupported(patch)) {
    return nil;
  }

  const auto typeInfo = patch.inputs.firstObject.typeInfo;

  // Generate the patch string.
  __block NSString *patchStr =
    [NSString stringWithFormat:@"DTBuiltinPatch(%@, \"%@\", \"%@\", %@)\n",
                               _valueTypeDSL(typeInfo.type), // NOTE: Type but not subtype persisted.
                               patch.name,
                               patch.prototype,
                               _truncateIdentifier(patch.identifier, params.truncate)];

  // Generate input value setters for each input.
  [patch.inputs enumerateObjectsUsingBlock:^(DEPortModel *_Nonnull input, NSUInteger idx, BOOL *_Nonnull stop) {
    DEValue *value = [modelController.portValuesManager readValueForPort:input ofPatch:patch];
    if (input.tag) {
      // Set with tag
      patchStr = [NSString stringWithFormat:@"%@%@.setInput(%llu, %@)\n",
                                            patchStr,
                                            _indentStr(indent + 1),
                                            input.tag,
                                            _valueDSL(value, input.typeInfo)];
    } else if (input.name.length) {
      // Fallback to index
      patchStr = [NSString stringWithFormat:@"%@%@.setInput(\"%@\", %@)\n",
                                            patchStr,
                                            _indentStr(indent + 1),
                                            input.name,
                                            _valueDSL(value, input.typeInfo)];
    } else {
      // Fallback to index
      patchStr = [NSString stringWithFormat:@"%@%@.inputByIndex(%llu, %@)\n",
                                            patchStr,
                                            _indentStr(indent + 1),
                                            (unsigned long long)idx,
                                            _valueDSL(value, input.typeInfo)];
    }
  }];

  patchStr = [patchStr stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];

  return patchStr;
}

static NSString *_getTestDSLFromContainer(DEPatchContainer *const container,
                                          DEModelController *const modelController,
                                          NSUInteger indent,
                                          const DEDebugDSLCommandParamsStruct &params)
{
  // Handle layers
  NSString *result = _getTestDSLFromLayerHierarchy(
    container, modelController, container.layerHierarchy.root, @"", YES, NO, indent, params);

  // Handle non-layer patches
  for (DEPatchInstance *subpatch in container.patchGraph.patches) {
    if (subpatch.type != DEPatchTypeNormal // Skip layers, handled above
        || !_graphPatchIsSupported(subpatch)) { // Skip unsupported subpatches
      continue;
    }

    if (NSString *patchStr = _testDSLFromGraphPatch(subpatch, modelController, indent, params)) {
      result = [NSString stringWithFormat:@"%@.%@%@(%@)\n", result, _indentStr(indent), @"child", patchStr];
    }
  }

  return result;
}

static NSString *_getTestDSLFromLayerHierarchy(DEPatchContainer *const root,
                                               DEModelController *const modelController,
                                               DELayer *const layer,
                                               NSString *const prevDSL,
                                               const BOOL topLevel,
                                               const BOOL useSublayer,
                                               const NSUInteger indent,
                                               const DEDebugDSLCommandParamsStruct &params)
{
  NSString *str = @"";

  // Handle layer patches
  for (DELayer *l in layer.sublayers.reverseObjectEnumerator) {
    NSString *baseCommand = useSublayer ? @"sublayer" : @"child";
    NSString *hierarchyStr =
      _getTestDSLFromLayerHierarchy(root, modelController, l, prevDSL, NO, NO, indent + 1, params);
    hierarchyStr = [hierarchyStr stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
    str = [NSString stringWithFormat:@"%@%@.%@(%@)\n", str, _indentStr(indent), baseCommand, hierarchyStr];
  }

  if (topLevel) {
    return str;
  }

  return [NSString
    stringWithFormat:@"%@%@%@", _testDSLFromLayer(layer, root, modelController, indent, params), prevDSL, str];
}

static NSString *_getTestDSLFromBasicComponent(DEPatchContainer *const component,
                                               DEModelController *const modelController,
                                               const NSUInteger indent,
                                               const DEDebugDSLCommandParamsStruct &params)
{
  DEPatchInstance *mainGroup =
    [component.patchGraph findPatchWithIdentifier:component.layerHierarchy.root.sublayers.firstObject.identifier];
  NSString *str;
  if (params.truncate == 0) {
    str = [NSString
      stringWithFormat:@"DTBasicLayerComponent(\"%@\")\n", params.usePrototype ? component.prototype : component.name];
  } else {
    str = [NSString stringWithFormat:@"DTBasicLayerComponent(\"%@\", %@, %@)\n",
                                     params.usePrototype ? component.prototype : component.name,
                                     _truncateIdentifier(component.identifier, params.truncate),
                                     _truncateIdentifier(mainGroup.identifier, params.truncate)];
  }

  NSString *hierarchyStr = _getTestDSLFromLayerHierarchy(
    component, modelController, component.layerHierarchy.root.sublayers.firstObject, @"", YES, YES, indent + 1, params);

  return [NSString stringWithFormat:@"%@%@%@%@",
                                    _indentStr(indent),
                                    str,
                                    hierarchyStr,
                                    _getTestDSLInputOutputFromComponent(component, params, indent + 1)];
}

static bool isPortPartOfBasicLayerComponent(DEIdentifier tag)
{
  return tag == DELayerPortTag::Enable || tag == DELayerPortTag::Position || tag == DELayerPortTag::PositionType ||
    tag == DELayerPortTag::Anchor;
}

static BOOL linkedPatchesCanContractInputConnectionCode(NSArray<DEPatchInstance *> *patches)
{
  // splitter(input) -> binding -> (hiddenVecPatch, if bound to componentIndex) -> layer
  if (patches.count < 3 && patches.count > 4) {
    return NO;
  }

  if (!patches[0].isGroupInput) {
    return NO;
  }

  if (!patches[1].isLayerBindingOrCombiner) {
    return NO;
  }

  if (patches.count == 4 && !patches[2].isHiddenVecBindingPatch) {
    return NO;
  }

  return patches.lastObject.isLayer;
}

// Published Input port connections are usually pretty long, we want to contract it into one connection for code reability
static NSString *_getTSLContractedPublishedInputPortConnectionForComponent(DEPatchContainer *component,
                                                                           DEPortModel *inputPort,
                                                                           const DEDebugDSLCommandParamsStruct &params,
                                                                           NSUInteger indent)
{
  // Check if we find single linked list patches that are linked

  NSMutableArray<DEConnectionModel *> *foundConnections = [NSMutableArray array];
  NSMutableArray<DEPatchInstance *> *foundConnectedPatches = [NSMutableArray array];
  NSMutableArray<DEConnectionModel *> *hiddenVectorConnections = [NSMutableArray array];

  __block BOOL isSingleLinkedListOfPatches = YES; // The linked patches all have only one input connected

  [component traverseConnectionsViaPort:inputPort
                         traversedBlock:^DETraversalAction(DEPatchInstance *connectedPatch,
                                                           DEConnectionModel *traversedConnection) {
                           [foundConnections addObject:traversedConnection];
                           [foundConnectedPatches addObject:connectedPatch];

                           if (connectedPatch.isHiddenVecBindingPatch) {
                             [hiddenVectorConnections addObject:traversedConnection];
                           }

                           if (traversedConnection.fromPatch != component.identifier && !connectedPatch.isLayer) {
                             // Check this connected patch doesn't have more than 1 input that is connected
                             NSInteger connectionCount = 0;
                             if (connectedPatch.inputs.count > 1) {
                               for (DEPortModel *port in connectedPatch.inputs) {
                                 if ([component findConnectionToInputPort:port.identifier]) {
                                   if (connectionCount < 1) {
                                     connectionCount += 1;
                                   } else {
                                     isSingleLinkedListOfPatches = NO;
                                     return DETraversalActionStop;
                                   }
                                 }
                               }
                             }
                           }

                           return DETraversalActionTraverse;
                         }];

  if (isSingleLinkedListOfPatches && linkedPatchesCanContractInputConnectionCode(foundConnectedPatches)) {
    DEPatchInstance *layerPatch = foundConnectedPatches.lastObject;
    DEConnectionModel *layerConnection = foundConnections.lastObject;
    DEPortModel *layerPort = [layerPatch findInputPort:layerConnection.toPort];

    std::optional<NSUInteger> vectorComponentIndex = std::nullopt;
    if (hiddenVectorConnections.count) {
      DEConnectionModel *conn = hiddenVectorConnections.lastObject;
      DEPatchInstance *hiddenVectorPatch = [component findPatchWithIdentifier:conn.toPatch];
      NSUInteger foundPortIndex = 0;
      for (DEPortModel *port in hiddenVectorPatch.inputs) {
        if (port.identifier == conn.toPort) {
          vectorComponentIndex = foundPortIndex;
          break;
        }
        foundPortIndex++;
      }
    }

    return connectionStr(
      component.identifier, inputPort.tag, layerPatch.identifier, layerPort.tag, vectorComponentIndex, params, indent);
  }

  return @"";
}

static NSString *_getTestDSLInputOutputFromComponent(DEPatchContainer *component,
                                                     const DEDebugDSLCommandParamsStruct &params,
                                                     const NSUInteger indent)
{
  NSString *str = @"";

  for (DEPortModel *input in component.inputs) {
    if (_canPatchBeExpressedByBasicLayerComponent(component) && isPortPartOfBasicLayerComponent(input.tag)) {
      // Ignore basic layer component because inputs are already published and ignore the connection to patch

      continue;
    }

    NSString *defaultValue =
      input.defaultValue ? [NSString stringWithFormat:@", %@", _valueDSL(input.defaultValue)] : @"";
    str = [str stringByAppendingFormat:@"%@.input({.name=\"%@\", .tag=%@, .type=%@}%@)\n",
                                       _indentStr(indent),
                                       input.name,
                                       _truncateIdentifier(input.tag, params.truncate),
                                       _valueTypeDSL(input.typeInfo.type),
                                       defaultValue];

    str = [str stringByAppendingString:_getTSLContractedPublishedInputPortConnectionForComponent(
                                         component, input, params, indent)];
  }

  for (DEPortModel *output in component.outputs) {
    str = [str stringByAppendingFormat:@"%@.output({.name=\"%@\", .tag=%@, .type=%@})\n",
                                       _indentStr(indent),
                                       output.name,
                                       _truncateIdentifier(output.tag, params.truncate),
                                       _valueTypeDSL(output.typeInfo.type)];
  }
  return str;
}

static NSString *connectionStr(DEIdentifier fromPatch,
                               DEIdentifier fromPortTag,
                               DEIdentifier toPatch,
                               DEIdentifier toPortTag,
                               std::optional<NSUInteger> toComponentIndex,
                               const DEDebugDSLCommandParamsStruct &params,
                               NSUInteger indent)
{
  NSString *binderComponentStr = toComponentIndex.has_value()
    ? [NSString stringWithFormat:@", .componentIndex = %@", @(toComponentIndex.value())]
    : @"";
  NSString *from = [NSString stringWithFormat:@"{.patch = %@, .tag = %@}",
                                              _truncateIdentifier(fromPatch, params.truncate),
                                              _truncateIdentifier(fromPortTag, params.truncate)];
  NSString *to = [NSString stringWithFormat:@"{.patch = %@, .tag = %@%@}",
                                            _truncateIdentifier(toPatch, params.truncate),
                                            _truncateIdentifier(toPortTag, params.truncate),
                                            binderComponentStr];

  return [NSString stringWithFormat:@"%@.connect({\n%@.from = %@,\n%@.to = %@\n%@})\n",
                                    _indentStr(indent),
                                    _indentStr(indent + 1),
                                    from,
                                    _indentStr(indent + 1),
                                    to,
                                    _indentStr(indent)];
}

static NSString *_getTestDSLFromComponent(DEPatchContainer *component,
                                          DEModelController *const modelController,
                                          const DEDebugDSLCommandParamsStruct &params)
{
  if (_canPatchBeExpressedByBasicLayerComponent(component)) {
    return _getTestDSLFromBasicComponent(component, modelController, 0, params);
  }
  return @"";
}

- (DDebugCommandAction)runWithContext:(id<DDebugExecutionContext>)context output:(id<DDebugConsoleOutput>)output
{
  DEComposition *composition = self.modelController.composition;

  if (NSString *unsupportedPrototypes = _containerIsSupported(composition.root)) {
    [output writeError:@"Root has patches that are not yet implemented: %@.", unsupportedPrototypes];
    return DDebugCommandActionTerminate;
  }

  NSUInteger truncate = NSUIntegerMax;

  if ([context hasValueForArgument:@"truncate"]) {
    truncate = static_cast<NSUInteger>(std::trunc([context readArgumentAsNumber:@"truncate"]));
  }

  if ([context hasValueForArgument:@"withidentifiers"] && [context readArgumentAsNumber:@"withidentifiers"] <= 0) {
    truncate = 0;
  }

  BOOL dontUseValues =
    ([context hasValueForArgument:@"withvalues"] && [context readArgumentAsNumber:@"withvalues"] <= 0);

  BOOL usePrototype =
    ([context hasValueForArgument:@"withprototype"] && [context readArgumentAsNumber:@"withprototype"] > 0);

  NSString *strCompCreation = [NSString stringWithFormat:@"DTComposition c = DTComposition(%@)\n",
                                                         _truncateIdentifier(composition.root.identifier, truncate)];
  [output write:strCompCreation];

  __block NSString *componentStr = @"";
  __block BOOL error = NO;
  for (DEComponent *const component in composition.documentComponents) {
    if (NSString *unsupportedPrototypes = _containerIsSupported(component)) {
      [output writeError:@"Container has patches that are not yet implemented: %@.", unsupportedPrototypes];
      error = YES;
      componentStr = @"";
      break;
    } else {
      auto propValuesImpl = dontUseValues
        ? nil
        : [[DECanvasPropertyValues alloc] initWithPatch:component
                                             portValues:self.modelController.portValuesManager.portValues
                                           bindingState:nil
                                      rendererInspector:self.editorViewController.rendererInspector
                                                 device:self.editorViewController.device
                                             mainLookup:self.modelController.mainLookup];

      NSString *mcStr = _getTestDSLFromComponent(component,
                                                 self.modelController,
                                                 {
                                                   .truncate = truncate,
                                                   .usePrototype = usePrototype,
                                                   .propertyValuesInterface = propValuesImpl,
                                                 });
      mcStr = [mcStr stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];

      if (mcStr.length) {
        componentStr = [NSString stringWithFormat:@"%@.mainComponent(%@\n)\n", componentStr, mcStr];
      }
    }
  }

  if (!error) {
    [output write:componentStr];
  }

  auto propValuesImpl = dontUseValues
    ? nil
    : [[DECanvasPropertyValues alloc] initWithPatch:composition.root
                                         portValues:self.modelController.portValuesManager.portValues
                                       bindingState:nil
                                  rendererInspector:self.editorViewController.rendererInspector
                                             device:self.editorViewController.device
                                         mainLookup:self.modelController.mainLookup];

  NSString *result = _getTestDSLFromContainer(composition.root,
                                              self.modelController,
                                              0,
                                              {
                                                .truncate = truncate,
                                                .usePrototype = usePrototype,
                                                .propertyValuesInterface = propValuesImpl,
                                              });

  result = [result stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];

  result = [result stringByAppendingString:@";"];
  [output write:result];
  return DDebugCommandActionTerminate;
}

@end
