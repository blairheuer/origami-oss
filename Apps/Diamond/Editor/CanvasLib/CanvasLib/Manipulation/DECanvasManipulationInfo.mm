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

#import "DECanvasManipulationInfo.h"

@implementation DECanvasManipulationInfo

+ (instancetype)infoWithLayersToManipulate:(NSArray<DECanvasLayerModel *> *)layers
                               editingInfo:(NSDictionary<NSNumber *, DECanvasEditingLayerInfo *> *)editingInfo
                manipulatedLayerIdentifier:(DEIdentifier)manipulatedLayerIdentifier
                         unionBoundingRect:(CGRect)unionBoundingRect
{
  DECanvasManipulationInfo *info = [[self alloc] init];
  if (!info) {
    return nil;
  }

  info->_editingInfo = [editingInfo copy];
  info->_layers = [layers copy];
  info->_manipulatedLayerIdentifier = manipulatedLayerIdentifier;
  info->_unionBoundingRect = unionBoundingRect;

  return info;
}

@end
