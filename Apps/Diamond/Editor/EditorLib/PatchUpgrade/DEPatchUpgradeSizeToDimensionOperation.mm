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

#import "DEPatchUpgradeSizeToDimensionOperation.h"

#import <EditorLib/DEPatchLibrary.h>
#import <EditorLib/DEPatchLibraryMain.h>
#import <Model/DECommonPatches.h>
#import <Model/DEPatchAndValuesModel.h>
#import <Model/DEPatchInstance+TypeVariance.h>
#import <Model/DEPatchModel.h>
#import <Model/DEPatchModel+Classifications.h>
#import <Model/DEPatchModel+Search.h>
#import <Model/DEPatchUpgradeUtils.h>
#import <Model/DEPortModel.h>
#import <Model/DETypeInfo+Factories.h>

@implementation DEPatchUpgradeSizeToDimensionOperation

+ (BOOL)operationValidForPatch:(DEPatchInstance *)patch parentContainer:(DEPatchContainer *)parentContainer
{
  DETypeInfo *const floatSizeType = [DETypeInfo typeInfoWithType:DEValueType::FLOAT
                                                         subtype:{.floatSubtype = DEValueSubtypeFloat::Size}];

  // Check for Size patch, this needs to be upgraded to a variant type with Dimension support
  if ([patch.prototype isEqualToString:DEPatchPrototypePoint]) {
    // Check the type of input and see if we should punt on this patch
    DETypeInfo *inputType = patch.firstVisibleInputPort.typeInfo;
    if ([inputType isEqual:floatSizeType]) {
      return YES;
    }
  }

  return NO;
}

+ (DELibraryInstance)replacementForUpgradeWithPatch:(DEPatchInstance *)patch patchLibrary:(DEPatchLibrary *)patchLibrary
{
  // Find the right patch for upgrade
  return [[patchLibrary variantPatchForPrototype:DEPatchPrototypePoint
                                    withPortType:DEValueType::DIMENSION_VEC2] newUniqueInstance];
}

@end
