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

#import "DESemaphoreWriterPatchSelection+Utils.h"

NS_ASSUME_NONNULL_BEGIN

@implementation DESemaphoreWriterPatchSelection (Utils)
- (NSString *)name
{
  __block NSString *value;
  [self
    matchPatchInstance:^(DEPatchInstance *_Nonnull instance) {
      value = instance.name;
    }
    patchContainer:^(DEPatchContainer *_Nonnull patchContainer) {
      value = patchContainer.name;
    }];

  return value;
}

- (DEIdentifier)identifier
{
  __block DEIdentifier value;
  [self
    matchPatchInstance:^(DEPatchInstance *_Nonnull instance) {
      value = instance.identifier;
    }
    patchContainer:^(DEPatchContainer *_Nonnull patchContainer) {
      value = patchContainer.identifier;
    }];

  return value;
}

- (NSArray<DEPortModel *> *)inputs
{
  __block NSArray<DEPortModel *> *value;
  [self
    matchPatchInstance:^(DEPatchInstance *_Nonnull instance) {
      value = instance.inputs;
    }
    patchContainer:^(DEPatchContainer *_Nonnull patchContainer) {
      value = patchContainer.inputs;
    }];

  return value;
}

- (NSArray<DEPortModel *> *)outputs
{
  __block NSArray<DEPortModel *> *value;
  [self
    matchPatchInstance:^(DEPatchInstance *_Nonnull instance) {
      value = instance.outputs;
    }
    patchContainer:^(DEPatchContainer *_Nonnull patchContainer) {
      value = patchContainer.outputs;
    }];

  return value;
}

@end

NS_ASSUME_NONNULL_END
