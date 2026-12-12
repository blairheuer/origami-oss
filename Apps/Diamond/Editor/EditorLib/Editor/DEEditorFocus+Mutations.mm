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

#import "DEEditorFocus+Mutations.h"

#import <Model/DETextAttributesModel.h>

@implementation DEEditorFocus (Mutations)

- (instancetype)focusWithSelectedPatches:(NSArray<NSNumber *> *)patches
{
  return [[DEEditorFocus alloc] initWithResponder:self.responder
                                           target:self.target
                                  selectedPatches:patches
                                     selectedPort:self.selectedPort
                            selectedPortComponent:self.selectedPortComponent
                              selectedCanvasState:self.selectedCanvasState
                                selectedTextRange:self.selectedTextRange
                                          context:self.context];
}

- (instancetype)focusByAddingPatches:(NSArray<NSNumber *> *)patches
{
  return [[DEEditorFocus alloc] initWithResponder:self.responder
                                           target:self.target
                                  selectedPatches:[(self.selectedPatches ?: @[]) arrayByAddingObjectsFromArray:patches]
                                     selectedPort:self.selectedPort
                            selectedPortComponent:self.selectedPortComponent
                              selectedCanvasState:self.selectedCanvasState
                                selectedTextRange:self.selectedTextRange
                                          context:self.context];
}

- (instancetype)emptySelectionWithSameResponder
{
  return [[DEEditorFocus alloc] initWithResponder:self.responder
                                           target:DEEditorFocusTargetNone
                                  selectedPatches:@[]
                                     selectedPort:DEIdentifierInvalid
                            selectedPortComponent:NSNotFound
                              selectedCanvasState:DEIdentifierInvalid
                                selectedTextRange:DEMaxRange
                                          context:nil];
}

@end
