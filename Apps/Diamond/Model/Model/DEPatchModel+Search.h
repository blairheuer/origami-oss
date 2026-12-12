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
#import <Model/DEPatchModel.h>

typedef NS_OPTIONS(NSUInteger, DEPatchModelConnectionType) {
  DEPatchModelConnectionTypeInbound = 1UL << 0,
  DEPatchModelConnectionTypeOutbound = 1UL << 1,
  DEPatchModelConnectionTypeBoth = DEPatchModelConnectionTypeInbound | DEPatchModelConnectionTypeOutbound,
};

@class DEConnectionModel;
@class DEPatchPrototypeNameLookup;
@class DEPortModel;
@class DETypeInfo;
@class DEValue;
@class DEWirelessBroadcastState;

@protocol DEPortValueReader;

NS_ASSUME_NONNULL_BEGIN
@interface DEPatchInstance (Search)

- (NSDictionary<NSNumber *, DEPortModel *> *)findPortsWithTags:(NSSet<NSNumber *> *)tags
                                                    portSource:(DEPatchModelConnectionType)portSource;

// Non-recursively find a port
- (nullable DEPortModel *)findInputPort:(DEIdentifier)port;
- (nullable DEPortModel *)findOutputPort:(DEIdentifier)port;

- (nullable DEPortModel *)findInputPortWithName:(NSString *)name;
- (nullable DEPortModel *)findInputPortWithName:(NSString *)name category:(NSString *)category;
- (nullable DEPortModel *)findOutputPortwithName:(NSString *)name;

- (nullable DEPortModel *)findInputPortWithTag:(DEIdentifier)tag;
- (nullable DEPortModel *)findOutputPortWithTag:(DEIdentifier)tag;

// Finds the Enabled input port by tag, returns nil if not present.
- (nullable DEPortModel *)findEnabledPort;

- (nullable DEPortModel *)firstVisibleInputPort;
- (nullable DEPortModel *)firstVisibleOutputPort;

- (nullable DEPortModel *)valuePortForBindingPatchOrCombiner;
- (nullable DEPortModel *)startValuePortForBindingPatchOrCombiner;

- (DEIdentifier)firstInputPortID;
- (DEIdentifier)firstOutputPortID;

- (DEPortModel *)firstInputPortWithTypeInfo:(DETypeInfo *)typeInfo;
- (DEPortModel *)firstInputPortOfTypeLayer;

- (DEIdentifier)inputPortIDForTag:(DEIdentifier)tag;

- (DEIdentifier)outputPortIDForTag:(DEIdentifier)tag;

- (NSArray<DEPortModel *> *)allInputPortsOfTypeLayer;

// Finds the   first visible port that best matches the type/subtype in the type info. Prefers an exact
// type/subtype match, then falls back to a type match, and finally falls back to the first visible.
- (DEPortModel *)bestInputPortForConnectionWithTypeInfo:(DETypeInfo *)typeInfo;
- (DEPortModel *)bestOutputPortForConnectionWithTypeInfo:(DETypeInfo *)typeInfo;

// Finds the best port to pass a connection through the patch. Looks for a port that specifies the
// provided port as its passthrough and falls back to matching based on typeInfo as above.
- (DEPortModel *)bestInputPortToPassthroughToOutputPort:(DEPortModel *)outputPort;
- (DEPortModel *)bestOutputPortToPassthroughToInputPort:(DEPortModel *)inputPort;
@end

@interface DEPatchContainer (Search)

// Non-recursively find a port
- (nullable DEPortModel *)findInputPort:(DEIdentifier)port;
- (nullable DEPortModel *)findOutputPort:(DEIdentifier)port;

- (nullable DEPortModel *)findInputPortWithName:(NSString *)name;
- (nullable DEPortModel *)findInputPortWithName:(NSString *)name category:(NSString *)category;
- (nullable DEPortModel *)findOutputPortwithName:(NSString *)name;

- (nullable DEPortModel *)findInputPortWithTag:(DEIdentifier)tag;
- (nullable DEPortModel *)findOutputPortWithTag:(DEIdentifier)tag;

// Finds the Enabled input port by tag, returns nil if not present.
- (nullable DEPortModel *)findEnabledPort;

- (nullable DEPortModel *)firstVisibleInputPort;
- (nullable DEPortModel *)firstVisibleOutputPort;

- (nullable DEPortModel *)valuePortForBindingPatchOrCombiner;
- (nullable DEPortModel *)startValuePortForBindingPatchOrCombiner;

- (DEIdentifier)firstInputPortID;
- (DEIdentifier)firstOutputPortID;

- (DEPortModel *)firstInputPortWithTypeInfo:(DETypeInfo *)typeInfo;
- (DEPortModel *)firstInputPortOfTypeLayer;

// Non-recursively find a connection
- (nullable DEConnectionModel *)findConnectionToInputPort:(DEIdentifier)portIdentifier;
- (NSArray<DEConnectionModel *> *)findConnectionsFromOutputPort:(DEIdentifier)portIdentifier;

- (BOOL)isInputPortBound:(DEIdentifier)portId;

// If there is a connection from one of our input ports to the given subpatch port, return it
- (DEConnectionModel *)inboundConnectionToSubpatchPort:(DEIdentifier)subpatchPort;

// If there is a connection to one of our output ports to the given subpatch port, return it.
// It is disallowed by convention contract for there to be multiple outbound connections from a splitter acting as an output port binding
- (nullable DEConnectionModel *)outboundConnectionFromSubpatchPort:(DEIdentifier)subpatchPort;

- (BOOL)childIsGroupInput:(DEPatchInstance *)child;
- (BOOL)childIsGroupOutput:(DEPatchInstance *)child;

- (nullable __kindof DEPatchInstance *)findPatchWithIdentifier:(DEIdentifier)patch;
// Non recursive search to find an instance.
- (nullable DEPatchInstance *)findFirstInstancePassingTest:(BOOL (^)(DEPatchInstance *instance))filter;

/// @see -[DEPatchGraph findPortWithIdentifier:withFoundBlock:];
- (void)findPortIdentifier:(DEIdentifier)portIdentifier
                 withBlock:(void (^)(DEPortModel *port, DEPatchInstance *owner, BOOL isInput, NSUInteger idx))block;
/// @see -[DEPatchGraph findPortsWithIdentifiers:withFoundBlock:];
- (void)findPortIdentifiers:(NSArray<NSNumber *> *)portIdentifiers
                  withBlock:(void (^)(DEPortModel *port, DEPatchInstance *owner, BOOL isInput, NSUInteger idx))block;
/// Thin wrapper of the above `findPortIdentifier` for just getting the patch without block semantics
- (nullable DEPatchInstance *)findPatchForPortIdentifier:(DEIdentifier)portIdentifier;

- (nullable DEPatchInstance *)publishedPortPatchForPortModel:(DEPortModel *)model;

/// Method to check if a global broadcaster has any outgoing connections to a global wireless receiver or global proxy port.
- (BOOL)globalBroadcasterHasOutgoingConnectionInContainer:(DEPatchInstance *)broadcaster;

/// Checks if a patch has a static port value that references a layerID within the selection.
- (BOOL)instance:(DEPatchInstance *)instance
  hasStaticValueReference:(DIdentifierDictionary<DEValue *> *)portValues
    toAnyLayerInSelection:(NSSet<NSNumber *> *)selection;

/// Enumerates all ports that have a static value that references a layerID.
- (void)enumerateLayerPorts:(void (^NS_NOESCAPE)(const DEIdentifier layerID, DEPortModel *port))enumerateBlock
               fromInstance:(DEPatchInstance *)instance
   withStaticValueReference:(DIdentifierDictionary<DEValue *> *)portValues;

// Rename helpers
- (nullable DEPortModel *)parentPortRepresentedByPublishedPortPatch:(DEPatchInstance *)patch;

- (NSArray<DEPatchInstance *> *)findLayersWithLocalComponentPrefixAndQuery:(NSString *)query;
- (NSArray<DEPatchInstance *> *)findLayersMatchingPrototypes:(NSArray<NSString *> *)prototypes
                                                    andQuery:(NSString *)query;
- (NSArray<DEPatchInstance *> *)findLayersMatchingPrototype:(NSString *)prototype andQuery:(NSString *)query;
- (NSArray<DEPatchInstance *> *)findLayersMatchingSearchQuery:(NSString *)searchQuery;

- (NSArray<DEPatchInstance *> *)findSubpatchesMatchingSearchQuery:(NSString *)searchQuery
                                              prototypeNameLookup:(DEPatchPrototypeNameLookup *)nameLookup
                                           wirelessBroadcastState:(DEWirelessBroadcastState *)wirelessBroadcastState;

- (nullable DEPatchInstance *)findSublayerContainer;

/// Returns a virtual sublayer within the current container if present
- (nullable DEPatchInstance *)findVirtualSublayer;
/**
 Returns whether we can toggle enabled in any of the given layers
 */
- (BOOL)canToggleEnabledInLayers:(NSArray<NSNumber *> *)layers;

/**
 Returns the expected value for the enabled port if we were to toggle enabled in the given layers
 */
- (BOOL)expectedResultForTogglingEnabledInLayers:(NSArray<NSNumber *> *)layers
                                 portValueReader:(id<DEPortValueReader>)portValueReader;

/// Find patches non-recursively with specified identifiers
/// Returns an array ordered the same as the input identifiers
- (NSArray<DEPatchInstance *> *)findPatchesWithIdentifiers:(NSArray<NSNumber *> *)identifiers;

- (nullable DEPatchInstance *)findLayerPatchWithIdentifier:(DEIdentifier)layerId;

/// Find patches non-recursively with specified identifiers
/// Returns an array ordered the same as the input identifiers
- (NSArray<DEPatchInstance *> *)findLayerPatchesWithIdentifiers:(NSArray<NSNumber *> *)layerIds;

/// Finds all instances with the given prototype. Searches current patch and subpatches only.
- (NSArray<DEPatchInstance *> *)findAllInstancesOfPrototypeInGraph:(NSString *)prototype;

@end

@interface DEComponent (Search)

/**
 Finds the layer that this port is bounded to inside the component, this will start traveling from the published port patch and visit patches until it finds the layer patch.
 It will only visit a patch if the the previous visted patch has one output, and there was only one output connection.
 This should ONLY be called on layer components!
 */
- (nullable DEPatchInstance *)findBoundedLayerForComponentInputPort:(DEIdentifier)inputPortID;

@end

NS_ASSUME_NONNULL_END
