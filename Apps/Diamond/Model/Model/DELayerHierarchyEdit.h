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
#import <Model/DELayer.h>
#import <Utils/DDefines.h>

NS_ASSUME_NONNULL_BEGIN

typedef void (^DELayerHierarchyEditInsertMatchHandler)(DELayer *node,
                                                       DEIdentifier intoParent,
                                                       NSUInteger atIndex,
                                                       BOOL intoMaskedLayers);
typedef void (^DELayerHierarchyEditUpdateMatchHandler)(DEIdentifier node,
                                                       DEIdentifier inParent,
                                                       NSUInteger atIndex,
                                                       BOOL inMaskedLayers);
typedef void (^DELayerHierarchyEditDeleteMatchHandler)(DEIdentifier node,
                                                       DEIdentifier fromParent,
                                                       NSUInteger fromIndex,
                                                       BOOL fromMaskedLayers);
typedef void (^DELayerHierarchyEditMoveMatchHandler)(DEIdentifier node,
                                                     DEIdentifier fromParent,
                                                     NSUInteger fromIndex,
                                                     BOOL fromMaskedLayers,
                                                     DEIdentifier toParent,
                                                     NSUInteger toIndex,
                                                     BOOL toMaskedLayers);

D_FINAL_CLASS
@interface DELayerHierarchyEdit : NSObject <NSCopying>

+ (instancetype)deleteWithNode:(DEIdentifier)node
                    fromParent:(DEIdentifier)fromParent
                     fromIndex:(NSUInteger)fromIndex
              fromMaskedLayers:(BOOL)fromMaskedLayers
  NS_SWIFT_NAME(delete(node:fromParent:fromIndex:fromMaskedLayers:));

+ (instancetype)insertWithNode:(DELayer *)node
                    intoParent:(DEIdentifier)intoParent
                       atIndex:(NSUInteger)atIndex
              intoMaskedLayers:(BOOL)intoMaskedLayers NS_SWIFT_NAME(insert(node:intoParent:atIndex:intoMaskedLayers:));

+ (instancetype)moveWithNode:(DEIdentifier)node
                  fromParent:(DEIdentifier)fromParent
                   fromIndex:(NSUInteger)fromIndex
            fromMaskedLayers:(BOOL)fromMaskedLayers
                    toParent:(DEIdentifier)toParent
                     toIndex:(NSUInteger)toIndex
              toMaskedLayers:(BOOL)toMaskedLayers
  NS_SWIFT_NAME(move(node:fromParent:fromIndex:fromMaskedLayers:toParent:toIndex:toMaskedLayers:));

+ (instancetype)updateWithNode:(DEIdentifier)node
                      inParent:(DEIdentifier)inParent
                       atIndex:(NSUInteger)atIndex
                inMaskedLayers:(BOOL)inMaskedLayers NS_SWIFT_NAME(update(node:inParent:atIndex:inMaskedLayers:));

D_INIT_AND_NEW_UNAVAILABLE

- (void)matchInsert:(nullable NS_NOESCAPE DELayerHierarchyEditInsertMatchHandler)insertMatchHandler
             update:(nullable NS_NOESCAPE DELayerHierarchyEditUpdateMatchHandler)updateMatchHandler
             delete:(nullable NS_NOESCAPE DELayerHierarchyEditDeleteMatchHandler)deleteMatchHandler
               move:(nullable NS_NOESCAPE DELayerHierarchyEditMoveMatchHandler)moveMatchHandler
  NS_SWIFT_NAME(match(insert:update:delete:move:));

@end

NS_ASSUME_NONNULL_END
