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

#import "DEValue+TestUtils.h"

#import <DEReportObjC/DEReportObjC.h>
#import <Model/DEPatchIndexPathModel.h>
#import <Model/DEPathModel.h>

@implementation DEValue (TestUtils)

- (BOOL)isKindOfEqual:(DEValue *)other
{
  if (other == nil) {
    return NO;
  }

  if (other == self) {
    return YES;
  }

  switch (self.type) {
    case DEValueType::FLOAT: {
      return [other floatValue] == [self floatValue];
    }
    case DEValueType::VEC2: {
      return [other floatVec2Value] == [self floatVec2Value];
    }
    case DEValueType::VEC3: {
      return [other floatVec3Value] == [self floatVec3Value];
    }
    case DEValueType::VEC4: {
      return [other floatVec4Value] == [self floatVec4Value];
    }
    case DEValueType::INTEGER: {
      return [other integerValue] == [self integerValue];
    }
    case DEValueType::BOOLEAN: {
      return [other boolValue] == [self boolValue];
    }
    case DEValueType::IMAGE:
    case DEValueType::VIDEO:
    case DEValueType::SOUND:
    case DEValueType::DATAFILE:
    case DEValueType::SCRIPT:
    case DEValueType::KEYFRAMES:
    case DEValueType::SPARK_EFFECT:
    case DEValueType::LOTTIE_ANIMATION:
    case DEValueType::MODEL_3D:
    case DEValueType::PHOTO_LIBRARY_ASSET: {
      return [other opaqueValue] == [self opaqueValue];
    }
    case DEValueType::STRING: {
      return [[other stringValue] isEqualToString:[self stringValue]];
    }
    case DEValueType::PATH: {
      return [[other pathValue] isEqual:[self pathValue]];
    }
    case DEValueType::PATCH_INDEX_PATH: {
      return [[other patchIndexPathValue] isEqual:[self patchIndexPathValue]];
    }
    case DEValueType::UNSTRUCTURED:
    case DEValueType::LAYER_EFFECTS: {
      return [[other unstructured] isEqual:[self unstructured]];
    }
    case DEValueType::TEXT_ATTRIBUTES: {
      return [[other textAttributesValue] isEqual:[self textAttributesValue]];
    }
    case DEValueType::DIMENSION: {
      return [other dimensionValue] == [self dimensionValue];
    }
    case DEValueType::DIMENSION_VEC2: {
      return [other dimensionVec2Value] == [self dimensionVec2Value];
    }
    case DEValueType::SPACING: {
      return [other spacingValue] == [self spacingValue];
    }
    case DEValueType::SPACING_VEC2: {
      return [other spacingVec2Value] == [self spacingVec2Value];
    }
    case DEValueType::RAW_DATA: {
      return [DEValue valueWithRawData:other.engineValue] == [DEValue valueWithRawData:self.engineValue];
    }
    case DEValueType::COLOR: {
      return [other gradientColorValue] == [self gradientColorValue];
    }
    default:
      DE_SWITCH_UNEXPECTED_VALUE_REPORT_AND_ABORT(DEValueType, self.type);
  }
}

@end
