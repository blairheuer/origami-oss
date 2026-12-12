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

#import <Model/DEPatchModel.h>

@class DEPortValuesManager;
@class DERendererInspector;
@class DEValue;

@protocol DEModelControllerBindingDataSource;
@protocol DEMainLookup;

@interface DEPatchContainer (ValuesForMovingLayers)

/*
 This function is to work out what port values need to be applied when moving layers into another group.
 This is useful to know the new layer coordinates when you move a layer to one group to another.
 @param layersToMove Layer ids that you want to move
 @param newParentId the id of the layers that you want to move the layers to
 @param rendererInspector to query absolute values in case of layout. ex We need to translate Auto to a real value.
 @param bindingDataSource to query if any of the updated ports has bindings, in which case we should not update.
 @param portValuesManager The port values manager instance in case we need to read port values
 @return Port values that need to be updated when moving sublayers occur. For example new position values when moving to new groups
 */
- (NSDictionary<NSNumber *, DEValue *> *)updatedValuesForMoving:(NSArray<NSNumber *> *const)layersToMove
                                                       toParent:(DEIdentifier)newParentId
                                              rendererInspector:(DERendererInspector *)rendererInspector
                                              bindingDataSource:
                                                (id<DEModelControllerBindingDataSource> const)bindingDataSource
                                              portValuesManager:(DEPortValuesManager *)portValuesManager
                                                     mainLookup:(id<DEMainLookup>)mainLookup;
@end
