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

#import "DEPatchGraph.h"

#import <mutex>

#import <unordered_set>

#import <Model/DComponentReference+Mutations.h>
#import <Model/DEConnectionModel.h>
#import <Model/DEConnectionModel+CopyingByRemappingIdentifiers.h>
#import <Model/DEPatchModel.h>
#import <Model/DEPortModel.h>
#import <Model/DIdentifierMutableDictionary.h>
#import <Model/NSNumber+DEIdentifier.h>
#import <Utils/NSArray+DAdditions.h>
#import <folly/MapUtil.h>
#import <folly/container/F14Map.h>

NS_ASSUME_NONNULL_BEGIN

@implementation DEPatchGraph {
  DIdentifierDictionary<DEPatchInstance *> *_patchesById;
  std::mutex _patchesByIdLock;
}

- (instancetype)initWithPatches:(NSArray<DEPatchInstance *> *)patches
                    connections:(NSArray<DEConnectionModel *> *)connections
{
  self = [super init];
  if (self) {
    _patches = [patches copy] ?: @[];
    _connections = [connections copy] ?: @[];
  }
  return self;
}

- (DIdentifierDictionary<DEPatchInstance *> *)_patchesById
{
  std::lock_guard<std::mutex> g(_patchesByIdLock);
  if (!_patchesById) {
    _patchesById = [DIdentifierDictionary
      newUsingTemporaryMutableDictionary:^(DIdentifierMutableDictionary *_Nonnull scopedMutableDict) {
        [scopedMutableDict reserveCapacity:self->_patches.count];

        for (DEPatchInstance *p in self->_patches) {
          scopedMutableDict[p.identifier] = p;
        }
      }];
  }
  return _patchesById;
}

+ (instancetype)empty
{
  return [[DEPatchGraph alloc] initWithPatches:@[] connections:@[]];
}

+ (instancetype)patchGraphWithPatches:(NSArray<DEPatchInstance *> *)patches
                          connections:(NSArray<DEConnectionModel *> *)connections
{
  return [[DEPatchGraph alloc] initWithPatches:patches connections:connections];
}

- (instancetype)modelWithPatches:(NSArray<DEPatchInstance *> *)patches
{
  return [[DEPatchGraph alloc] initWithPatches:patches connections:self.connections];
}

- (instancetype)modelWithConnections:(NSArray<DEConnectionModel *> *)connections
{
  return [[DEPatchGraph alloc] initWithPatches:self.patches connections:connections];
}

- (nullable DEPatchInstance *)findPatchWithIdentifier:(DEIdentifier)patchID
{
  if (patchID == DEIdentifierInvalid) {
    return nil;
  }
  return [self _patchesById][patchID];
}

- (NSArray<DEPatchInstance *> *)findPatchesWithIdentifiers:(NSArray<NSNumber *> *)identifiers
{
  // This must return the patches in the order that they are specified in the input array
  return [identifiers map:^DEPatchInstance *(NSNumber *patchID) {
    return [self findPatchWithIdentifier:patchID.deIdentifierValue];
  }];
}

- (nullable DEConnectionModel *)findConnectionToInputPort:(DEIdentifier)portIdentifier
{
  for (DEConnectionModel *m in self.connections) {
    if (m.toPort == portIdentifier) {
      return m;
    }
  }
  return nil;
}

- (NSArray<DEConnectionModel *> *)findConnectionsFromOutputPort:(DEIdentifier)portIdentifier
{
  return [self.connections filter:^BOOL(DEConnectionModel *connection) {
    return connection.fromPort == portIdentifier;
  }];
}

- (BOOL)hasConnectionFromOutputPort:(DEIdentifier)portIdentifier
{
  for (DEConnectionModel *connection in self.connections) {
    if (connection.fromPort == portIdentifier) {
      return YES;
    }
  }
  return NO;
}

- (NSUInteger)countConnectionsFromOutputPort:(DEIdentifier)portIdentifier
{
  NSUInteger count = 0;
  for (DEConnectionModel *connection in self.connections) {
    if (connection.fromPort == portIdentifier) {
      ++count;
    }
  }
  return count;
}

- (void)enumerateConnectionsFromOutputPort:(DEIdentifier)portIdentifier
                                 withBlock:(void(NS_NOESCAPE ^)(DEConnectionModel *obj, BOOL *stop))block
{
  BOOL stop = NO;
  for (DEConnectionModel *connection in self.connections) {
    if (connection.fromPort == portIdentifier) {
      block(connection, &stop);
      if (stop) {
        return;
      }
    }
  }
}

- (NSArray<DEPatchInstance *> *)findAllInstancesOfMain:(id<DEPatchMain>)main
{
  return [self.patches filter:^BOOL(DEPatchInstance *instance) {
    return [instance.prototype isEqualToString:main.prototype];
  }];
}

- (NSArray<DEPatchInstance *> *)findAllInstancesOfMainComponentReference:(DComponentReference *)componentReference
{
  auto *const instanceComponentReference = [componentReference componentReferenceForInstanceOfMain];
  return [self.patches filter:^BOOL(DEPatchInstance *instance) {
    return [instance.componentReference isEqual:instanceComponentReference];
  }];
}

- (instancetype)copyWithZone:(nullable NSZone *)zone
{
  return self; // Immutable
}

- (instancetype)copyByApplyingIdentifierMap:(DEIdentifierMap)map
{
  NSArray<DEPatchInstance *> *patches = [self.patches map:^DEPatchInstance *(DEPatchInstance *instance) {
    return [instance copyByApplyingIdentifierMap:map];
  }];

  NSArray<DEConnectionModel *> *connections =
    [self.connections map:^DEConnectionModel *(DEConnectionModel *connection) {
      return [connection copyByApplyingIdentifierMap:map];
    }];

  return [DEPatchGraph patchGraphWithPatches:patches connections:connections];
}

- (BOOL)isEqual:(id)object
{
  if (self == object) {
    return YES;
  }
  if (![object isKindOfClass:[DEPatchGraph class]]) {
    return NO;
  }

  return [self isEqualToPatchGraph:object];
}

- (BOOL)isEqualToPatchGraph:(DEPatchGraph *)other
{
  return other && (_patches == other->_patches || [_patches isEqualToArray:other->_patches]) &&
    (_connections == other->_connections || [_connections isEqualToArray:other->_connections]);
}

- (NSUInteger)hash
{
  return _patches.hash ^ _connections.hash;
}

- (NSString *)description
{
  return [NSString stringWithFormat:@"<%@ %p patches:%@>", self.class, self, self.patches];
}

- (NSArray<DEConnectionModel *> *)inboundConnections
{
  return [self.connections filter:^BOOL(DEConnectionModel *connection) {
    return ![self findPatchWithIdentifier:connection.fromPatch] && [self findPatchWithIdentifier:connection.toPatch];
  }];
}

- (NSArray<DEConnectionModel *> *)inboundConnectionsForSubpatches:(NSArray<NSNumber *> *)patchIdentifiers
{
  NSSet *set = [NSSet setWithArray:patchIdentifiers];
  return [self.connections filter:^BOOL(DEConnectionModel *connection) {
    return ![set containsObject:@(connection.fromPatch)] && [set containsObject:@(connection.toPatch)];
  }];
}

- (NSArray<DEConnectionModel *> *)outboundConnectionsForSubpatches:(NSArray<NSNumber *> *)patchIdentifiers
{
  NSSet *set = [NSSet setWithArray:patchIdentifiers];
  return [self.connections filter:^BOOL(DEConnectionModel *connection) {
    return [set containsObject:@(connection.fromPatch)] && ![set containsObject:@(connection.toPatch)];
  }];
}

- (NSArray<DEConnectionModel *> *)connectionsBetweenPatches:(NSArray<NSNumber *> *)patchIdentifiers
{
  NSSet *set = [NSSet setWithArray:patchIdentifiers];
  return [self.connections filter:^BOOL(DEConnectionModel *connection) {
    return [set containsObject:@(connection.fromPatch)] && [set containsObject:@(connection.toPatch)];
  }];
}

static __kindof DEPatchModel *_Nullable _findPatchRecursively(DEPatchGraph *graph, DEIdentifier identifier)
{
  if (identifier == DEIdentifierInvalid) {
    return nil;
  }
  auto found = [graph findPatchWithIdentifier:identifier];

  if (found) {
    return found;
  }

  for (DEPatchModel *patch in graph.patches) {
    found = _findPatchRecursively(patch.patchGraph, identifier);
    if (found) {
      return found;
    }
  }
  return nil;
}

- (nullable DEPatchInstance *)findPatchRecursivelyWithIdentifier_DO_NOT_USE:(DEIdentifier)patch
{
  return _findPatchRecursively(self, patch);
}

- (instancetype)modelByMergingPatchGraph:(DEPatchGraph *)graph
{
  NSArray<DEPatchInstance *> *patches = [self.patches arrayByAddingObjectsFromArray:graph.patches];
  NSArray<DEConnectionModel *> *connections = [self.connections arrayByAddingObjectsFromArray:graph.connections];
  return [self.class patchGraphWithPatches:patches connections:connections];
}

- (void)findPortWithIdentifier:(DEIdentifier)portID withFoundBlock:(DEPatchGraphFoundPortBlock)block
{
  auto portIdSet = std::unordered_set<DEIdentifier>();
  portIdSet.insert(portID);
  [self _findPortsWithIdentifiersHelper:portIdSet withFoundBlock:block];
}

- (void)findPortsWithIdentifiers:(NSArray<NSNumber *> *)portIDs withFoundBlock:(DEPatchGraphFoundPortBlock)block
{
  auto portIdSet = std::unordered_set<DEIdentifier>();
  portIdSet.reserve(portIDs.count);
  for (NSNumber *portID in portIDs) {
    portIdSet.insert(portID.unsignedIntegerValue);
  }
  [self _findPortsWithIdentifiersHelper:portIdSet withFoundBlock:block];
}

- (void)_findPortsWithIdentifiersHelper:(std::unordered_set<DEIdentifier> &)portIDSet
                         withFoundBlock:(DEPatchGraphFoundPortBlock)block
{
  // If any of these identifiers in portIdentifiers are invalid then it will cause the entire tree
  // to be walked because we don't know if something is invalid or if we just haven't found it yet.

  // Helper Fn to visit port - will return true if there are no more ports to visit
  const auto visitPort = [&](DEPortModel *port, DEPatchInstance *patch, NSUInteger idx, BOOL isInput) {
    const auto &it = portIDSet.find(port.identifier);
    if (it != portIDSet.end()) {
      portIDSet.erase(it);
      block(port, patch, isInput, idx);
    }
  };

  for (DEPatchInstance *patch in self.patches) {
    NSUInteger idx = 0;
    for (DEPortModel *port in patch.inputs) {
      visitPort(port, patch, idx, YES);
      idx++;
    }
    idx = 0;
    for (DEPortModel *port in patch.outputs) {
      visitPort(port, patch, idx, NO);
      idx++;
    }

    // Stop if we've already found all our identifiers
    if (portIDSet.empty()) {
      return;
    }
  }
}

@end

NS_ASSUME_NONNULL_END
