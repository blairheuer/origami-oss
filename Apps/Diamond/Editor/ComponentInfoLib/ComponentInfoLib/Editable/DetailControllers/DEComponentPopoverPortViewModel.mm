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

#import "DEComponentPopoverPortViewModel.h"

#import <unordered_map>

#import <Model/DEPatchModel.h>
#import <Model/DEPatchModel+Classifications.h>
#import <Model/DEPortEditorData.h>
#import <Model/DEPortModel.h>
#import <Model/DEPortModel+Classifications.h>
#import <Model/DETypeInfo+Factories.h>
#import <Model/DEValue+DefaultValue.h>
#import <Model/DEValueType.h>
#import <DiamondPreferences/DEPreferences.h>
#import <Utils/NSDictionary+DAdditions.h>

#import "DEEditableComponentWrapper.h"

@implementation DEComponentPopoverPortViewModel {
  DEPortModel *_port;
  BOOL _isInput;
  DEPortViewModelTypeInfo _typeInfo;
  std::unordered_map<DEIdentifier, DEPortTagUsage> _usedTags;
  DEEditableComponentWrapper *_component;
}

NS_INLINE std::unordered_map<DEIdentifier, DEPortTagUsage> allUsedTags(DEEditableComponentWrapper *component,
                                                                       DEPortModel *port)
{
  // Find the right array to look for used tags in based on if our port is an input or an output port
  NSArray<DEPortModel *> *allPorts =
    [component.visibleInputs containsObject:port] ? component.visibleInputs : component.visibleOutputs;
  std::unordered_map<DEIdentifier, DEPortTagUsage> results;
  for (DEPortModel *p in allPorts) {
    // Don't mark our port tag as being used
    if (p.identifier == port.identifier) {
      continue;
    }

    // Map by tag for quick lookup
    results[p.tag] = {.isUsed = YES, .usageTitle = p.name};
  }
  return results;
}

- (instancetype)initWithPort:(DEPortModel *)port
                     isInput:(BOOL)isInput
           editableComponent:(DEEditableComponentWrapper *)component
{
  self = [super init];
  if (!self) {
    return nil;
  }

  _port = port;
  _isInput = isInput;
  _component = component;

  // Prepare our used port filter
  _usedTags = allUsedTags(_component, port);
  auto __weak weakSelf = self;
  _tagEnabledFilter = ^(DEIdentifier tag) {
    if (auto strongSelf = weakSelf) {
      auto result = strongSelf->_usedTags.find(tag);
      if (result != strongSelf->_usedTags.end()) {
        return (DEPortTagUsage)result->second;
      }
    }
    // Default to enable
    return (DEPortTagUsage) {};
  };

  // Prepare our type info map
  NSDictionary<NSString *, DETypeInfo *> *typeMap = DEAllValueTypesByName();
  NSArray<NSString *> *sortedNames =
    [DEAllValueTypesByName().allKeys sortedArrayUsingSelector:@selector(localizedCaseInsensitiveCompare:)];
  // Don't include things like min/max when finding our selected type info
  NSString *selected = [typeMap allKeysForObject:[DETypeInfo typeInfoWithType:_port.typeInfo.type
                                                                      subtype:_port.typeInfo.subtype]]
                         .firstObject;
  _typeInfo = {.selectedTypeString = selected, .sortedTypeNames = sortedNames, .typeInfoByTypeName = typeMap};

  return self;
}

- (instancetype)modelWithUpdatedPort:(DEPortModel *)port isInput:(BOOL)isInput
{
  return [[self.class alloc] initWithPort:port isInput:isInput editableComponent:_component];
}

- (DEPortViewModelTypeInfo)typeInfo
{
  return _typeInfo;
}

- (nullable DETypeInfo *)typeInfoForDisplayName:(NSString *)displayName
{
  return _typeInfo.typeInfoByTypeName[displayName];
}

- (NSString *)category
{
  return _port.editorData.category;
}

- (NSString *)about
{
  return _port.editorData.about;
}

- (DETypeInfo *)portType
{
  return _port.typeInfo;
}

- (BOOL)hasCustomEditorForType
{
  return _port.isEnum;
}

- (void)matchEnumType:(void (^)(NSArray<NSString *> *enumOptions, BOOL readOnlyOptions))enumType
          defaultType:(void (^)(DEPortModel *port, DETypeInfo *typeInfo, DEValue *defaultValue))defaultType
{
  DEValue *defaultValue =
    _port.defaultValue ?: [DEValue defaultValueWithType:_port.typeInfo.type hint:_port.typeInfo.subtype];
  if (_port.isEnum || _port.isPositionType) {
    enumType(_port.editorData.enumOptions, !_port.isEnum);
  } else {
    defaultType(_port, _port.typeInfo, defaultValue);
  }
}

- (BOOL)shouldShowCategory
{
  return !_component.isVirtualLayer;
}

- (BOOL)shouldShowDesciption
{
  return !_component.isVirtualLayer;
}

- (BOOL)shouldShowLoopBehavior
{
  return _isInput && !_component.isVirtualLayer;
}

@end
