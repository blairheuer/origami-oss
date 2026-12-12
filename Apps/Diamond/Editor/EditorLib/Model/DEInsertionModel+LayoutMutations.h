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

#import <EditorModel/DEInsertionModel.h>

@class DEPatchInstance;
@class DEPortBindingsState;

@protocol DECanvasPropertyValuesInterface;

@interface DEInsertionModel (LayoutMutations)

// Takes a group and enables/disables layout.
// Based on its children it tries to figure out the best layout properties to minimize the visual changes
//
// allowSizeUpdates should be false if we want to keep the current size of the group, instead of trying to use Auto.
- (DEInsertionModel *)smartLayout:(BOOL)enable
                          onGroup:(DEPatchInstance *const)groupLayer
          propertyValuesInterface:(id<DECanvasPropertyValuesInterface>)propertyValuesInterface
                    bindingsState:(DEPortBindingsState *const)bindingsState
                 allowSizeUpdates:(BOOL)allowSizeUpdates;

@end
