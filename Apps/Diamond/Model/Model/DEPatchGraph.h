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
#import <Model/DEIdentifierMap.h>

@class DComponentReference;
@class DEConnectionModel;
@class DEPatchInstance;
@class DEPortModel;

@protocol DEPatchMain;

NS_ASSUME_NONNULL_BEGIN

typedef void (^DEPatchGraphFoundPortBlock)(DEPortModel *port, DEPatchInstance *owner, BOOL isInput, NSUInteger idx);

@interface DEPatchGraph : NSObject <NSCopying, DECopyingByRemappingIdentifiers>

+ (instancetype)patchGraphWithPatches:(NSArray<DEPatchInstance *> *)patches
                          connections:(NSArray<DEConnectionModel *> *)connections;
+ (instancetype)empty;

@property (nonatomic, readonly, copy) NSArray<DEConnectionModel *> *connections;
@property (nonatomic, readonly, copy) NSArray<DEPatchInstance *> *patches;

- (nullable DEPatchInstance *)findPatchWithIdentifier:(DEIdentifier)patch;

/// Find patches non-recursively with specified identifiers
/// Returns an array ordered the same as the input identifiers
- (NSArray<DEPatchInstance *> *)findPatchesWithIdentifiers:(NSArray<NSNumber *> *)identifiers;

- (nullable DEConnectionModel *)findConnectionToInputPort:(DEIdentifier)portIdentifier;

- (NSArray<DEConnectionModel *> *)findConnectionsFromOutputPort:(DEIdentifier)portIdentifier;

/// Returns whether any connection exists from the output port.
- (BOOL)hasConnectionFromOutputPort:(DEIdentifier)portIdentifier;

/// Returns the count of connections from the output port.
- (NSUInteger)countConnectionsFromOutputPort:(DEIdentifier)portIdentifier;

- (void)enumerateConnectionsFromOutputPort:(DEIdentifier)portIdentifier
                                 withBlock:(void(NS_NOESCAPE ^)(DEConnectionModel *obj, BOOL *stop))block;

// TODO: Once we have normalized componens in the Editor, there shouldn't be a need for this method, and should be removed.
- (nullable DEPatchInstance *)findPatchRecursivelyWithIdentifier_DO_NOT_USE:(DEIdentifier)patch;

- (NSArray<DEConnectionModel *> *)inboundConnections;

- (NSArray<DEConnectionModel *> *)inboundConnectionsForSubpatches:(NSArray<NSNumber *> *)patchIdentifiers;

- (NSArray<DEConnectionModel *> *)outboundConnectionsForSubpatches:(NSArray<NSNumber *> *)patchIdentifiers;

/// Given a set of patches this will return any connection that both comes from and goes to a patch in that set.
/// Connections that only half go to a patch in the set will be excluded.
- (NSArray<DEConnectionModel *> *)connectionsBetweenPatches:(NSArray<NSNumber *> *)patchIdentifiers;

/**
 Finds all the instance directly contained in this PatchGraph that instances of the given main.

 Note: it does not find instances recursively.
 */
- (NSArray<DEPatchInstance *> *)findAllInstancesOfMain:(id<DEPatchMain>)main;

/**
 Finds all the instances directly contained in this PatchGraph that instances of the given the main reference uuid.

 Note: it does not find instances recursively.
 */
- (NSArray<DEPatchInstance *> *)findAllInstancesOfMainComponentReference:(DComponentReference *)componentReference;

- (instancetype)modelWithConnections:(NSArray<DEConnectionModel *> *)connections;
- (instancetype)modelWithPatches:(NSArray<DEPatchInstance *> *)patches;

/// Adds the connections and subpatches from the receiving patch graph into the current.
- (instancetype)modelByMergingPatchGraph:(DEPatchGraph *)graph;

/// Find a port in the subpatches.
/// @param portID The identifier of the port you are trying to find.
/// @param block This will be called on the port, if found, providing extra context on it.
- (void)findPortWithIdentifier:(DEIdentifier)portID withFoundBlock:(DEPatchGraphFoundPortBlock)block;

/// Find ports in the subpatches.
/// @param portIDs The identifiers of the ports you are trying to find.
/// @param block This will be called on each found port, providing extra context on it.
- (void)findPortsWithIdentifiers:(NSArray<NSNumber *> *)portIDs withFoundBlock:(DEPatchGraphFoundPortBlock)block;

@end

NS_ASSUME_NONNULL_END
