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

#import "DEPatchUpgradeTextPropertiesOperation.h"

#import <DEReportObjC/DEReportObjC.h>
#import <EditorLib/DEPatchUpgradeResult.h>
#import <Log/DLog.h>
#import <Model/DECanvasStateModel.h>
#import <Model/DECommonPatches.h>
#import <Model/DECommonPorts.h>
#import <Model/DEPatchAndValuesModel.h>
#import <Model/DEPatchEditorData.h>
#import <Model/DEPatchInstance+TypeVariance.h>
#import <Model/DEPatchModel.h>
#import <Model/DEPatchModel+Mutations.h>
#import <Model/DEPatchModel+Search.h>
#import <Model/DEPortModel.h>
#import <Model/DETextAttributesModel.h>
#import <Model/DEValue.h>
#import <diamond/foundation/render_layer.h>

#import "DEEditorAttributedTextValueHelpers.h"

@implementation DEPatchUpgradeTextPropertiesOperation

+ (BOOL)operationValidForPatch:(DEPatchInstance *)patch parentContainer:(DEPatchContainer *)parentContainer
{
  // Only process text layers that are missing either text alignment port or text attributes port.
  DEPortModel *textAlignmentPort = [patch findInputPortWithTag:DELayerPortTag::TextAlignment];
  DEPortModel *textAttributesPort = [patch findInputPortWithTag:DELayerPortTag::TextAttributes];

  return ((!textAlignmentPort || !textAttributesPort) && [patch.prototype isEqualToString:DEPatchPrototypeTextLayer]);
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
  DEPortModel *textAttributes = [original findInputPortWithTag:DELayerPortTag::TextAttributes];
  DEPortModel *textAttributesNew = [patch findInputPortWithTag:DELayerPortTag::TextAttributes];

  if (!textAttributes && textAttributesNew) {
    NSDictionary<NSNumber *, DEValue *> *textAttributesValuesByPort =
      currentTextAttributesMap(original, currentContainerInsertionModel.values, baseStaticPortValues);
    DETextAttributesModel *attributes =
      [DETextAttributesModel modelWithTextAttributesValuesByPort:textAttributesValuesByPort];
    DEValue *textAttributesValue = [DEValue valueWithTextAttributes:attributes];
    newValues[@(textAttributesNew.identifier)] = textAttributesValue;
  }

  // See if we need upgrading by checking if we have one of the new ports such as TextAlignment
  DEPortModel *textAlignmentPort = [original findInputPortWithTag:DELayerPortTag::TextAlignment];
  if (!textAlignmentPort) {
    // Values for the new ports need to be read from anchor
    DEPortModel *anchorPort = [patch findInputPortWithTag:DELayerPortTag::Anchor];
    DEValue *anchorValue = newValues[@(anchorPort.identifier)] ?: baseStaticPortValues[anchorPort.identifier] ?: anchorPort.defaultValue;
    DEFloatVec2 anchor = anchorValue.floatVec2Value;

    if (anchorPort) {
      // Work out text alignment from anchor
      diamond::engine::TextAlignment alignment = diamond::engine::TextAlignment::CENTER;
      if (anchor.x < 1.0 / 3) {
        // Left align
        alignment = diamond::engine::TextAlignment::LEFT;
      } else if (anchor.x > 2.0 / 3) {
        // Right align
        alignment = diamond::engine::TextAlignment::RIGHT;
      }

      // Update the value
      DEPortModel *alignmentPort = [patch findInputPortWithTag:DELayerPortTag::TextAlignment];
      if (alignmentPort) {
        newValues[@(alignmentPort.identifier)] = [DEValue valueWithInteger:(DEInteger)alignment];
      }

      // Work out vertical alignment from anchor
      diamond::engine::VerticalAlignment verticalAlignment = diamond::engine::VerticalAlignment::MIDDLE;
      if (anchor.y < 1.0 / 3) {
        // Left align
        verticalAlignment = diamond::engine::VerticalAlignment::TOP;
      } else if (anchor.y > 2.0 / 3) {
        // Right align
        verticalAlignment = diamond::engine::VerticalAlignment::BOTTOM;
      }

      // Update the value
      DEPortModel *verticalAlignmentPort = [patch findInputPortWithTag:DELayerPortTag::VerticalAlignment];
      if (verticalAlignmentPort) {
        newValues[@(verticalAlignmentPort.identifier)] = [DEValue valueWithInteger:(DEInteger)verticalAlignment];
      }
    } else {
      DEReportMustFix(@"Failed to upgrade text layer %@ - no anchor port found", patch.name);
    }
  }

  // Update the insertion model
  currentContainerInsertionModel = [currentContainerInsertionModel insertionModelWithValues:newValues];

  // Return our result
  return [[DEPatchUpgradeResult alloc] initWithUpgradedPatch:patch
                  currentContainerInsertionModelWithUpgrades:currentContainerInsertionModel];
}

@end
