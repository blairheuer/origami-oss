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

#import <objc/runtime.h>
#import <string.h>

#import <ModelSupportTestSupport/DEModelContractTestSupport.h>

NS_ASSUME_NONNULL_BEGIN

static NSArray<NSString *> *DEModelPropertyNames(Class modelClass, NSMutableArray<NSString *> *failures)
{
  unsigned int propertyCount = 0;
  objc_property_t *properties = class_copyPropertyList(modelClass, &propertyCount);
  NSMutableArray<NSString *> *propertyNames = [NSMutableArray arrayWithCapacity:propertyCount];
  for (unsigned int index = 0; index < propertyCount; index++) {
    objc_property_t property = properties[index];
    char *ivarName = property_copyAttributeValue(property, "V");
    if (!ivarName) {
      continue;
    }
    free(ivarName);

    NSString *propertyName = @(property_getName(property));
    [propertyNames addObject:propertyName];

    char *readonlyAttribute = property_copyAttributeValue(property, "R");
    if (!readonlyAttribute) {
      [failures addObject:[NSString stringWithFormat:@"Property `%@` is not readonly", propertyName]];
    }
    free(readonlyAttribute);
  }
  free(properties);
  return propertyNames;
}

static void DESetModelValue(NSObject *model, Class modelClass, NSString *propertyName, id alternateValue)
{
  const char *propertyNameBytes = propertyName.UTF8String;
  if (!propertyNameBytes) {
    return;
  }
  objc_property_t property = class_getProperty(modelClass, propertyNameBytes);
  char *type = property_copyAttributeValue(property, "T");
  if (type && strcmp(type, ":") == 0) {
    char *ivarName = property_copyAttributeValue(property, "V");
    Ivar ivar = class_getInstanceVariable(modelClass, ivarName);
    SEL selector = [alternateValue pointerValue];
    uint8_t *bytes = (uint8_t *)(__bridge void *)model;
    memcpy(bytes + ivar_getOffset(ivar), &selector, sizeof(selector));
    free(ivarName);
  } else {
    [model setValue:alternateValue == NSNull.null ? nil : alternateValue forKey:propertyName];
  }
  free(type);
}

NSArray<NSString *> *
DEModelContractFailures(Class modelClass, DEModelFactory factory, NSDictionary<NSString *, id> *alternateValues)
{
  NSMutableArray<NSString *> *failures = [NSMutableArray array];
  NSArray<NSString *> *propertyNames = DEModelPropertyNames(modelClass, failures);
  NSSet<NSString *> *properties = [NSSet setWithArray:propertyNames];
  NSSet<NSString *> *alternates = [NSSet setWithArray:alternateValues.allKeys];
  if (![properties isEqualToSet:alternates]) {
    [failures
      addObject:[NSString
                  stringWithFormat:@"Property set %@ does not match alternate-value set %@", properties, alternates]];
  }

  NSObject<NSCopying> *baseline = factory();
  NSObject<NSCopying> *equalModel = factory();
  if (![baseline isEqual:equalModel]) {
    [failures addObject:@"Two models created from the same values are not equal"];
  }
  if (baseline.hash != equalModel.hash) {
    [failures addObject:@"Equal models do not have equal hashes"];
  }
  if ([baseline copy] != baseline) {
    [failures addObject:@"Copying an immutable model does not return the same instance"];
  }

  NSString *description = baseline.description;
  for (NSString *propertyName in propertyNames) {
    if (![description containsString:propertyName]) {
      [failures addObject:[NSString stringWithFormat:@"Description omits property `%@`", propertyName]];
    }

    id alternateValue = alternateValues[propertyName];
    if (!alternateValue) {
      continue;
    }
    NSObject<NSCopying> *differentModel = factory();
    DESetModelValue(differentModel, modelClass, propertyName, alternateValue);
    if ([baseline isEqual:differentModel]) {
      [failures addObject:[NSString stringWithFormat:@"Equality omits property `%@`", propertyName]];
    }
    if (baseline.hash == differentModel.hash) {
      [failures addObject:[NSString stringWithFormat:@"Hash omits property `%@`", propertyName]];
    }
    if ([description isEqualToString:differentModel.description]) {
      [failures addObject:[NSString stringWithFormat:@"Description omits the value of property `%@`", propertyName]];
    }
  }
  return failures;
}

NS_ASSUME_NONNULL_END
