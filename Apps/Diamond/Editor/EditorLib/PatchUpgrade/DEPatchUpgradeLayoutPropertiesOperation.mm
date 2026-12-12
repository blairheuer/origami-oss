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

#import "DEPatchUpgradeLayoutPropertiesOperation.h"

#import <EditorLib/DEPatchUpgradeResult.h>
#import <Model/DECanvasStateModel.h>
#import <Model/DECommonPorts.h>
#import <Model/DEDeprecatedPorts.h>
#import <Model/DEPatchAndValuesModel.h>
#import <Model/DEPatchEditorData.h>
#import <Model/DEPatchInstance+TypeVariance.h>
#import <Model/DEPatchModel.h>
#import <Model/DEPatchModel+Mutations.h>
#import <Model/DEPatchModel+Search.h>
#import <Model/DEPortModel.h>
#import <Model/DETypeInfo.h>
#import <Model/DEValue.h>
#import <Utils/NSArray+DAdditions.h>
#import <diamond/foundation/render_layer.h>

#import "DEPatchUpgradeReplaceWithLibraryVersionOperation.h"

using namespace diamond::engine;

typedef NS_ENUM(NSUInteger, DELegacyDirection) {
  DELegacyDirectionColumn,
  DELegacyDirectionColumnReverse,
  DELegacyDirectionRow,
  DELegacyDirectionRowReverse,
};

@implementation DEPatchUpgradeLayoutPropertiesOperation

+ (BOOL)operationValidForPatch:(DEPatchInstance *)patch parentContainer:(DEPatchContainer *)parentContainer
{
  // If this patch has an old justify port it needs upgrading.
  // Old grow ports are now upgraded to a Dimension type in a separate operation
  return [patch findInputPortWithTag:DEDeprecatedLayoutPortTagJustifyItems] != nil;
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
  NSMutableDictionary<NSNumber *, DEValue *> *newValues = [currentContainerInsertionModel.values mutableCopy];

  auto readValue = ^DEValue *(DEPortModel *port) {
    return newValues[@(port.identifier)] ?: baseStaticPortValues[port.identifier] ?: port.defaultValue;
  };

  // Check if this patch has old layout ports

  // Check if this layer was absolutely positioned - if so we need to set the new PositionType port
  DEPortModel *absolutePort = [original findInputPortWithTag:DEDeprecatedLayoutPortTagAbsolutePosition];
  BOOL absolute = readValue(absolutePort).boolValue;
  if (absolute) {
    // Set the new position type port to be absolute
    DEPortModel *positionType = [patch findInputPortWithTag:DELayerPortTag::PositionType];
    newValues[@(positionType.identifier)] = [DEValue valueWithInteger:(DEInteger)PositionType::ABSOLUTE];
  }

  // Check if this is a group with layout enabled. If so we should upgrade layout container properties
  DEPortModel *layoutPort = [patch findInputPortWithTag:DELayerPortTag::FlexLayoutEnabled];
  if (layoutPort) {
    // Find out our old direction
    DEPortModel *flexDirectionPort = [original findInputPortWithTag:DELayerPortTag::FlexDirection];
    DEValue *flexDirectionValue = readValue(flexDirectionPort);
    DELegacyDirection oldDirection = (DELegacyDirection)flexDirectionValue.integerValue;

    // Update our direction
    FlexDirection newDirection = FlexDirection::COLUMN;
    if (oldDirection == DELegacyDirectionRow || oldDirection == DELegacyDirectionRowReverse) {
      newDirection = FlexDirection::ROW;
    }

    // Check if wrap was on - if it was we should set our direction to be GRID
    DEPortModel *oldWrapInput =
      [original.inputs de_firstObjectPassingTest:^BOOL(DEPortModel *obj, NSUInteger idx, BOOL *stop) {
        return obj.tag == DEDeprecatedLayoutPortTagWrap && obj.typeInfo.type == DEValueType::BOOLEAN &&
          [obj.name isEqualToString:@"Wrap"];
      }];

    if (oldWrapInput) {
      // See if this value was ON
      BOOL wrapWasOn = readValue(oldWrapInput).boolValue;

      if (wrapWasOn) {
        newDirection = FlexDirection::GRID;
      }
    }

    // Set our new direction (the port existed before but the options have changed, so we don't need to look it up again)
    newValues[@(flexDirectionPort.identifier)] = [DEValue valueWithInteger:(DEInteger)newDirection];

    // Check our old alignItems and justify ports - these will need to be merged into a new vector for the align port
    DEFloatVec2 newAlign = {0, 0};

    // Align
    DEPortModel *flexAlignItemsPort = [original findInputPortWithTag:DELayerPortTag::FlexAlignItems];
    DEValue *alignValue = readValue(flexAlignItemsPort);
    FlexAlignItems alignItems = (FlexAlignItems)alignValue.integerValue;
    // Reset stretch back to start
    if (alignItems == FlexAlignItems::STRETCH) {
      alignItems = FlexAlignItems::START;
    }

    // Justify
    DEPortModel *flexJustifyItemsPort = [original findInputPortWithTag:DEDeprecatedLayoutPortTagJustifyItems];
    DEValue *justifyValue = readValue(flexJustifyItemsPort);
    FlexJustifyContent justify = (FlexJustifyContent)justifyValue.integerValue;

    // Spacing
    DEPortModel *spacingPort = [original findInputPortWithTag:DELayerPortTag::FlexSpacing];
    SpacingVec2 newSpacing;
    if (spacingPort.typeInfo.type == DEValueType::SPACING_VEC2) {
      newSpacing = readValue(spacingPort).spacingVec2Value;
    } else {
      DEFloatVec2 oldSpacing = readValue(spacingPort).floatVec2Value;
      newSpacing = SpacingVec2Make({oldSpacing.x, oldSpacing.y});
    }

    // Check if we have the old spaceBetweenX and spaceBetweenY ports. If so we need to read values from there
    // If NOT then we want to upgrade spacing from justify
    DEPortModel *spacingBetweenXPort = [original findInputPortWithTag:DEDeprecatedLayoutSpaceBetweenX];
    DEPortModel *spacingBetweenYPort = [original findInputPortWithTag:DEDeprecatedLayoutSpaceBetweenY];

    // Helper Fn to apply spacing on the correct axis
    const auto applySpacing = [&](DELegacyDirection oldDirection, SpacingVec2 &s, SpacingType type) {
      if (oldDirection == DELegacyDirectionColumn || oldDirection == DELegacyDirectionColumnReverse) {
        s.y.type = spacingBetweenYPort ? SpacingType::BETWEEN : type;
      } else {
        s.x.type = spacingBetweenXPort ? SpacingType::BETWEEN : type;
      }
    };

    if (justify == FlexJustifyContent::SPACE_AROUND) {
      // Reset justify but set the spacing port to be space around
      justify = FlexJustifyContent::FLEX_START;
      applySpacing(oldDirection, newSpacing, SpacingType::AROUND);
    } else if (justify == FlexJustifyContent::SPACE_BETWEEN) {
      // Reset justify but set the spacing port to be space between
      justify = FlexJustifyContent::FLEX_START;
      applySpacing(oldDirection, newSpacing, SpacingType::BETWEEN);
    }

    if (spacingPort) {
      newValues[@(spacingPort.identifier)] = [DEValue valueWithSpacingVec2:newSpacing];
    }

    CGFloat (^enumToAnchor)(NSUInteger) = ^(NSUInteger enumVal) {
      if (enumVal == 1) {
        return 0.5;
      }
      if (enumVal == 2) {
        return 1.0;
      }
      return 0.0;
    };

    // Work out our new alignment based on our old direction
    if (oldDirection == DELegacyDirectionColumn || oldDirection == DELegacyDirectionColumnReverse) {
      // Justify applies on the Y axis and alignItems on X
      newAlign = {enumToAnchor((NSUInteger)alignItems), enumToAnchor((NSUInteger)justify)};
    } else {
      // Justify applies on the X axis and alignItems on Y
      newAlign = {enumToAnchor((NSUInteger)justify), enumToAnchor((NSUInteger)alignItems)};
    }

    // Set our new alignment
    DEPortModel *alignmentPort = [patch findInputPortWithTag:DELayerPortTag::FlexAlignItems];
    if (alignmentPort) {
      newValues[@(alignmentPort.identifier)] = [DEValue valueWithFloatVec2:newAlign];
    }
  }

  currentContainerInsertionModel = [currentContainerInsertionModel insertionModelWithValues:newValues];

  // Return our result
  // No patch was actually upgraded here, just values and the old values still exist if the user chooses not to upgrade
  return [[DEPatchUpgradeResult alloc] initWithUpgradedPatch:nil
                  currentContainerInsertionModelWithUpgrades:currentContainerInsertionModel];
}

@end
