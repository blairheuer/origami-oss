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

#import <unordered_map>

#import <Foundation/Foundation.h>

#import <Model/DEIdentifier.h>
#import <Utils/DDefines.h>

@class DELayerHierarchy;
@class DELayerHierarchyEdit;
@class DEPatchGraph;
@class DEPatchInstance;
@class DEPatchContainer;

@protocol DEMainLookup;

NS_ASSUME_NONNULL_BEGIN

@interface DEFlattenedLayerHierarchyLayer : NSObject

@property (nonatomic, readonly) NSNumber *identifier;

/// Whether this layer has masked layers
@property (nonatomic, readonly) BOOL isMask;
/// Wether this layer is being masked
@property (nonatomic, assign) BOOL hasMask;

/// Contains the parent of this layer, if any.
@property (nullable, nonatomic, weak) DEFlattenedLayerHierarchyLayer *parent;
/// Contains a mixed of masked layers and sublayers. First the masked layers of a given child followed by the actual child, repeat for every child
@property (nonatomic, copy) NSMutableArray<DEFlattenedLayerHierarchyLayer *> *sublayers;
/// Contains only the masked layers
@property (nonatomic, copy) NSMutableArray<DEFlattenedLayerHierarchyLayer *> *maskedLayers;
/// Contains the layer that is masking this layer, if any.
@property (nullable, nonatomic, weak) DEFlattenedLayerHierarchyLayer *maskingLayer;
/// The underlaying patch of this layer
@property (nonatomic, copy) DEPatchInstance *patch;
/// Whether this layer can contain other layers
@property (nonatomic, assign) BOOL canContainChildLayers;
/// Whether this layer should contain a virtual subLayer
@property (nonatomic, assign) BOOL shouldContainVirtualSublayer;
/// Whether this layer is locked or not
@property (nonatomic, getter=isLocked, assign) BOOL locked;
/// Whether we want to display debug info such as the layer id.
@property (nonatomic, assign) BOOL showDebugInfo;

- (void)enumerateChildren:(void (^)(DEFlattenedLayerHierarchyLayer *_Nonnull child,
                                    DEFlattenedLayerHierarchyLayer *_Nonnull parent,
                                    DEFlattenedLayerHierarchyLayer *_Nullable maskedBy,
                                    BOOL *_Nonnull stop))visitor;

@end

@interface DEFlattenedLayerHierarchyModel : NSObject

D_INIT_AND_NEW_UNAVAILABLE

- (instancetype)initWithLayerHierarchyModel:(DELayerHierarchy *)layerHierarchy
                                 patchGraph:(DEPatchGraph *)patchGraph
                               lockedLayers:(NSSet<NSNumber *> *)lockedLayers
                                 mainLookup:(id<DEMainLookup>)mainLookup NS_DESIGNATED_INITIALIZER;

+ (instancetype)empty;

- (nullable DEFlattenedLayerHierarchyLayer *)layerWithIdentifier:(NSNumber *)layerIdentifier;

- (NSArray<DEFlattenedLayerHierarchyLayer *> *)layersWithPrototypes:(NSSet<NSString *> *)prototypes;

@property (nonatomic, copy) DEFlattenedLayerHierarchyLayer *layer;

/// The original layer hierarchy, reversed
@property (nonatomic, readonly) DELayerHierarchy *layerHierarchy;

@end

@interface DEFlattenedLayerHierarchyModel (Mutations)
/**
 This method takes an edit script for the original DELayer, transforms it to apply to the this Flattened model and applies it in place.
 For each transformed edit, the block parameter gets called

 @param editScript the edit script computed to the the original DELayer
 @param currentContainer the updated currentContainer. It's layerHierarchy gets reversed and stored in the layerHierarchy property
 @param mainLookup a means to find the mains of all the instances inside this layer hierarchy
 @param block a block that will be called for each transformed action

 */
- (void)applyEditScript:(NSArray<DELayerHierarchyEdit *> *)editScript
   withCurrentContainer:(DEPatchContainer *)currentContainer
             mainLookup:(id<DEMainLookup>)mainLookup
                   each:(void (^)(DELayerHierarchyEdit *))eachBlock;
@end

NS_ASSUME_NONNULL_END
