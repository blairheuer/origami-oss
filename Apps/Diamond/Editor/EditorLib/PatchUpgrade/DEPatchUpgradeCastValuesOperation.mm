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

#import "DEPatchUpgradeCastValuesOperation.h"

#import <functional>
#import <vector>

#import <EditorLib/DEPatchUpgradeResult.h>
#import <Model/DECommonPatches.h>
#import <Model/DECommonPorts.h>
#import <Model/DEPatchAndValuesModel.h>
#import <Model/DEPatchInstance+TypeVariance.h>
#import <Model/DEPatchModel.h>
#import <Model/DEPatchModel+Classifications.h>
#import <Model/DEPatchModel+Search.h>
#import <Model/DEPatchUpgradeUtils.h>
#import <Model/DEPortModel.h>
#import <Model/DETypeInfo+Factories.h>
#import <Model/DEValue.h>

typedef std::function<DEValue *(DEValue *value, DEPatchInstance *patch, DEPortModel *port, DETypeInfo *expected)>
  DEPortValueCastFn;

enum class DEPatchCastScope {
  Prototype,
  Layers,
};

/**
 Struct to store information about what port values need to be upgraded and enough info to upgrade them
 */
struct DEPatchCastValueOperation {
  DEPatchCastScope scope = DEPatchCastScope::Prototype;

  // The prototype of the patch to upgrade on.
  NSString *patchPrototype = nil;

  // The port tag to check for to upgrade the value on
  DEIdentifier portTag = DEIdentifierInvalid;

  // The type this value SHOULD be
  DETypeInfo *expectedType = nil;

  // A lambda Fn to cast this value to the correct type.
  DEPortValueCastFn castFn = nullptr;

  bool appliesToPatch(DEPatchInstance *patch) const
  {
    return scope == DEPatchCastScope::Layers ? patch.isLayer : [patchPrototype isEqualToString:patch.prototype];
  }
};

@implementation DEPatchUpgradeCastValuesOperation

+ (std::vector<DEPatchCastValueOperation>)castOperations
{
  // Here you should define all the operations for casting
  static const std::vector<DEPatchCastValueOperation> v = {
    {.patchPrototype = DEPatchPrototypeLayerGroup,
     .portTag = DELayerPortTag::FlexSpacing,
     .expectedType = [DETypeInfo typeInfoWithType:DEValueType::SPACING_VEC2],
     .castFn =
       [](DEValue *value, DEPatchInstance *patch, DEPortModel *port, DETypeInfo *expected) {
         DEFloatVec2 floatVec2 = value.floatVec2Value;
         return [DEValue valueWithSpacingVec2:diamond::engine::SpacingVec2Make({floatVec2.x, floatVec2.y})];
       }},
    {.scope = DEPatchCastScope::Layers,
     .portTag = DELayerPortTag::SmoothCorners,
     .expectedType = [DETypeInfo typeInfoWithType:DEValueType::BOOLEAN],
     .castFn = [](DEValue *value, DEPatchInstance *patch, DEPortModel *port, DETypeInfo *expected) {
       return [DEValue valueWithBool:value.boolValue];
     }}};
  return v;
}

+ (BOOL)operationValidForPatch:(DEPatchInstance *)patch parentContainer:(DEPatchContainer *)parentContainer
{
  for (const auto &op : self.castOperations) {
    if (op.appliesToPatch(patch)) {
      return YES;
    }
  }
  return NO;
}

+ (DEPatchUpgradeResult *)performUpgradeOnPatch:(DEPatchInstance *)patch
                                  identifierMap:(DEIdentifierMap)identifierMap
                                  originalPatch:(DEPatchInstance *)original
                                      container:(nullable DEPatchContainer *)container
                 currentContainerInsertionModel:(DEInsertionModel *)currentContainerInsertionModel
                           baseStaticPortValues:(DIdentifierDictionary<DEValue *> *)baseStaticPortValues
                                   patchLibrary:(DEPatchLibrary *)patchLibrary
                                 upgradedStyles:(NSDictionary<NSString *, DEStyledSystemInfo *> *)styles
{
  NSMutableDictionary *values = [currentContainerInsertionModel.values mutableCopy];
  BOOL upgradeOccurred = NO;
  for (const auto &op : self.castOperations) {
    if (op.appliesToPatch(patch)) {
      // Find the port to upgrade
      DEPortModel *port = [patch findInputPortWithTag:op.portTag];
      if (!port) {
        continue;
      }

      // Do we have a value for this port?
      DEValue *setValue = values[@(port.identifier)] ?: baseStaticPortValues[port.identifier];
      if (!setValue) {
        continue;
      }

      // Is this already the correct type?
      DETypeInfo *typeInfo = [DETypeInfo typeInfoWithType:setValue.type subtype:setValue.subtype];
      if ([typeInfo isEqual:op.expectedType]) {
        continue;
      }

      // OK, we actually need to upgrade
      DEValue *updated = op.castFn(setValue, patch, port, op.expectedType);
      if (updated) {
        // Flag as an upgrade occurring
        upgradeOccurred = YES;
        values[@(port.identifier)] = updated;
      }
    }
  }

  if (upgradeOccurred) {
    currentContainerInsertionModel = [currentContainerInsertionModel insertionModelWithValues:values];
  }

  return [[DEPatchUpgradeResult alloc] initWithUpgradedPatch:nil
                  currentContainerInsertionModelWithUpgrades:currentContainerInsertionModel];
}

@end
