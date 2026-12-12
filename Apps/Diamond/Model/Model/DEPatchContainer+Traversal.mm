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

#import "DEPatchContainer+Traversal.h"

#import <Model/DEConnectionModel.h>
#import <Model/DEIdentifier.h>
#import <Model/DELayer.h>
#import <Model/DEPatchGraph.h>
#import <Model/DEPortModel.h>

#import "DEPatchModel+Search.h"

#define DEEnableTraversalLogging 0
#if DEEnableTraversalLogging
#define DELogTraversal(...) NSLog(__VA_ARGS__)
#else
#define DELogTraversal(...)
#endif

NS_ASSUME_NONNULL_BEGIN

@implementation DEPatchContainer (Traversal)
- (void)traverseConnectionsViaPort:(DEPortModel *)port traversedBlock:(DETraversedBlock)block
{
  NSParameterAssert(block);
  [self _traverseConnectionsFromPatchId:self.identifier port:port traversedBlock:block];
}

- (void)traverseConnectionsFromPatchInstance:(DEPatchInstance *)patchInstance traversedBlock:(DETraversedBlock)block
{
  NSParameterAssert(block);
  for (DEPortModel *output in patchInstance.outputs) {
    [self _traverseConnectionsFromPatchId:patchInstance.identifier port:output traversedBlock:block];
  }
}

- (void)traverseConnectionsFromPatchInstance:(DEPatchInstance *)patchInstance
                                        port:(DEPortModel *)port
                              traversedBlock:(DETraversedBlock)block
{
  NSParameterAssert(block);
  [self _traverseConnectionsFromPatchId:patchInstance.identifier port:port traversedBlock:block];
}

// Shared entry point
- (void)_traverseConnectionsFromPatchId:(DEIdentifier)patchId
                                   port:(DEPortModel *)port
                         traversedBlock:(DETraversedBlock)block
{
  __block NSMutableSet<NSNumber *> *visited = nil;
  __block NSMutableString *pathString = nil;
  __block BOOL stop = NO;
  DELogTraversal(@"Starting Traversal from %@ (%@) - %lu connections", patch.name, port.name, connections.count);
  [self.patchGraph
    enumerateConnectionsFromOutputPort:port.identifier
                             withBlock:^(DEConnectionModel *_Nonnull connection, BOOL *_Nonnull enumerateStop) {
                               // Reset our stop flag for each run
                               stop = NO;
                               // Reset our visited patches so we get consistent results for each traversal
                               visited = [NSMutableSet setWithObject:@(patchId)];
#if DEEnableTraversalLogging
                               // Give some indentation for each run
                               pathString = [[NSMutableString alloc] init];
#endif
                               [self _traverseConnection:connection
                                          traversedBlock:block
                                                 visited:visited
                                                    stop:&stop
                                              pathString:pathString];
#if DEEnableTraversalLogging
                               DELogTraversal(
                                 @"  Traversal %lu: %@", [connections indexOfObject:connection] + 1, pathString);
#endif
                             }];
}

// Recursive helper
- (void)_traverseConnection:(DEConnectionModel *)connection
             traversedBlock:(DETraversedBlock)block
                    visited:(nullable NSMutableSet<NSNumber *> *)visited
                       stop:(BOOL *)stop
                 pathString:(NSMutableString *)pathString
{
  DEPatchInstance *connectedTo = [self findPatchWithIdentifier:connection.toPatch];

  if (connectedTo == nil) {
    // TODO(17329545): When the connection goes out of the current container (or more accurately goes
    // to the current container as an output port), we cannot find it in the subpatches, so this is
    // nil and later logic will crash. Bail here to avoid crash, needs investigation as to whether
    // this needs to somehow continue to follow the connections in the parent.
    return;
  }

  DETraversalAction action = block(connectedTo, connection);

  if ([visited containsObject:@(connectedTo.identifier)]) {
#if DEEnableTraversalLogging
    [pathString appendFormat:@"-> %@ (Already Visited) ", connectedTo.name];
#endif
    // Abort this run as we appear to be in a feedback loop
    *stop = YES;
    return;
  };
  [visited addObject:@(connectedTo.identifier)];
#if DEEnableTraversalLogging
  [pathString appendFormat:@"-> %@ ", connectedTo.name];
#endif

  if (action == DETraversalActionTraverse) {
    for (DEPortModel *output in connectedTo.outputs) {
      [self.patchGraph enumerateConnectionsFromOutputPort:output.identifier
                                                withBlock:^(DEConnectionModel *_Nonnull childConnection,
                                                            BOOL *_Nonnull enumerateStop) {
                                                  [self _traverseConnection:childConnection
                                                             traversedBlock:block
                                                                    visited:visited
                                                                       stop:stop
                                                                 pathString:pathString];
                                                  if (*stop) {
                                                    *enumerateStop = YES;
                                                    return;
                                                  }
                                                }];
    }
  } else if (action == DETraversalActionStop) {
#if DEEnableTraversalLogging
    [pathString appendFormat:@"-> [STOP]"];
#endif
    // This will keep returning until back at our original enumeration of connections
    *stop = YES;
    return;
  }
}

- (void)traverseBackwardsFromPort:(DEPortModel *)port traversedBlock:(DEBackwardsWalkTraversedBlock)block
{
  DEConnectionModel *model = [self findConnectionToInputPort:port.identifier];
  DEPatchInstance *connected = [self findPatchWithIdentifier:model.fromPatch];
  if (connected) {
    DEPortModel *next = block(connected, model);
    if (next) {
      [self traverseBackwardsFromPort:next traversedBlock:block];
    }
  }
}

@end

NS_ASSUME_NONNULL_END
