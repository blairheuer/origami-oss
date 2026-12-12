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

#import "DEValue+CopyUtils.h"

#import <Model/DEPatchGraph.h>
#import <Model/DEPatchIndexPathModel.h>
#import <Model/DEPatchModel.h>
#import <Model/DEPatchType.h>
#import <Model/DEPortEditorData.h>
#import <Model/DEPortModel.h>
#import <Model/DETypeInfo.h>
#import <Model/DEValueType.h>
#import <diamond/foundation/PatchIndexPath.h>

@implementation DEValue (CopyUtils)

- (nullable DEValue *)valueToCopyAcrossRemovedConnectionToPort:(DEPortModel *)port
                                                  inPatchGraph:(DEPatchGraph *)patchGraph
{
  // If the port specifies that it does not take copies across deleted connections, then bail here.
  if (port.editorData.doNotCopyValueAcrossDeletedConnection) {
    return nil;
  }

  // Reset the source port to be the port we are being set on.
  DEValue *value = [self valueWithSourcePortID:port.identifier];

  // Enforce any rules based on the source value type/subtype.
  switch (value.type) {
    case DEValueType::BOOLEAN:
      if (value.subtype.boolSubtype == DEValueSubtypeBool::Pulse) {
        // Never copy pulse values.
        return nil;
      }
      break;
    case DEValueType::PATCH_INDEX_PATH: {
      if (port.typeInfo.type != DEValueType::UNSTRUCTURED ||
          port.typeInfo.subtype.unstructuredSubtype != DEValueSubtypeUnstructured::LayerID) {
        // If the PatchIndexPath is not being set on a layer port, then it must be used for something
        // else, such as Audio Metering, so we don't want to persist this value at all.
        return nil;
      } else if (DEPatchIndexPathModel *const patchIndexPath = value.patchIndexPathValue) {
        // If the PatchIndexPath references a layer that exists in this container, then
        // turn into a main layer identifier value. Otherwise, clear it out.
        const DEIdentifier lastPatchID = patchIndexPath.enginePatchIndexPath.lastPatchID();
        if (const DEPatchInstance *const patchInstance = [patchGraph findPatchWithIdentifier:lastPatchID]) {
          if (patchInstance.type == DEPatchTypeLayer) {
            return [DEValue valueWithUnstructured:@(lastPatchID)];
          }
        }
      }
      return nil;
    }
    case DEValueType::LAYER_EFFECTS:
    case DEValueType::RAW_DATA:
      // Never copy these values across removed connections.
      return nil;
    case DEValueType::FLOAT:
    case DEValueType::VEC2:
    case DEValueType::VEC3:
    case DEValueType::VEC4:
    case DEValueType::INTEGER:
    case DEValueType::IMAGE:
    case DEValueType::VIDEO:
    case DEValueType::SOUND:
    case DEValueType::MODEL_3D:
    case DEValueType::PATH:
    case DEValueType::STRING:
    case DEValueType::UNSTRUCTURED:
    case DEValueType::DATAFILE:
    case DEValueType::SCRIPT:
    case DEValueType::DIMENSION:
    case DEValueType::DIMENSION_VEC2:
    case DEValueType::TEXT_ATTRIBUTES:
    case DEValueType::SPACING:
    case DEValueType::SPACING_VEC2:
    case DEValueType::KEYFRAMES:
    case DEValueType::PHOTO_LIBRARY_ASSET:
    case DEValueType::SPARK_EFFECT:
    case DEValueType::LOTTIE_ANIMATION:
    case DEValueType::COLOR:
    default:
      // Nothing to enforce for this value type.
      break;
  }

  // Make sure the source type matches the destination.
  if (value.type != port.typeInfo.type) {
    value = [self valueWithTypeInfo:port.typeInfo];
  }

  // Enforce any rules based on the destination value type/subtype.
  switch (port.typeInfo.type) {
    case DEValueType::BOOLEAN:
      if (port.typeInfo.subtype.boolSubtype == DEValueSubtypeBool::Pulse) {
        // Never copy values to pulse ports.
        return nil;
      }
      break;
    case DEValueType::RAW_DATA:
    // Never copy values to Raw Data ports because we don't want a lot of data hidden on a port.
    case DEValueType::LAYER_EFFECTS:
      // Never copy values to Layer Effects ports. This is because we will want to support reordering.
      return nil;
    case DEValueType::FLOAT:
    case DEValueType::VEC2:
    case DEValueType::VEC3:
    case DEValueType::VEC4:
    case DEValueType::INTEGER:
    case DEValueType::IMAGE:
    case DEValueType::VIDEO:
    case DEValueType::SOUND:
    case DEValueType::MODEL_3D:
    case DEValueType::PATH:
    case DEValueType::STRING:
    case DEValueType::UNSTRUCTURED:
    case DEValueType::DATAFILE:
    case DEValueType::SCRIPT:
    case DEValueType::DIMENSION:
    case DEValueType::DIMENSION_VEC2:
    case DEValueType::TEXT_ATTRIBUTES:
    case DEValueType::SPACING:
    case DEValueType::SPACING_VEC2:
    case DEValueType::KEYFRAMES:
    case DEValueType::PHOTO_LIBRARY_ASSET:
    case DEValueType::PATCH_INDEX_PATH:
    case DEValueType::SPARK_EFFECT:
    case DEValueType::LOTTIE_ANIMATION:
    case DEValueType::COLOR:
    default:
      // Nothing to enforce for this port type.
      break;
  }

  // If we got here, then nothing filtered this value and we should copy it as is!
  return value;
}

@end
