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

#import "DEInsertionModelMainLookup.h"

#import <Model/DEComposition.h>
#import <Model/DEModelUpgradeUtils.h>
#import <Model/DEPatchModel.h>
#import <Model/DEResourceInfo.h>

NS_ASSUME_NONNULL_BEGIN

@implementation DEInsertionModelMainLookup {
  DEModelController *_modelController;
}

- (instancetype)initWithModelController:(DEModelController *)modelController
{
  if ((self = [super init])) {
    _modelController = modelController;
  }
  return self;
}

- (nullable DEComponentAndValues *)componentAndValuesForInstance:(nonnull DEComponentInstance *)componentInstance
{
  if (DEComponentAndValues *component = self.insertionModel.insertedComponents[componentInstance.prototype]) {
    return component;
  }
  if (DEExternalComponent *component = self.insertionModel.changedExternalComponents[componentInstance.prototype]) {
    return component;
  }
  if ([_modelController.composition documentComponentWithPrototype:componentInstance.prototype]) {
    return [_modelController documentComponentAndValuesForPrototype:componentInstance.prototype];
  }
  if (auto *const externalComponent =
        [_modelController.composition externalComponentWithPrototype:componentInstance.prototype]) {
    return externalComponent;
  }
  return nil;
}

- (nullable DEComponent *)componentForInstance:(nonnull DEComponentInstance *)componentInstance
{
  return nil;
}

@end

NS_ASSUME_NONNULL_END
