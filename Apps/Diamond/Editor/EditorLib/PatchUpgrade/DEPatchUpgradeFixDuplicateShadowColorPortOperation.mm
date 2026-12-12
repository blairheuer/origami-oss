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

#import "DEPatchUpgradeFixDuplicateShadowColorPortOperation.h"

#import <EditorLib/DEPatchUpgradeResult+Utils.h>
#import <Log/DLog.h>
#import <Model/DEPatchAndValuesModel.h>
#import <Model/DEPatchInstance+TypeVariance.h>
#import <Model/DEPatchModel.h>
#import <Model/DEPatchModel+Classifications.h>
#import <Model/DEPatchModel+Mutations.h>
#import <Model/DEPatchModel+Search.h>
#import <Model/DEPatchUpgradeUtils.h>
#import <Model/DEPortEditorData.h>
#import <Model/DEPortModel+Mutations.h>
#import <Utils/NSArray+DAdditions.h>
#import <diamond/foundation/layer_ports.h>

#import "DEInsertionModel+Mutations.h"
#import "DEPatchUpgradeResult.h"

using namespace diamond::engine;

@implementation DEPatchUpgradeFixDuplicateShadowColorPortOperation

static inline NSArray *_filterShadowColorPorts(NSArray<DEPortModel *> *inputPorts)
{
  return [inputPorts filter:^BOOL(DEPortModel *port) {
    if (port.tag == LayerPorts::LayerPortTag::ShadowColor) {
      return ([port.name isEqualToString:@"Color"] && [port.editorData.category isEqualToString:@"Shadow"]);
    } else {
      return NO;
    }
  }];
}

+ (BOOL)operationValidForPatch:(DEPatchInstance *)patch parentContainer:(DEPatchContainer *)parentContainer
{
  NSArray<DEPortModel *> *shadowColorInputPorts = _filterShadowColorPorts(patch.inputs);

  if (shadowColorInputPorts.count >= 2) {
    return YES;
  }

  return NO;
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

  NSArray<DEPortModel *> *shadowColorInputPorts = _filterShadowColorPorts(patch.inputs);

  if (shadowColorInputPorts.count < 2) {
    return result;
  }

  DEPatchContainer *upgradedRoot = currentContainerInsertionModel.patch;

  DIdentifierMutableDictionary<DEValue *> *updatedValues =
    [DIdentifierMutableDictionary identifierDictionaryFromNSDictionary:currentContainerInsertionModel.values];

  DEPortModel *shadowColorPortToRemove = nil;
  for (DEPortModel *shadowColorPort in shadowColorInputPorts) {
    DEValue *shadowColor =
      updatedValues[shadowColorPort.identifier] ?: baseStaticPortValues[shadowColorPort.identifier];
    if (shadowColor == nil) {
      shadowColorPortToRemove = shadowColorPort;
    }
  }

  NSMutableArray<DEPortModel *> *updatedInputs = [patch.inputs mutableCopy];
  [updatedInputs removeObject:shadowColorPortToRemove];
  DEPatchInstance *updatedPatch = [patch modelWithInputs:updatedInputs];

  DLogDebug(@"Replacing patch %@ of prototype %@ with upgraded version", patch.name, patch.prototype);

  // Replace the patch in the root model
  DEPatchInstance *upgradedInstanceWithOldIdentifiers;
  upgradedRoot = [upgradedRoot upgradeSubpatch:patch
                              withPatchUpgrade:updatedPatch
               upgradedWithExistingIdentifiers:&upgradedInstanceWithOldIdentifiers];

  // Mark this patch as being upgraded in our result
  result = [result resultWithUpgradedPatch:upgradedInstanceWithOldIdentifiers];

  // Update our insertion model patch
  currentContainerInsertionModel = [currentContainerInsertionModel insertionModelWithPatch:upgradedRoot];

  // Update our insertion model values
  currentContainerInsertionModel =
    [currentContainerInsertionModel insertionModelWithValues:updatedValues.immutableCopy];

  return [result resultWithInsertionModel:currentContainerInsertionModel];
}

@end
