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

NS_ASSUME_NONNULL_BEGIN

@class DEDeviceInfo;
@class DEPatchLibrary;
@class DEPortBindingsState;
@class DERendererInspector;

@protocol DEMainLookup;

// Category to help with grouping layers, determining correct size, position etc
@interface DEInsertionModel (LayerGroupingMutations)

- (DEInsertionModel *)groupLayers:(NSArray<NSNumber *> *)layerIds
                           device:(DEDeviceInfo *const)device
                     patchLibrary:(DEPatchLibrary *)patchLibrary
                  graphPortValues:(NSDictionary<NSNumber *, DEValue *> *)graphPortValues
                    bindingsState:(DEPortBindingsState *)bindingsState
                rendererInspector:(DERendererInspector *)rendererInspector
                   fitToContainer:(BOOL)fitToContainer
                skipRepositioning:(BOOL)skipRepositioning
                     enableLayout:(BOOL)enableLayout
                       mainLookup:(nullable id<DEMainLookup>)mainLookup;
@end

NS_ASSUME_NONNULL_END
