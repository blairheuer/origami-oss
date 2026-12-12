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

#import <Model/DEIdentifier.h>
#import <Utils/DPair.h>

@class DEPatchInstance;
@class DEPortModel;

/**
 Anything conforming to this feature should be able to create bindings (including patches)
 */
@protocol DEEditorFeatureBindings <NSObject>

- (void)addLayerInteraction:(DEIdentifier)patchId
             patchPrototype:(NSString *)patchPrototype
                  component:(NSInteger)componentIndex;
- (void)addLayerBindingForPort:(DEPortModel *)layerPort onLayerPatch:(DEPatchInstance *)layerPatch;
- (void)addLayerBindingForPort:(DEPortModel *)layerPort
                     component:(NSUInteger)component
                  onLayerPatch:(DEPatchInstance *)layerPatch;
- (void)removeLayerBindingForPort:(DEPortModel *)layerPort onLayerPatch:(DEPatchInstance *)layerPatch;
- (void)removeLayerBindingForPort:(DEPortModel *)layerPort
                        component:(NSUInteger)component
                     onLayerPatch:(DEPatchInstance *)layerPatch;
- (void)addOutputBindingForPort:(DEPortModel *)layerPort onLayerPatch:(DEPatchInstance *)layerPatch;

/**
 Binds multiple ports at the same time - which ensures the binding patches are positioned nicely

 @param layerPorts A map of ports to bind to the patch that contains the port. The same patch can be in here multiple times with different ports
 */
- (void)addLayerBindingForPorts:(NSArray<DPair<DEPortModel *, DEPatchInstance *> *> *)layerPorts;
- (void)removeLayerBindingForPorts:(NSArray<DPair<DEPortModel *, DEPatchInstance *> *> *)layerPorts;

/**
 Binds multiple ports at the same time to the specified component - which ensures the binding patches are positioned nicely.
 We don't support creating multiple bindings for multiple components at the same time, just multiple bindings to the same component

 @param layerPorts A map of ports to bind to the patch that contains the port. The same patch can be in here multiple times with different ports
 @param component The component to bind to or NSNotFound - in which case we will bind to the whole port.
 */
- (void)addLayerBindingForPorts:(NSArray<DPair<DEPortModel *, DEPatchInstance *> *> *)layerPorts
                      component:(NSUInteger)component;
- (void)removeLayerBindingForPorts:(NSArray<DPair<DEPortModel *, DEPatchInstance *> *> *)layerPorts
                         component:(NSUInteger)component;

@end
