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

#import "DEFontScanner.h"

#import <EditorLib/DEModelController.h>
#import <EditorLib/DEPortValuesManager.h>
#import <Model/DEComposition.h>
#import <Model/DEPatchModel.h>
#import <Model/DEPortModel.h>
#import <Model/DETextAttributesModel.h>
#import <Model/DETypeInfo.h>
#import <Model/DEValue.h>
#import <Model/DEValueType.h>
#import <Model/DIdentifierMutableDictionary.h>
#import <diamond/foundation/text_attributes.h>

NS_ASSUME_NONNULL_BEGIN

// A font reference is a string-typed value whose subtype is Font (e.g. a Text layer's FontName
// port). Most string values in a prototype are ordinary text content, so we must key off this
// subtype rather than treating every string as a font.
static BOOL _isFontPort(DEPortModel *port)
{
  // Font ports are UNSTRUCTURED(Font) now; also accept the legacy STRING(Font) form.
  return (port.typeInfo.type == DEValueType::UNSTRUCTURED &&
          port.typeInfo.subtype.unstructuredSubtype == diamond::engine::SubtypeUnstructured::Font) ||
    (port.typeInfo.type == DEValueType::STRING &&
     port.typeInfo.subtype.stringSubtype == diamond::engine::SubtypeString::Font);
}

@implementation DEFontScanner {
  DEModelController *_modelController;
}

- (instancetype)initWithModelController:(DEModelController *)modelController
{
  self = [super init];
  if (!self) {
    return nil;
  }
  _modelController = modelController;
  return self;
}

- (NSSet<NSString *> *)scanUsedFontNames
{
  NSMutableSet<NSString *> *const names = [NSMutableSet set];
  DEComposition *const composition = _modelController.composition;

  // Collect every instance port value into one identifier -> value map: the root graph and document
  // component instances live in `staticPortValues`, external component instances in each external
  // component's static values.
  NSMutableDictionary<NSNumber *, DEValue *> *const valuesByPortID = [NSMutableDictionary dictionary];
  [_modelController.portValuesManager.staticPortValues
    enumerateObjects:^(DEIdentifier identifier, DEValue *value, BOOL *stop) {
      valuesByPortID[@(identifier)] = value;
    }];
  for (DEExternalComponent *const external in composition.externalComponents) {
    [external.staticValuesIncludingDependencies
      enumerateObjects:^(DEIdentifier identifier, DEValue *value, BOOL *stop) {
        valuesByPortID[@(identifier)] = value;
      }];
  }

  // Rich text: any TEXT_ATTRIBUTES value carries per-run font names (raw, including uninstalled ones).
  for (DEValue *const value in valuesByPortID.allValues) {
    [self _addRichTextFontNamesFromValue:value toSet:names];
  }

  // Plain fonts: values on font-subtyped input ports.
  [composition
    traverseAllInstances:DETraverseContainerAll
           traverseBlock:^(DEPatchContainer *container, DEPatchInstance *instance, DEContainerType containerType) {
             for (DEPortModel *const port in instance.inputs) {
               if (_isFontPort(port)) {
                 [self _addFontNameFromValue:valuesByPortID[@(port.identifier)] toSet:names];
               }
             }
           }];

  // Font names set as defaults on document component mains.
  for (DEComponent *const component in composition.documentComponents) {
    for (DEPortModel *const port in component.inputs) {
      if (_isFontPort(port)) {
        [self _addFontNameFromValue:port.defaultValue toSet:names];
      }
    }
  }

  return names;
}

- (void)_addFontNameFromValue:(nullable DEValue *)value toSet:(NSMutableSet<NSString *> *)names
{
  if (value == nil) {
    return;
  }
  // A font value is a bare string (static) or a {"name": …, <axis>: …} Map (variable); take the name.
  if (value.type == DEValueType::STRING || value.type == DEValueType::UNSTRUCTURED) {
    const std::string name = diamond::engine::fontNameFromValue(value.engineValue);
    [self _addFontName:[NSString stringWithUTF8String:name.c_str()] toSet:names];
  }
}

- (void)_addRichTextFontNamesFromValue:(nullable DEValue *)value toSet:(NSMutableSet<NSString *> *)names
{
  if (value == nil || value.type != DEValueType::TEXT_ATTRIBUTES) {
    return;
  }
  DETextAttributesModel *const textAttributesModel = value.textAttributesValue;
  if (textAttributesModel == nil) {
    // `engineTextAttributes` returns a non-POD C++ type; messaging nil for it is undefined behavior.
    return;
  }
  const diamond::engine::TextAttributes textAttributes = textAttributesModel.engineTextAttributes;
  for (const auto &attribute : textAttributes.attributes) {
    if (!attribute.fontName.empty()) {
      [self _addFontName:[NSString stringWithUTF8String:attribute.fontName.c_str()] toSet:names];
    }
  }
}

- (void)_addFontName:(nullable NSString *)name toSet:(NSMutableSet<NSString *> *)names
{
  // Skip empty and private ("."-prefixed) internal font names.
  if (name.length == 0 || [name hasPrefix:@"."]) {
    return;
  }
  // Collapse the synthesized system faces ("System", "System-Bold", …) into one canonical "System"
  // entry; the model shows it as a non-embeddable system font that resolves to San Francisco.
  if ([name isEqualToString:@"System"] || [name hasPrefix:@"System-"]) {
    [names addObject:@"System"];
    return;
  }
  [names addObject:name];
}

@end

NS_ASSUME_NONNULL_END
