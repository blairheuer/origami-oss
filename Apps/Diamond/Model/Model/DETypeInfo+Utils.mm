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

#import "DETypeInfo+Utils.h"

#import "DEValue.h"

@implementation DETypeInfo (Utils)

NS_INLINE NSUInteger resolveWholePortComponent(NSUInteger component)
{
  if (component == NSNotFound) {
    component = 0;
  }
  return component;
}

- (DEValue *)_valueForComponent:(NSUInteger)component fromValue:(DEValue *)value
{
  component = resolveWholePortComponent(component);
  if (value.numberOfComponents > 1) {
    return [value valueForComponentIndex:component];
  }
  return value;
}

- (DEFloat)constrainFloatValue:(DEFloat)value
{
  return [self constrainFloatValue:value component:NSNotFound];
}

- (DEFloat)constrainFloatValue:(DEFloat)value component:(NSUInteger)component
{
  // Ignore min/max if on the auto sentinel value, since it could be outside range.
  DEValue *sentinel = self.autoSentinelValue;
  if (sentinel != nil && sentinel.floatValue == value) {
    return value;
  }

  DEValue *min = self.minimumValue;
  DEValue *max = self.maximumValue;
  value = min ? MAX(value, [self _valueForComponent:component fromValue:min].floatValue) : value;
  value = max ? MIN(value, [self _valueForComponent:component fromValue:max].floatValue) : value;

  return value;
}

- (DEInteger)constrainIntegerValue:(DEInteger)value
{
  return [self constrainIntegerValue:value component:NSNotFound];
}

- (DEInteger)constrainIntegerValue:(DEInteger)value component:(NSUInteger)component
{
  // Ignore min/max if on the auto sentinel value, since it could be outside range.
  DEValue *sentinel = self.autoSentinelValue;
  if (sentinel != nil && sentinel.integerValue == value) {
    return value;
  }

  DEValue *min = self.minimumValue;
  DEValue *max = self.maximumValue;
  value = min ? MAX(value, [self _valueForComponent:component fromValue:min].integerValue) : value;
  value = max ? MIN(value, [self _valueForComponent:component fromValue:max].integerValue) : value;

  return value;
}

- (DEValue *)valueAfterConstrainingToMinMax:(DEValue *)value
{
  DEValue * (^constrainValue)(DEValue *, NSUInteger) = ^(DEValue *v, NSUInteger c) {
    DEValue *componentValue = v;
    if (c != NSNotFound) {
      componentValue = [v valueForComponentIndex:c];
    }

    BOOL isIntegerType = self.type == DEValueType::INTEGER;
    if (isIntegerType) {
      DEInteger current = componentValue.integerValue;
      DEInteger newInteger = [self constrainIntegerValue:current component:c];
      if (current != newInteger) {
        componentValue = [DEValue valueWithInteger:newInteger];
      }
    } else {
      DEFloat current = componentValue.floatValue;
      DEFloat newFloat = [self constrainFloatValue:current component:c];
      if (!diamond::math::FloatsEqual(current, newFloat)) {
        componentValue = [DEValue valueWithFloat:newFloat];
      }
    }

    if (c != NSNotFound) {
      v = [v valueBySettingComponent:c toValue:componentValue];
    } else {
      v = componentValue;
    }
    return v;
  };

  if (value.numberOfComponents > 1) {
    for (NSUInteger i = 0; i < value.numberOfComponents; ++i) {
      value = constrainValue(value, i);
    }
  } else {
    value = constrainValue(value, NSNotFound);
  }
  return value;
}

@end
