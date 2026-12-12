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

#import "DEPatchUpgradeToDimensionOperation.h"

#import <EditorLib/DEInsertionModel+Mutations.h>
#import <EditorLib/DEPatchUpgradeResult.h>
#import <Model/DECanvasStateModel.h>
#import <Model/DECommonPorts.h>
#import <Model/DEDeprecatedPorts.h>
#import <Model/DEPatchAndValuesModel.h>
#import <Model/DEPatchEditorData.h>
#import <Model/DEPatchInstance+TypeVariance.h>
#import <Model/DEPatchModel.h>
#import <Model/DEPatchModel+Classifications.h>
#import <Model/DEPatchModel+Mutations.h>
#import <Model/DEPatchModel+Search.h>
#import <Model/DEPortModel.h>
#import <Model/DETypeInfo.h>
#import <Model/DEValue.h>
#import <diamond/foundation/types.h>

@implementation DEPatchUpgradeToDimensionOperation

+ (BOOL)operationValidForPatch:(DEPatchInstance *)patch parentContainer:(DEPatchContainer *)parentContainer
{
  // If we have a size port of type Vec2 then we want to upgrade to dimension. Make sure we only apply this to layer patches
  if (patch.type != DEPatchTypeLayer) {
    return NO;
  }

  DEPortModel *sizePort = [patch findInputPortWithTag:DELayerPortTag::Size];
  return sizePort && sizePort.typeInfo.type == DEValueType::VEC2;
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
  using namespace diamond::engine;

  NSMutableDictionary<NSNumber *, DEValue *> *values = [currentContainerInsertionModel.values mutableCopy];

  // Reads the value for the port identifier. Will not fallback to default value.
  auto readValueWithoutDefault = ^DEValue *(DEPortModel *port) {
    return values[@(port.identifier)] ?: baseStaticPortValues[port.identifier];
  };

  DEPortModel *sizePort = [patch findInputPortWithTag:DELayerPortTag::Size];
  DEValue *sizeValue = readValueWithoutDefault(sizePort);

  // If we found no value, then there is no value to upgrade and can just return.
  // Note that if this port has a connection, the value may come from somewhere
  // else, but we do not cover that case here and we would not have a value set.
  if (!sizeValue) {
    return nil;
  }

  DEFloatVec2 currentSize = sizeValue.floatVec2Value;

  // First update the dimensions to have a fixed size (or Auto if the size is set to 0 and the layer supports auto sizing)
  BOOL canBeAuto = [patch supportsAutosizingWithLayoutEnabled:YES];
  Dimension (^makeDimensionForAxis)(DEFloat) = ^(DEFloat value) {
    if (canBeAuto && value == 0) {
      return DimensionMakeAuto();
    } else {
      return DimensionMake(value);
    }
  };

  Dimension xDimension = makeDimensionForAxis(currentSize.x);
  Dimension yDimension = makeDimensionForAxis(currentSize.y);

  // Check if we had grow ports on, if we did we should set our dimension to support that

  // Reads value for the port. Will fallback to default value on port.
  auto readValue = ^DEValue *(DEPortModel *port) {
    return readValueWithoutDefault(port) ?: port.defaultValue;
  };

  // Check if we have the really old grow input (we may never have been upgraded)
  DEPortModel *oldGrowInput = [original findInputPortWithTag:DEDeprecatedLayoutPortTagGrowXY];
  if (oldGrowInput) {
    // Upgrade our dimension for a combined grow axis
    BOOL growWasOn = readValue(oldGrowInput).boolValue;
    if (growWasOn) {
      xDimension = DimensionMakeGrow();
      yDimension = DimensionMakeGrow();
    }
  } else {
    // Check if we've been upgraded to have GrowX and GrowY
    DEPortModel *oldGrowX = [original findInputPortWithTag:DEDeprecatedLayoutPortTagGrowX];
    DEPortModel *oldGrowY = [original findInputPortWithTag:DEDeprecatedLayoutPortTagGrowY];
    if (oldGrowX || oldGrowY) {
      // Upgrade our dimension for each grow axis
      if (readValue(oldGrowX).boolValue) {
        xDimension = DimensionMakeGrow();
      }
      if (readValue(oldGrowY).boolValue) {
        yDimension = DimensionMakeGrow();
      }
    }
  }

  // Piece our dimension together and set the new value
  DEValue *upgradedValue = [DEValue valueWithDimensionVec2:DimensionVec2(xDimension, yDimension)];
  if (![upgradedValue isEqual:sizeValue]) {
    currentContainerInsertionModel =
      [currentContainerInsertionModel addValues:@{@(sizePort.identifier) : upgradedValue}];
    return [[DEPatchUpgradeResult alloc] initWithUpgradedPatch:nil
                    currentContainerInsertionModelWithUpgrades:currentContainerInsertionModel];
  } else {
    return nil;
  }
}

@end
