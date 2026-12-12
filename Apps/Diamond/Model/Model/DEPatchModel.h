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

#import <Model/DComponentReference.h>
#import <Model/DEIdentifiable.h>
#import <Model/DEIdentifier.h>
#import <Model/DEIdentifierMap.h>
#import <Model/DEPatchGraph.h>
#import <Model/DEPatchType.h>
#import <Model/DIdentifierMutableDictionary.h>
#import <Utils/DDefines.h>

NS_ASSUME_NONNULL_BEGIN

@class DEBuiltinInstance;
@class DEComponentInstance;
@class DEConnectionModel;
@class DELayerHierarchy;
@class DEPatchEditorData;
@class DEPatchInstance;
@class DEPortModel;
@class DEResourceInfo;
@class DEValue;

/*
 For now, DEPatchModel is like the NSObject of patches. It can be used anywhere you aren't sure what type
 of patch you are using. We are migrating all usages to either DEPatchContainer or DEPatchInstance. Eventually,
 DEPatchModel will be deleted and the use of the more specific class will be required.
 */
@interface DEPatchModel : NSObject <NSCopying, DEIdentifiable, DECopyingByRemappingIdentifiers>

@property (nonatomic, readonly) DEIdentifier identifier;
@property (nonatomic, readonly) DEIdentifier builtin;
@property (nonatomic, readonly, copy) NSString *prototype;
@property (nonatomic, readonly, copy) DComponentReference *componentReference;
@property (nonatomic, readonly) DEPatchType type;
@property (nonatomic, readonly, copy) NSString *name;
@property (nonatomic, readonly, copy) NSArray<DEPortModel *> *inputs;
@property (nonatomic, readonly, copy) NSArray<DEPortModel *> *outputs;
@property (nonatomic, readonly, copy) DEPatchGraph *patchGraph;
@property (nonatomic, readonly, copy) NSArray<DEPatchModel *> *subpatches
  __attribute__((deprecated("Use patchGraph.patches instead.")));
@property (nonatomic, readonly, copy) NSArray<DEConnectionModel *> *connections
  __attribute__((deprecated("Use patchGraph.connections instead.")));
@property (nullable, nonatomic, readonly, copy) DELayerHierarchy *layerHierarchy;
@property (nullable, nonatomic, readonly, copy) DEPatchEditorData *editorData;
@property (nullable, nonatomic, readonly, copy) NSArray<NSString *> *replaceableBuiltins;
/// This property tells the serializer that this patch should not be serialized.
@property (nonatomic, readonly) BOOL isPatchEphemeral;

D_INIT_AND_NEW_UNAVAILABLE

- (instancetype)initWithIdentifier:(DEIdentifier)identifier
                           builtin:(DEIdentifier)builtin
                         prototype:(NSString *)prototype
                componentReference:(DComponentReference *)componentReference
                              type:(DEPatchType)type
                              name:(NSString *)name
                            inputs:(NSArray<DEPortModel *> *)inputs
                           outputs:(NSArray<DEPortModel *> *)outputs
                        patchGraph:(nullable DEPatchGraph *)patchGraph
                    layerHierarchy:(nullable DELayerHierarchy *)layerHierarchy
                        editorData:(nullable DEPatchEditorData *)editorData
               replaceableBuiltins:(nullable NSArray<NSString *> *)replaceableBuiltins
                  isPatchEphemeral:(BOOL)isPatchEphemeral NS_DESIGNATED_INITIALIZER;

+ (instancetype)modelWithIdentifier:(DEIdentifier)identifier
                            builtin:(DEIdentifier)builtin
                          prototype:(NSString *)prototype
                 componentReference:(DComponentReference *)componentReference
                               type:(DEPatchType)type
                               name:(NSString *)name
                             inputs:(NSArray<DEPortModel *> *)inputs
                            outputs:(NSArray<DEPortModel *> *)outputs
                         patchGraph:(nullable DEPatchGraph *)patchGraph
                     layerHierarchy:(nullable DELayerHierarchy *)layerHierarchy
                         editorData:(nullable DEPatchEditorData *)editorData
                replaceableBuiltins:(nullable NSArray<NSString *> *)replaceableBuiltins
                   isPatchEphemeral:(BOOL)isPatchEphemeral;

@end

/**
 A DEPatchMain is something that has inputs, outputs and can be instantiated.
 It also has an identifier and prototype.
 */
@protocol DEPatchMain <NSObject, DEIdentifiable>

@property (nonatomic, readonly, copy) NSString *prototype;
@property (nonatomic, readonly, copy) DComponentReference *componentReference;
@property (nonatomic, readonly) DEPatchType type;
@property (nonatomic, readonly, copy) NSString *name;
@property (nonatomic, readonly, copy) NSArray<DEPortModel *> *inputs;
@property (nonatomic, readonly, copy) NSArray<DEPortModel *> *outputs;
@property (nonatomic, readonly, copy) DEPatchEditorData *editorData;
@property (nullable, nonatomic, readonly, copy) NSArray<NSString *> *replaceableBuiltins;
/// This property tells the serializer that this patch should not be serialized.
@property (nonatomic, readonly) BOOL isPatchEphemeral;

- (DEPatchInstance *)newInstanceWithIdentifier:(DEIdentifier)instanceIdentifier;

/**
 This is exposed so that in a non-normalized world we can take the static values of a
 main component and remap them for the instance. It shouldn't be needed in a normalized
 world.
 TODO: Delete this
 */
- (DIdentifierDictionary<DEValue *> *)staticValuesForInstance:(DEIdentifier)instanceID;

@end

/**

 This is an abstract class, do not instantiate directly.

 A DEPatchContainer is either the root of the prototype or a main component.
 */
@interface DEPatchContainer : DEPatchModel <DEIdentifiable, DECopyingByRemappingIdentifiers>
D_INIT_AND_NEW_UNAVAILABLE

/// Returns whether the container is the root.
- (BOOL)isRoot;

- (NSArray<DEPatchInstance *> *)findAllInstancesOfMain:(id<DEPatchMain>)main;

- (NSSet<NSString *> *)prototypesOfDirectComponentDependencies;

@end

/**
 A DERoot represents a runnable prototype, you can think of it as the main() function
 of a DEComposition. As such, there is only one DERoot in a DEComposition.

 It has a patchGraph and a layer hierarchy but it doesn't have inputs or outputs

 @see DEComposition
 */
@interface DERoot : DEPatchContainer

/// Creates a new root model. If patchGraph or layerHierarchy are nil, will use an empty model.
+ (instancetype)rootWithIdentifier:(DEIdentifier)identifier
                        patchGraph:(nullable DEPatchGraph *)patchGraph
                    layerHierarchy:(nullable DELayerHierarchy *)layerHierarchy;

/// Returns whether the container is the root.
- (BOOL)isRoot;

@property (nonatomic, readonly, copy) DComponentReference *componentReference NS_UNAVAILABLE;
@property (nonatomic, readonly, copy) NSArray<DEPortModel *> *inputs NS_UNAVAILABLE;
@property (nonatomic, readonly, copy) NSArray<DEPortModel *> *outputs NS_UNAVAILABLE;

@end

/**
 A DEComponent represents a reusable component. It has inputs, outputs, a layerHierarchy and a patchGraph
 */
@interface DEComponent : DEPatchContainer

/// Generate the prototype for a new local component.
+ (NSString *)generateComponentPrototypeWithIdentifier:(DEIdentifier)identifier;

/// Generate the prototype for a new Virtual sublayer component.
+ (NSString *)generateVirtualSublayerPrototypeWithIdentifier:(DEIdentifier)identifier;

/// Creates and returns a virtual sublayer local component with a unique prototype using the prefix DEPatchPrototypeVirtualSublayerPrefix
+ (instancetype)virtualSublayerComponent;

/// Creates a new instance of this Component Main with the given identifier
/// Note: this is re-declare so that we can specify the more specific return type
- (DEComponentInstance *)newInstanceWithIdentifier:(DEIdentifier)instanceIdentifier;

/// Whether this is considered a local component based on the prototype prefix.
@property (nonatomic, readonly) BOOL isLocalComponent;

/// Whether this is considered a virtual sublayer component based on the prototype prefix.
@property (nonatomic, readonly) BOOL isVirtualLayerComponent;

/// Returns the identifier of the sublayer container (if one is present inside this component)
/// inside the given instance. We need to find a way to not expose this tho.
- (DEIdentifier)sublayerContainerIdentifierInInstanceIfAny:(DEComponentInstance *)instance;

@end

/**
 A DEBuiltin represents a concept that comes with Origami e.g. Rectangle, Splitter, Group.

 It doesn't have a layerHierarchy, subpatches, etc as all this things, if applicable, are represented
 in code in the Engine.

 It does have inputs and outputs.
 */
@interface DEBuiltin : DEPatchModel <DEPatchMain>
@property (nonatomic, readonly, copy) DComponentReference *componentReference NS_UNAVAILABLE;
@property (nonatomic, readonly, copy) DEPatchGraph *patchGraph NS_UNAVAILABLE;
@property (nonatomic, readonly, copy) NSArray<DEPatchModel *> *subpatches NS_UNAVAILABLE;
@property (nonatomic, readonly, copy) NSArray<DEConnectionModel *> *connections NS_UNAVAILABLE;
@property (nonatomic, readonly, copy) DELayerHierarchy *layerHierarchy NS_UNAVAILABLE;

/// Creates a new instance of this Builtin Main with the given identifier
/// Note: this is re-declare so that we can specify the more specific return type
- (DEBuiltinInstance *)newInstanceWithIdentifier:(DEIdentifier)instanceIdentifier;

@end

/**
 This is an abstract class, do not instantiate directly.

 A DEPatchInstance is a subpatch in a DEPatchContainer. They are the patches which make up the prototype or component.
 */
@interface DEPatchInstance : DEPatchModel <DEIdentifiable, DECopyingByRemappingIdentifiers>

D_INIT_AND_NEW_UNAVAILABLE

@property (nonatomic, readonly, copy) DELayerHierarchy *layerHierarchy
  __attribute__((deprecated("Use this property on DEPatchContainer instead.")));
@property (nonatomic, readonly, copy) DEPatchGraph *patchGraph
  __attribute__((deprecated("Use this property on DEPatchContainer instead.")));
@property (nonatomic, readonly, copy) NSArray<DEPatchModel *> *subpatches
  __attribute__((deprecated("Use this property on DEPatchContainer instead.")));
@property (nonatomic, readonly, copy) NSArray<DEConnectionModel *> *connections
  __attribute__((deprecated("Use this property on DEPatchContainer instead.")));
@property (nonatomic, readonly, copy) NSArray<NSString *> *replaceableBuiltins NS_UNAVAILABLE;
@end

/**
 A DEComponentInstance represents a instance of a DEComponent.
 */
@interface DEComponentInstance : DEPatchInstance
@property (nonatomic, readonly, copy) DELayerHierarchy *layerHierarchy NS_UNAVAILABLE;
@property (nonatomic, readonly, copy) DEPatchGraph *patchGraph NS_UNAVAILABLE;
@property (nonatomic, readonly, copy) NSArray<DEPatchModel *> *subpatches NS_UNAVAILABLE;
@property (nonatomic, readonly, copy) NSArray<DEConnectionModel *> *connections NS_UNAVAILABLE;
@property (nonatomic, readonly, copy) NSArray<NSString *> *replaceableBuiltins NS_UNAVAILABLE;
@end

/**
A DEBuiltinInstance represents a instance of a DEBuiltin.
*/
@interface DEBuiltinInstance : DEPatchInstance
@property (nonatomic, readonly, copy) DComponentReference *componentReference NS_UNAVAILABLE;
@property (nonatomic, readonly, copy) DELayerHierarchy *layerHierarchy NS_UNAVAILABLE;
@property (nonatomic, readonly, copy) DEPatchGraph *patchGraph NS_UNAVAILABLE;
@property (nonatomic, readonly, copy) NSArray<DEPatchModel *> *subpatches NS_UNAVAILABLE;
@property (nonatomic, readonly, copy) NSArray<DEConnectionModel *> *connections NS_UNAVAILABLE;
@property (nonatomic, readonly, copy) NSArray<NSString *> *replaceableBuiltins NS_UNAVAILABLE;
@end

/**
 DEComponentAndValues is used for cases where a document component is "zipped up" for sending
 somewhere else along with its internal static values, such as when copy/pasting.

 All uses of DEPatchAndValues should be deleted or replaced with this class.

 The reason this exists is because a document component is constantly having its values edited. If
 DEComposition contained a DEComponentAndValues then it would need to update the values in
 both DEPortValuesManager and DEComposition.legacyDocumentComponents each time an edit happened, which we tried
 and it was very difficult to not get stale data with the two sources of truth. Someday we can try
 again and then get rid of the DEComponent class which doesn't have values with it.
 */
@interface DEComponentAndValues : NSObject <NSCopying, DEPatchMain>

D_INIT_AND_NEW_UNAVAILABLE

- (instancetype)initWithMain:(DEComponent *)main
                staticValues:(DIdentifierDictionary<DEValue *> *)staticValues
                   resources:(nullable DIdentifierDictionary<DEResourceInfo *> *)resources NS_DESIGNATED_INITIALIZER;

@property (nonatomic, readonly, copy) DEComponent *component;

@property (nonatomic, readonly, copy) DIdentifierDictionary<DEValue *> *staticValues;

@property (nullable, nonatomic, readonly, copy) DIdentifierDictionary<DEResourceInfo *> *resources;

/// Creates a new instance of this Component Main with the given identifier
/// Note: this is re-declare so that we can specify the more specific return type
- (DEComponentInstance *)newInstanceWithIdentifier:(DEIdentifier)instanceIdentifier;

/// Whether this is considered a local component based on the prototype prefix
@property (nonatomic, readonly) BOOL isLocalComponent;

/// Whether this is considered a virtual sublayer component based on the prototype prefix.
@property (nonatomic, readonly) BOOL isVirtualLayerComponent;

/// A set containing the prototypes of all the direct component dependencies of this component.
@property (nonatomic, readonly) NSSet<NSString *> *prototypesOfDirectComponentDependencies;

/// Returns the identifier of the sublayer container (if one is present inside this component)
/// inside the given instance. We need to find a way to not expose this tho.
- (DEIdentifier)sublayerContainerIdentifierInInstanceIfAny:(DEComponentInstance *)instance;

/// Whether all instances of this component can contain child layers
@property (nonatomic, readonly) BOOL canContainChildLayers;

@end

/**
 A DEExternalComponent is a main component that is define outside a given composition.

 A DEExternalComponent contains a single container, which is the external component itself and a set of
 dependencies. These dependencies may contain a set of DEComponents that the main container uses.

 Note: This is the equivalent of the old DEPatchAndValues, the main differences is that the instances
 used inside of this component have their mains bundled in.
 */
D_FINAL_CLASS
@interface DEExternalComponent : DEComponentAndValues <NSCopying, DEPatchMain>

D_INIT_AND_NEW_UNAVAILABLE

/// The constructor of the superclass is not available for external components. Use the designated
/// initializer instead.
- (instancetype)initWithMain:(DEComponent *)main
                staticValues:(DIdentifierDictionary<DEValue *> *)staticValues
                   resources:(nullable DIdentifierDictionary<DEResourceInfo *> *)resources NS_UNAVAILABLE;

- (instancetype)initWithContainer:(DEComponentAndValues *)container
               directDependencies:(NSDictionary<NSString *, DEExternalComponent *> *)directDependencies
  NS_DESIGNATED_INITIALIZER;

/// The convenience initializer let's you bundle the components in a DEComposition (local and external)
/// into a single DEExternalComponents with its direct dependencies
- (instancetype)initWithContainer:(DEComponentAndValues *)container
                localDependencies:(NSDictionary<NSString *, DEComponentAndValues *> *)localDependencies
             externalDependencies:(NSDictionary<NSString *, DEExternalComponent *> *)externalDependencies;

/// The main component, standalone, without dependencies
@property (nonatomic, readonly, copy) DEComponentAndValues *container;

/// The mains of instances used in the main component but not the transitive dependencies
/// The transitive dependencies are stored inside each direct dependency recursively.
@property (nonatomic, readonly, copy) NSDictionary<NSString *, DEExternalComponent *> *directDependencies;

/// All the resources of the main component including its dependencies.
@property (nonatomic, readonly) NSArray<DEResourceInfo *> *resourcesIncludingDependencies;

/// All the values of the main component including its dependencies.
@property (nonatomic, readonly) DIdentifierDictionary<DEValue *> *staticValuesIncludingDependencies;

typedef NS_ENUM(NSUInteger, DEExternalComponentDependencyTraversalNext) {
  DEExternalComponentDependencyTraversalKeepTraversing,
  DEExternalComponentDependencyTraversalSkipDependencies,
  DEExternalComponentDependencyTraversalStopTraversal,
};

- (void)enumerateAllDirectAndTransitiveDependencies:
  (DEExternalComponentDependencyTraversalNext (^)(DEExternalComponent *dep))visitor;

- (NSString *)debugDependencyTree;
@end

NS_ASSUME_NONNULL_END
