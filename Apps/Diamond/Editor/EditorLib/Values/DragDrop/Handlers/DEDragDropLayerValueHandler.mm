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

#import "DEDragDropLayerValueHandler.h"

#import <EditorLib/DEDragDropValueView.h>
#import <EditorUtils/DEDragTypes.h>
#import <Model/DEValue.h>

@implementation DEDragDropLayerValueHandler

- (void)configureDropForView:(DEDragDropValueView *)view
{
  [view registerForDraggedTypes:@[ DEDragTypeLayers ]];
}

- (BOOL)validatePotentialDragDrop:(id<NSDraggingInfo>)dragInfo forView:(DEDragDropValueView *)view
{
  NSArray<NSNumber *> *const layers = [dragInfo.draggingPasteboard propertyListForType:DEDragTypeLayers];
  return layers.count == 1;
}

- (nullable DEValue *)getValueFromDrop:(id<NSDraggingInfo>)dragInfo onView:(DEDragDropValueView *)view
{
  NSArray<NSNumber *> *const layers = [dragInfo.draggingPasteboard propertyListForType:DEDragTypeLayers];
  NSNumber *const firstWrappedIdentifier = layers.firstObject;
  if (firstWrappedIdentifier != nil) {
    return [DEValue valueWithUnstructured:firstWrappedIdentifier];
  }
  return nil;
}

@end
