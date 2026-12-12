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

#import "DEPatchUpgradeScrollSettingsJumpStyleOperation.h"

#import <EditorLib/DEPatchUpgradeResult+Utils.h>
#import <Log/DLog.h>
#import <Model/DECommonPorts.h>
#import <Model/DEModelUpgradeUtils.h>
#import <Model/DEPatchAndValuesModel.h>
#import <Model/DEPatchInstance+TypeVariance.h>
#import <Model/DEPatchModel.h>
#import <Model/DEPatchModel+Classifications.h>
#import <Model/DEPatchModel+Mutations.h>
#import <Model/DEPatchModel+Search.h>
#import <Model/DEPatchUpgradeUtils.h>
#import <Model/DEPortEditorData.h>
#import <Model/DEPortModel+Mutations.h>
#import <Model/DEValue.h>
#import <diamond/foundation/builtins_generated.h>

#import "DEInsertionModel+Mutations.h"
#import "DEPatchUpgradeResult.h"

using namespace diamond::engine;

static NSArray *_adjustedJumpStyleEnumOptions = @[ @"Animated", @"Instant" ];

@implementation DEPatchUpgradeScrollSettingsJumpStyleOperation

+ (BOOL)operationValidForPatch:(DEPatchInstance *)patch parentContainer:(DEPatchContainer *)parentContainer
{
  if (patch.builtin != static_cast<NSUInteger>(Builtin::SCROLL_SETTINGS)) {
    return NO;
  }

  NSArray<NSString *> *jumpStyleXEnumOptions =
    [patch findInputPortWithTag:DENewScrollSettingsPortTagJumpStyleX].editorData.enumOptions;
  if (![[jumpStyleXEnumOptions firstObject] isEqualToString:_adjustedJumpStyleEnumOptions[0]]) {
    return YES;
  }

  NSArray<NSString *> *jumpStyleYEnumOptions =
    [patch findInputPortWithTag:DENewScrollSettingsPortTagJumpStyleY].editorData.enumOptions;
  if (![[jumpStyleYEnumOptions firstObject] isEqualToString:_adjustedJumpStyleEnumOptions[0]]) {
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
  __block DEPatchInstance *upgrade = patch;
  DEPatchUpgradeResult *result = [[DEPatchUpgradeResult alloc] initWithUpgradedPatch:nil
                                          currentContainerInsertionModelWithUpgrades:currentContainerInsertionModel];
  DEPatchContainer *upgradedRoot = currentContainerInsertionModel.patch;

  DIdentifierMutableDictionary<DEValue *> *updatedValues =
    [DIdentifierMutableDictionary identifierDictionaryFromNSDictionary:currentContainerInsertionModel.values];

  void (^UpgradeJumpStylePortIfNeeded)(DEPortModel *) = ^(DEPortModel *jumpStylePort) {
    NSArray<NSString *> *jumpStyleEnumOptions = jumpStylePort.editorData.enumOptions;
    if (![[jumpStyleEnumOptions firstObject] isEqualToString:_adjustedJumpStyleEnumOptions[0]]) {
      // Upgrade Jump Style X Port
      jumpStylePort = [jumpStylePort
        modelByApplyingEditorData:[jumpStylePort.editorData withEnumOptions:_adjustedJumpStyleEnumOptions]];
      jumpStylePort = [jumpStylePort modelWithDefaultValue:[DEValue valueWithInteger:1]];

      DEValue *oldValue = updatedValues[jumpStylePort.identifier] ?: baseStaticPortValues[jumpStylePort.identifier];
      if (oldValue != nil) {
        const int currentJumpStyle = [oldValue integerValue];
        updatedValues[jumpStylePort.identifier] = [DEValue valueWithInteger:(currentJumpStyle == 0 ? 1 : 0)];
      }

      upgrade = [upgrade modelByUpdatingPort:jumpStylePort];
    }
  };

  DEPortModel *jumpStyleXPort = [original findInputPortWithTag:DENewScrollSettingsPortTagJumpStyleX];
  DEPortModel *jumpStyleYPort = [original findInputPortWithTag:DENewScrollSettingsPortTagJumpStyleY];

  UpgradeJumpStylePortIfNeeded(jumpStyleXPort);
  UpgradeJumpStylePortIfNeeded(jumpStyleYPort);

  DLogDebug(@"Replacing patch %@ of prototype %@ with upgraded version", upgrade.name, patch.prototype);

  // Replace the patch in the root model
  DEPatchInstance *upgradedInstanceWithOldIdentifiers;
  upgradedRoot = [upgradedRoot upgradeSubpatch:patch
                              withPatchUpgrade:upgrade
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
