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

#import "DEPatchUpgradeReplaceWithLibraryVersionOperation.h"

#import <EditorLib/DEPatchLibrary.h>
#import <EditorLib/DEPatchLibraryMain.h>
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

@implementation DEPatchUpgradeReplaceWithLibraryVersionOperation

+ (BOOL)operationValidForPatch:(DEPatchInstance *)patch parentContainer:(DEPatchContainer *)parentContainer
{
  // There are certain upgrades that need special casing so we skip upgrading them to

  // Check for group inputs and outputs
  BOOL isGroupInput = [parentContainer childIsGroupInput:patch];
  BOOL isGroupOutput = [parentContainer childIsGroupOutput:patch];
  if (isGroupInput || isGroupOutput) {
    return NO;
  }

  DETypeInfo *const floatSizeType = [DETypeInfo typeInfoWithType:DEValueType::FLOAT
                                                         subtype:{.floatSubtype = DEValueSubtypeFloat::Size}];

  // Check for Size patch, this needs to be upgraded to a variant type with Dimension support
  if ([patch.prototype isEqualToString:DEPatchPrototypePoint]) {
    // Check the type of input and see if we should punt on this patch
    DETypeInfo *inputType = patch.firstVisibleInputPort.typeInfo;
    if ([inputType isEqual:floatSizeType]) {
      return NO;
    }
  }

  // Check for combiner or layer binding that's an old size type
  if ([patch isLayerBindingOrCombiner]) {
    // Check the type of this binding
    DETypeInfo *inputType = [patch valuePortForBindingPatchOrCombiner].typeInfo;
    if ([inputType isEqual:floatSizeType]) {
      return NO;
    }
  }

  // We're not upgrading Legacy Shape layers that do not have Size, since the behavior changed substantially and there's no way to reliable match them 1:1
  if ([patch.prototype isEqualToString:DEPatchPrototypeShapeLayer]) {
    DEPortModel *sizePort = [patch findInputPortWithTag:DELayerPortTag::Size];
    return (sizePort != nil);
  }

  return YES;
}

+ (DELibraryInstance)replacementForUpgradeWithPatch:(DEPatchInstance *)patch patchLibrary:(DEPatchLibrary *)patchLibrary
{
  // Pick the best library patch for upgrade
  NSString *replacementPrototype =
    prototypeForPatchUpgrade(patch.prototype, patch.builtin, patch.type == DEPatchTypeLayer);
  DEPatchLibraryMain *main = [patchLibrary variantPatchForPrototype:replacementPrototype
                                                       withPortType:patch.typeVariant
                                                  preferPortSubtype:patch.subtypeVariant];
  if (!main) {
    auto allMains = [patchLibrary mainsWithPrototype:replacementPrototype];
    if (allMains.count == 1) {
      // Use a generic one that doesn't match the port type only if there is only 1 main for this prototype
      main = allMains.firstObject;
    } else {
      // Some cases we have multiple because we insert "fake" layers to trigger things like file select
      // In these cases, we should still be able to find a valid builtin to upgrade to
      if (diamond::engine::isLayerBuiltin((diamond::engine::Builtin)patch.builtin)) {
        // Ok, so this is a layer. We don't really have type variant layers so if we got to this path
        // it's likely a case of a "fake" layer and we can just select the first library main
        main = allMains.firstObject;
      }
    }
  }

  // This upgrade only deals with builtins. Upgrading components is handled in ModelController by adding the
  // new main components to an insertionModel
  if ([main.main isKindOfClass:[DEBuiltin class]]) {
    return [main newUniqueInstanceWithoutOverrides];
  } else {
    return {};
  }
}

@end
