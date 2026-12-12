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

#import "DEInsertionModel+LayerToggleMutations.h"

#import <EditorRemodel/DEEditorFocus.h>
#import <Model/DECommonPorts.h>
#import <Model/DEPatchModel.h>
#import <Model/DEPatchModel+Search.h>
#import <Model/DEPortModel.h>
#import <Model/DEValue.h>

#import "DEInsertionModel+Mutations.h"

@implementation DEInsertionModel (LayerToggleMutations)

- (DEInsertionModel *)toggleLayersEnabled:(NSArray *)selectedPatches
                          portValueReader:(id<DEPortValueReader>)portValueReader
{
  BOOL expectedResult = [self.patch expectedResultForTogglingEnabledInLayers:selectedPatches
                                                             portValueReader:portValueReader];
  DEValue *enabled = [DEValue valueWithBool:expectedResult];

  NSMutableDictionary *values = [NSMutableDictionary new];
  for (NSNumber *patchIdentifier in self.focus.selectedPatches) {
    DEPatchInstance *patch = [self.patch findPatchWithIdentifier:[patchIdentifier deIdentifierValue]];
    if (!patch || patch.type != DEPatchTypeLayer) {
      continue;
    }

    DEPortModel *port = [patch findInputPortWithTag:DELayerPortTag::Enable];
    if (!port) {
      continue;
    }

    values[@(port.identifier)] = enabled;
  }

  return [self addValues:values];
}

@end
