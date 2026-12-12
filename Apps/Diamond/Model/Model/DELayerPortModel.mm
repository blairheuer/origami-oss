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

#import "DELayerPortModel.h"

#import <Model/DEPortBindingModel.h>

@implementation DELayerPortModel

- (instancetype)initWithLayerPort:(DEPortModel *)port
                            patch:(DEPatchInstance *)patch
                     bindingModel:(nullable DEPortBindingModel *)bindingModel
{
  self = [super init];
  if (!self) {
    return nil;
  }

  _layerPort = port;
  _layerPatch = patch;
  _bindingModel = bindingModel;

  return self;
}

- (const std::optional<DEPatchPortPair>)targetPortAndPatchForComponent:(NSUInteger)component
{
  if (_bindingModel) {
    return [_bindingModel targetPortAndPatchForComponent:component];
  }

  // Fallback to the layer patch
  return (DEPatchPortPair) {.patch = _layerPatch, .port = _layerPort};
}

- (nullable DEPortModel *)portForComponent:(NSUInteger)component state:(DEIdentifier)state
{
  if (_bindingModel) {
    return [_bindingModel portForComponent:component];
  }
  return _layerPort;
}

@end
