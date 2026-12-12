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

#import "DEPatchUpgradeReplaceWithPatchOperation.h"

#import <EditorLib/DEPatchUpgradeResult.h>
#import <EditorLib/DEPatchUpgradeResult+Utils.h>
#import <Log/DLog.h>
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
#import <Utils/NSDictionary+DAdditions.h>

@implementation DEPatchUpgradeReplaceWithPatchOperation

+ (DELibraryInstance)replacementForUpgradeWithPatch:(DEPatchInstance *)patch patchLibrary:(DEPatchLibrary *)patchLibrary
{
  return {};
}

+ (DEPatchUpgradeResult *)performUpgradeOnPatch:(DEPatchInstance *)patch
                                  identifierMap:(DEIdentifierMap)identifierMap
                                  originalPatch:(DEPatchInstance *)original
                                      container:(nullable DEPatchContainer *)parentPatch
                 currentContainerInsertionModel:(DEInsertionModel *)currentContainerInsertionModel
                           baseStaticPortValues:(DIdentifierDictionary<DEValue *> *)baseStaticPortValues
                                   patchLibrary:(DEPatchLibrary *)patchLibrary
                                 upgradedStyles:(NSDictionary<NSString *, DEStyledSystemInfo *> *)styles
{
  DEPatchUpgradeResult *result = [[DEPatchUpgradeResult alloc] initWithUpgradedPatch:nil
                                          currentContainerInsertionModelWithUpgrades:currentContainerInsertionModel];
  DEPatchContainer *upgradedRoot = currentContainerInsertionModel.patch;

  // See if we special case this upgrade
  DELibraryInstance upgrade = [self replacementForUpgradeWithPatch:patch patchLibrary:patchLibrary];

  // Do we need to upgrade this?
  if (!upgrade.instance || !needsUpgradeWithPatch(patch, upgrade.instance)) {
    return result;
  }

  // We do need to update this
  // Remap the identifiers
  DLogDebug(@"Replacing patch %@ of prototype %@ with upgraded version", patch.name, patch.prototype);

  // Replace the patch in the root model
  DEPatchInstance *upgradedInstanceWithOldIdentifiers;
  upgradedRoot = [upgradedRoot upgradeSubpatch:patch
                              withPatchUpgrade:upgrade.instance
               upgradedWithExistingIdentifiers:&upgradedInstanceWithOldIdentifiers];

  // Mark this patch as being upgraded in our result
  result = [result resultWithUpgradedPatch:upgradedInstanceWithOldIdentifiers];

  // Update our insertion model patch
  currentContainerInsertionModel = [currentContainerInsertionModel insertionModelWithPatch:upgradedRoot];

  // Update our insertion model values
  NSMutableDictionary<NSNumber *, DEValue *> *values = [(currentContainerInsertionModel.values ?: @{}) mutableCopy];
  [values addEntriesFromDictionary:upgrade.values];
  [values
    addEntriesFromDictionary:valuesToAddOnChangingDefaults(patch, upgrade.instance, values, baseStaticPortValues)];

  // Upgrade values that change types from Float to Vec2,Vec3,Vec4
  [values
    addEntriesFromDictionary:valuesToAddOnChangingDataTypes(
                               patch,
                               upgrade.instance,
                               values,
                               baseStaticPortValues,
                               ^DEValue *(DEValue *const val, DETypeInfo *const typeInfo, const DEIdentifier portTag) {
                                 if (val.type == DEValueType::FLOAT || val.type == DEValueType::INTEGER) {
                                   if (typeInfo.type == DEValueType::VEC2) {
                                     return [DEValue valueWithFloatVec2:val.floatVec2Value];
                                   }
                                   if (typeInfo.type == DEValueType::VEC3) {
                                     // Special case to upgrade the scale layer port with auto-sentinel values
                                     // instead of putting float value directly in all three components.
                                     if (portTag == DELayerPortTag::Scale) {
                                       auto autoSentinelValue = typeInfo.autoSentinelValue.floatValue;
                                       return [DEValue valueWithFloatVec3:DEFloatVec3 {
                                                                            val.floatValue,
                                                                            autoSentinelValue,
                                                                            autoSentinelValue,
                                                                          }];
                                     }
                                     return [DEValue valueWithFloatVec3:val.floatVec3Value];
                                   }
                                   if (typeInfo.type == DEValueType::VEC4) {
                                     if (typeInfo.subtype.floatSubtype == DEValueSubtypeFloat::CornerRadius) {
                                       // For Corner Radius, use the autoSentinelValue on TR, BL, BR so they are dependent on TL after the upgrade.
                                       auto autoSentinelValue = typeInfo.autoSentinelValue.floatValue;
                                       return [DEValue valueWithFloatVec4:DEFloatVec4 {val.floatValue,
                                                                                       autoSentinelValue,
                                                                                       autoSentinelValue,
                                                                                       autoSentinelValue}];
                                     }
                                     return [DEValue valueWithFloatVec4:val.floatVec4Value];
                                   }
                                 }
                                 return val;
                               })];

  currentContainerInsertionModel = [currentContainerInsertionModel insertionModelWithValues:values];

  // Update our insertion model resources
  NSMutableArray<DEResourceInfo *> *resources = [currentContainerInsertionModel.resources ?: @[] mutableCopy];
  [resources addObjectsFromArray:upgrade.legacyResources];
  currentContainerInsertionModel = [currentContainerInsertionModel insertionModelWithResources:resources];

  // Update and return our result
  result = [result resultWithInsertionModel:currentContainerInsertionModel];
  return result;
}

#pragma mark - Helpers

NS_INLINE NSDictionary<NSNumber *, DEValue *> *
valuesToAddOnChangingDefaults(DEPatchInstance *originalPatch,
                              DEPatchInstance *newPatch,
                              NSDictionary<NSNumber *, DEValue *> *changedValues,
                              DIdentifierDictionary<DEValue *> *baseStaticPortValues)
{
  // If the defaults from a certain patch are updated.
  // First we check if the the corresponding port has a value
  // If not, then we need to add that as a new value.
  NSMutableDictionary<NSNumber *, DEValue *> *newDefaults = [NSMutableDictionary new];
  for (DEPortModel *port in originalPatch.inputs) {
    DEPortModel *newPort = [newPatch findInputPortWithTag:port.tag];
    DEValue *currentValue = changedValues[@(port.identifier)] ?: baseStaticPortValues[port.identifier];
    if (!currentValue && newPort && ![port.defaultValue isEqualToDEValue:newPort.defaultValue]) {
      newDefaults[@(port.identifier)] = port.defaultValue;
    }
  }
  return newDefaults;
}

NS_INLINE NSDictionary<NSNumber *, DEValue *> *
valuesToAddOnChangingDataTypes(DEPatchInstance *originalPatch,
                               DEPatchInstance *newPatch,
                               NSDictionary<NSNumber *, DEValue *> *changedValues,
                               DIdentifierDictionary<DEValue *> *baseStaticPortValues,
                               DEValue * (^dataTypeChangerBlock)(DEValue *, DETypeInfo *, DEIdentifier))
{
  // If a port has change its type and already has a value in the portValues then upgrade that value to conform with the new data type
  // the caller must provide a block to do the correct upgrade to a value.
  NSMutableDictionary<NSNumber *, DEValue *> *newDefaults = [NSMutableDictionary new];
  for (DEPortModel *port in originalPatch.inputs) {
    DEValue *currentValue = changedValues[@(port.identifier)] ?: baseStaticPortValues[port.identifier];
    DEPortModel *newPort = [newPatch findInputPortWithTag:port.tag];
    if (currentValue && (newPort.typeInfo.type != currentValue.type)) {
      newDefaults[@(port.identifier)] = dataTypeChangerBlock(currentValue, newPort.typeInfo, newPort.tag);
    }
  }
  return newDefaults;
}

@end
