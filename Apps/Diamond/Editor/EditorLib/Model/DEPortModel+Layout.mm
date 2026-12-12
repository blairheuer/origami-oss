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

#import "DEPortModel+Layout.h"

#import <EditorLib/DEInspectorPortModelMatching.h>
#import <Model/DECommonPorts.h>
#import <Model/DEPatchModel+Search.h>
#import <Model/DEPortBindingModel.h>
#import <Model/DEPortEditorData.h>

@implementation DEPortModel (Layout)

using namespace diamond::engine;

- (BOOL)excludeFromLayoutSystem
{
  return diamond::inspector::anchor(self) && self.tag == DELayerPortTag::Anchor;
}

- (BOOL)includeInLayoutSystem
{
  return ((diamond::inspector::positionType(self) && self.tag == DELayerPortTag::PositionType) ||
          self.tag == DELayerPortTag::FlexMargin || self.tag == DELayerPortTag::FlexAlignSelf);
}

- (BOOL)isVisibleWithLayoutSystem:(BOOL)inLayoutSystem
           onRootLayerInComponent:(BOOL)onRootLayerInComponent
             absolutelyPositioned:(BOOL)absolutelyPositioned
                            bound:(BOOL)bound
{
  // Always show bound ports
  if (bound) {
    return YES;
  }

  // Do not apply layout system visibility rules on root layers in components, so that they can
  // all be bound/wired up for different uses of the component.
  if (onRootLayerInComponent) {
    return YES;
  }

  // If we are in a layout system and we shouldn't show this port (unless we are absolutely positioned)
  if ((inLayoutSystem && !absolutelyPositioned) && self.excludeFromLayoutSystem) {
    return NO;
  }
  // Port is only valid inside of a layout system
  if (!inLayoutSystem && self.includeInLayoutSystem) {
    return NO;
  }
  return YES;
}

- (BOOL)isEditableWithLayoutSystem:(BOOL)inLayoutSystem absolutelyPositioned:(BOOL)absolutelyPositioned
{
  if (self.tag == LayerPorts::Position) {
    return !inLayoutSystem || absolutelyPositioned;
  }
  return YES;
}

@end
