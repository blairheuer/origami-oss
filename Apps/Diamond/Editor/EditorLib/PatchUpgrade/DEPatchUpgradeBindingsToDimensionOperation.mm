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

#import "DEPatchUpgradeBindingsToDimensionOperation.h"

#import <EditorLib/DEPatchLibrary.h>
#import <EditorLib/DEPatchLibraryMain.h>
#import <Model/DECommonPatches.h>
#import <Model/DEPatchAndValuesModel.h>
#import <Model/DEPatchInstance+TypeVariance.h>
#import <Model/DEPatchModel.h>
#import <Model/DEPatchModel+Classifications.h>
#import <Model/DEPatchModel+Mutations.h>
#import <Model/DEPatchModel+Search.h>
#import <Model/DEPatchUpgradeUtils.h>
#import <Model/DEPortModel.h>
#import <Model/DETypeInfo+Factories.h>

@implementation DEPatchUpgradeBindingsToDimensionOperation

+ (BOOL)operationValidForPatch:(DEPatchInstance *)patch parentContainer:(DEPatchContainer *)parentContainer
{
  DETypeInfo *const floatSizeType = [DETypeInfo typeInfoWithType:DEValueType::FLOAT
                                                         subtype:{.floatSubtype = DEValueSubtypeFloat::Size}];

  // Check for combiner or layer binding that's an old size type
  if ([patch isLayerBindingOrCombiner]) {
    // Check the type of this binding
    DETypeInfo *inputType = [patch valuePortForBindingPatchOrCombiner].typeInfo;
    if ([inputType isEqual:floatSizeType]) {
      return YES;
    }
  }

  return NO;
}

+ (DELibraryInstance)replacementForUpgradeWithPatch:(DEPatchInstance *)patch patchLibrary:(DEPatchLibrary *)patchLibrary
{
  DETypeInfo *const floatSizeType = [DETypeInfo typeInfoWithType:DEValueType::FLOAT
                                                         subtype:{.floatSubtype = DEValueSubtypeFloat::Size}];

  // Find the 'value' port for this binding
  DEPortModel *valuePort = [patch valuePortForBindingPatchOrCombiner];
  if (!valuePort) {
    return {};
  }

  // Check if this patch needs upgrade
  if ([valuePort.typeInfo isEqual:floatSizeType]) {
    // Based on the binding type we need to find a suitable upgrade model
    DEPatchLibraryMain *upgradeBinding;

    if ([patch isLayerBinding]) {
      // Grab a splitter with the right type
      upgradeBinding = [patchLibrary variantPatchForPrototype:DEPatchPrototypeSplitter
                                                 withPortType:DEValueType::DIMENSION];
    } else if ([patch isCombiner]) {
      // Grab a combiner with the right type
      upgradeBinding = [patchLibrary variantPatchForPrototype:DEPatchPrototypeCombinerTemplate
                                                 withPortType:DEValueType::DIMENSION];
    }

    // No-op if we didn't get a valid upgrade patch
    if (!upgradeBinding) {
      return {};
    }

    // Ensure we map the prototype to the old patch and copy the port info (name and editor data)
    // We need to do this because when creating bindings we manipulate the editor data for different contexts to hide ports

    DELibraryInstance newPatch = [upgradeBinding newUniqueInstance];
    newPatch.instance = [newPatch.instance modelByChangingPrototype:patch.prototype];

    newPatch.instance = copyPortInfo(newPatch.instance, patch);
    return newPatch;
  }

  return {};
}

@end
