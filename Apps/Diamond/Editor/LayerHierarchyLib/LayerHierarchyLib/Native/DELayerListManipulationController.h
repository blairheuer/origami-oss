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

#import <Foundation/Foundation.h>

#import <Model/DEIdentifier.h>
#import <Utils/DDefines.h>

@protocol DEModelControllerBindingDataSource;

@class DEEditor;
@class DEFlattenedLayerHierarchyModel;
@class DEPortValuesManager;
@class DERendererInspector;

NS_ASSUME_NONNULL_BEGIN

@interface DELayerListManipulationController : NSObject

D_INIT_AND_NEW_UNAVAILABLE

- (instancetype)initWithEditor:(DEEditor *)editor
             portValuesManager:(DEPortValuesManager *)portValuesManager
             bindingDataSource:(id<DEModelControllerBindingDataSource> const)bindingDataSource
  NS_DESIGNATED_INITIALIZER;

@property (nonatomic, weak) DERendererInspector *rendererInspector;

#pragma mark - Rearranging

- (void)moveLayers:(NSArray<NSNumber *> *)layers
       toParentLayer:(NSNumber *)parentLayer
             atIndex:(NSInteger)childIndex
  flattenedHierarchy:(DEFlattenedLayerHierarchyModel *)flattenedHierarchy;

#pragma mark - Renaming

- (void)renameLayer:(DEIdentifier)layer toTitle:(NSString *)title;

#pragma mark - Locking

- (void)setLayer:(DEIdentifier)layerIdentifier locked:(BOOL)locked;
- (void)setLayers:(NSArray<NSNumber *> *)layerIdentifiers locked:(BOOL)locked;

- (BOOL)isLayerLocked:(DEIdentifier)layerIdentifier;

#pragma mark - Enabling

- (void)setLayer:(DEIdentifier)layerIdentifier enabled:(BOOL)enabled;
- (void)setLayers:(NSArray<NSNumber *> *)layerIdentifiers enabled:(BOOL)enabled;

- (BOOL)isLayerEnabled:(DEIdentifier)layerIdentifier;

@end

NS_ASSUME_NONNULL_END
