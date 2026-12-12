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

#import "DEPortModel+Utils.h"

#import <DEReportObjC/DEReportObjC.h>
#import <Model/DEPortEditorData.h>
#import <Model/DETypeInfo.h>
#import <Model/DEValueFormatter.h>
#import <Utils/DDefines.h>

@implementation DEPortModel (Extensions)

- (DEResourceType)resourceType
{
  D_NON_EXHAUSTIVE_SWITCH_BEGIN
  switch (self.typeInfo.type) {
    case DEValueType::IMAGE:
      return DEResourceTypeImage;
    case DEValueType::VIDEO:
      return DEResourceTypeVideo;
    case DEValueType::DATAFILE:
      return DEResourceTypeDataFile;
    case DEValueType::KEYFRAMES:
      return DEResourceTypeKeyframes;
    case DEValueType::SPARK_EFFECT:
      return DEResourceTypeSparkEffect;
    case DEValueType::LOTTIE_ANIMATION:
      return DEResourceTypeLottieAnimation;
    case DEValueType::SOUND:
      return DEResourceTypeSound;
    case DEValueType::MODEL_3D:
      return DEResourceTypeModel3D;
    default:
      DEReportWarning(@"Unknown type: %hhu", self.typeInfo.type);
      return DEResourceTypeUnknown;
  }
  D_NON_EXHAUSTIVE_SWITCH_END
}

- (NSString *)proposedNameForBinding:(std::optional<NSUInteger>)component
{
  NSString *inputName = self.name;
  if (self.editorData.category.length) {
    inputName = [self.editorData.category stringByAppendingFormat:@" %@", inputName];
  }

  if (component.has_value()) {
    NSArray<NSString *> *labels = [DEValueFormatter labelTextsForTypeInfo:self.typeInfo];
    if (labels.count > component.value()) {
      inputName = [inputName stringByAppendingFormat:@" %@", labels[component.value()]];
    }
  }
  return inputName;
}

@end
