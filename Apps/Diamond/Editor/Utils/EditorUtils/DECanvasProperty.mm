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

#import "DECanvasProperty.h"

#import <DEReportObjC/DEReportObjC.h>
#import <Model/DEPortBindingModel.h>
#import <Model/DEPortModel.h>
#import <Model/DETypeInfo.h>
#import <Model/DEValue.h>
#import <Model/DEValue+DefaultValue.h>
#import <Model/DEValueType.h>

@implementation DECanvasProperty

+ (instancetype)propertyForLayerPort:(DEPortModel *)layerPort bindingModel:(nullable DEPortBindingModel *)bindingModel
{
  DECanvasProperty *p = [[self alloc] init];
  if (!p) {
    return nil;
  }

  p->_layerPort = layerPort;
  p->_bindingModel = bindingModel;
  p->_axis = DECanvasAxisAuto;

  return p;
}

+ (instancetype)propertyForLayerPortComponent:(DEPortModel *)layerPort
                                 bindingModel:(nullable DEPortBindingModel *)bindingModel
                                         axis:(DECanvasAxis)axis
{
  DECanvasProperty *p = [[self alloc] init];
  if (!p) {
    return nil;
  }

  p->_layerPort = layerPort;
  p->_bindingModel = bindingModel;
  p->_axis = axis;

  return p;
}

NS_INLINE NSUInteger _componentForAxis(DECanvasAxis axis)
{
  DECReportMustFixIf(axis == DECanvasAxisAuto, @"Can't get a component from the auto axis");
  return (NSUInteger)axis;
}

- (BOOL)affectsAxis:(DECanvasAxis)axis
{
  if (_axis == DECanvasAxisAuto) {
    return DEValueTypeNumberOfComponents(_layerPort.typeInfo.type) > _componentForAxis(axis);
  }
  return _axis == axis;
}

- (NSUInteger)componentForAxis:(DECanvasAxis)axis
{
  return _componentForAxis(axis);
}

- (DEValueType)propertyType
{
  return _layerPort.typeInfo.type;
}

- (nullable DEValue *)convertValue:(DEValue *)value toType:(DETypeInfo *)type
{
  // 1:1 mapping?
  if (value.numberOfComponents == DEValueTypeNumberOfComponents(type.type)) {
    // Make sure this is the correct type (even tho the components may match)
    return [value valueWithTypeInfo:type];
  }

  // Do we need to widen this value?
  if (DEValueTypeNumberOfComponents(type.type) > value.numberOfComponents) {
    // Make a new value - and copy across all components we support
    DEValue *newValue = [DEValue defaultValueWithType:type.type hint:type.subtype];

    // We need to enumerate and copy all components as we don't know which component we represent
    if (_axis == DECanvasAxisAuto) {
      // Enumerate all components of the value and copy across
      for (NSUInteger i = 0; i < value.numberOfComponents; i++) {
        newValue = [newValue valueBySettingComponent:i toValue:[value valueForComponentIndex:i]];
      }
      return newValue;
    }

    // Ok so we have a specific axis so just set that component value
    NSUInteger component = _componentForAxis(_axis);
    if (component >= DEValueTypeNumberOfComponents(type.type)) {
      // Our component is out of range for this value so we can't really convert
      return nil;
    }

    DEReportMustFixIf(value.numberOfComponents > 1,
                      @"We expected a single axis value here but got one with multiple components");
    newValue = [newValue valueBySettingComponent:component toValue:value];
  }

  return nil;
}

- (DEValue *)valueForPropertyFromValue:(DEValue *)value
{
  if (_axis == DECanvasAxisAuto) {
    // Auto means we can mutate all components, so no need to mutate the port value.
    return value;
  } else if (DEValueTypeIsVector(value.type) == DEValueTypeIsVector(self.propertyType)) {
    // If whether the value and port are vectors are the same, then we can just pass it along
    // as is, either a vector or a scalar, since the port accepts it.
    return value;
  } else {
    // If not auto nor both scalars or both vectors, then we need to pull the value out of the
    // component and provide it as a scalar.
    const NSUInteger component = _componentForAxis(_axis);

    // If we're trying to get a component that's more than what the value contains just pass through value
    // It will either resolve somewhere else or cause an error
    if (component >= value.numberOfComponents) {
      return value;
    }

    // Grab the component value out
    return [value valueForComponentIndex:component];
  }
}

@end
