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

#import "DEPatchInstance+TypeVariance.h"

#import <Model/DEPatchEditorData.h>
#import <Model/DEPatchModel+Classifications.h>
#import <Model/DEPortEditorData.h>
#import <Model/DEPortModel.h>
#import <Model/DETypeInfo.h>
#import <Utils/DEEditorData.h>
#import <Utils/NSArray+DAdditions.h>

#import "DECommonPatches.h"

@implementation DEPatchInstance (TypeVariance)

- (BOOL)hasInputCountVariance
{
  return self.editorData.inputCountMin != 0 || self.editorData.inputCountMax != 0;
}

- (BOOL)hasOutputCountVariance
{
  return self.editorData.outputCountMin != 0 || self.editorData.outputCountMax != 0;
}

- (DEValueType)typeVariant
{
  return [self modelVariantPort].typeInfo.type;
}

- (DEValueSubtype)subtypeVariant
{
  return [self modelVariantPort].typeInfo.subtype;
}

// NOTE: This should match the logic in typeInfoForExecPatch() in evalgraph.cpp.
// And the logic found in DEStaticAnalyerResult.getPatchTypeAndSubtypeFromPorts(...)
- (DEPortModel *)modelVariantPort
{
  // First, check if any input ports indicate type variance
  for (DEPortModel *port in self.inputs) {
    if (port.editorData.isVariant) {
      return port;
    }
  }

  // Second, check if any output ports indicate type variance
  for (DEPortModel *port in self.outputs) {
    if (port.editorData.isVariant) {
      return port;
    }
  }

  if (self.inputs.count > 0 &&
      ([self.prototype isEqualToString:DEPatchPrototypeSampleAndHold] ||
       [self.prototype isEqualToString:DEPatchPrototypeClassicAnimation] ||
       [self.prototype isEqualToString:DEPatchPrototypeSpringAnimation] ||
       [self.prototype isEqualToString:DEPatchPrototypeSoundPlayer])) {
    // Some patches were not initially type-variant, but their type variance is on
    // their first input port, but old copies will not have isVariant specified in editorData.
    return self.inputs.firstObject;
  } else if (self.outputs.count > 0 && [self.prototype isEqualToString:DEPatchPrototypeMicrophone]) {
    // Some patches were not initially type-variant, but their type variance is
    // on their first output port, but old copies will not have isVariant
    // specified in editorData.
    return self.outputs.firstObject;
  } else if (self.hasOutputCountVariance) {
    // If this patch has output count variance, then default to the last output port.
    return self.outputs.lastObject;
  } else {
    // For all other patches, assume the last input port.
    return self.inputs.lastObject;
  }
}

- (NSArray<DEPortModel *> *)variantPorts
{
  // Use fixedInputCount if specified, otherwise fall back to hasFixedFirstPort for backwards compatibility
  if (self.hasInputCountVariance) {
    NSInteger fixedCount = self.editorData.fixedInputCount;
    if (fixedCount == 0 && self.hasFixedFirstPort) {
      fixedCount = 1;
    }

    if (fixedCount > 0 && (NSUInteger)fixedCount < self.inputs.count) {
      return [self.inputs subarrayWithRange:NSMakeRange(fixedCount, self.inputs.count - fixedCount)];
    } else {
      return self.inputs;
    }
  } else {
    return self.outputs;
  }
}

- (NSInteger)inputCountVariant
{
  // Use fixedInputCount if specified, otherwise fall back to hasFixedFirstPort for backwards compatibility
  NSInteger fixedCount = self.editorData.fixedInputCount;
  if (fixedCount == 0 && self.hasFixedFirstPort) {
    fixedCount = 1;
  }

  if (fixedCount > 0) {
    return self.inputs.count - fixedCount;
  } else {
    return self.inputs.count;
  }
}

- (NSInteger)outputCountVariant
{
  return self.outputs.count;
}

@end
