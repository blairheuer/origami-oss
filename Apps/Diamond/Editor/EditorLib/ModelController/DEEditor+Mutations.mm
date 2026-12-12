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

#import "DEEditor+Mutations.h"

#import <DEReportObjC/DEReportObjC.h>
#import <EditorLib/DEModelController.h>
#import <EditorModel/DEInsertionModel.h>
#import <Model/DEPatchModel+Search.h>
#import <Model/DEPortModel.h>
#import <Model/DEValue.h>
#import <Model/NSNumber+DEIdentifier.h>

#import "DEAspectRatioSizeValueSetter.h"

@implementation DEEditor (Mutations)

- (void)setSizeValues:(NSDictionary<NSNumber *, DEValue *> *)values component:(NSUInteger)component
{
  __block auto accumulatedInsertionModel = self.currentContainerInsertionModel;
  DEPatchContainer *currentContainer = accumulatedInsertionModel.patch;

  if (!currentContainer) {
    DEReportMustFix(@"currentContainer is nil");
    return;
  }

  const auto portValueManager = self.modelController.portValuesManager;

  [values enumerateKeysAndObjectsUsingBlock:^(NSNumber *key, DEValue *value, BOOL *stop) {
    DEIdentifier portIdentifier = key.deIdentifierValue;
    DEPatchInstance *patch = [currentContainer findFirstInstancePassingTest:^BOOL(DEPatchInstance *_Nonnull instance) {
      return [instance findInputPort:portIdentifier] != nil;
    }];

    DECReportMustFixIfNil(patch, @"patch is nil");

    DEPortModel *port = [patch findInputPort:portIdentifier];

    DEValue *oldSize = [portValueManager readValueForPort:port ofPatch:patch] ?: port.defaultValue;

    DEAspectRatioSizeValueSetter *setter = [DEAspectRatioSizeValueSetter setterWithOldSize:oldSize
                                                                             sizeDimension:value
                                                                         portValuesManager:portValueManager
                                                                                layerModel:patch
                                                                                  sizePort:port
                                                            currentContainerInsertionModel:accumulatedInsertionModel
                                                                                 component:component];

    if (setter.mutateAspectRatioConstraintInsertionModel) {
      accumulatedInsertionModel = setter.mutateAspectRatioConstraintInsertionModel;
    }

    if (setter.componentToSet == NSNotFound) {
      [portValueManager writeValue:setter.sizeValue forPort:port.identifier];
    } else {
      [portValueManager writeValue:setter.sizeValue component:setter.componentToSet forPort:port.identifier];
    }
  }];

  if (accumulatedInsertionModel.values.count) {
    [self insertInsertionModel:accumulatedInsertionModel];
  }
}

@end
