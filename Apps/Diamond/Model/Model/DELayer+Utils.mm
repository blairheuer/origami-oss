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

#import "DELayer+Utils.h"

#import <DEReportObjC/DEReportObjC.h>
#import <Model/DECommonPatches.h>
#import <Model/DECommonPorts.h>
#import <Model/DELayerHierarchy.h>
#import <Model/DEPatchGraph.h>
#import <Model/DEPatchModel.h>
#import <Model/DEPatchModel+Classifications.h>
#import <Model/DEPatchModel+Search.h>
#import <Model/DEPortModel.h>
#import <Model/DEValue.h>
#import <Model/NSNumber+DEIdentifier.h>
#import <Utils/NSArray+DAdditions.h>

NS_ASSUME_NONNULL_BEGIN

@implementation DELayer (Utilities)

+ (instancetype)root
{
  return [[self alloc] initWithIdentifier:DEIdentifierInvalid sublayers:@[] maskedLayers:@[]];
}

+ (instancetype)modelWithIdentifier:(DEIdentifier)identifier
                          sublayers:(NSArray<DELayer *> *)sublayers
                       maskedLayers:(NSArray<DELayer *> *)maskedLayers
{
  return [[self alloc] initWithIdentifier:identifier sublayers:sublayers maskedLayers:maskedLayers];
}

- (NSArray<DELayer *> *)allLayers
{
  if (self.maskedLayers.count == 0) {
    return self.sublayers; // no masked layers, so at most just sublayers
  } else if (self.sublayers.count == 0) {
    return self.maskedLayers; // no sublayers, so at most just maskedLayers
  } else {
    // maskedLayers and sublayers, so combine
    return [self.sublayers arrayByAddingObjectsFromArray:self.maskedLayers];
  }
}

- (NSString *)recursiveDescription
{
  NSMutableString *ms = [NSMutableString string];

  typedef void (^__block appendRecursiveType)(DELayer *, NSString *, BOOL);
  appendRecursiveType appendRecursive;
  __block appendRecursiveType appendRecursiveRef;
  appendRecursive = ^(DELayer *m, NSString *indent, BOOL isMasked) {
    for (DELayer *s in m.maskedLayers) {
      appendRecursiveRef(s, indent, YES);
    }
    NSString *newIndent = [indent stringByAppendingString:@"-"];
    [ms appendFormat:@"-%@%@ %@\n", indent, isMasked ? @"v" : @"", @(m.identifier)];
    for (DELayer *s in m.sublayers) {
      appendRecursiveRef(s, newIndent, NO);
    }
  };
  appendRecursiveRef = appendRecursive;
  appendRecursive(self, @"", NO);
  appendRecursiveRef = nil;
  return ms;
}

- (NSSet<NSNumber *> *)identifiersInModel
{
  NSMutableSet *set = [NSMutableSet setWithObject:@(self.identifier)];
  for (DELayer *sublayer in self.sublayers) {
    [set unionSet:[sublayer identifiersInModel]];
  }
  for (DELayer *sublayer in self.maskedLayers) {
    [set unionSet:[sublayer identifiersInModel]];
  }
  return set;
}

- (instancetype)filteredModelWithTest:(BOOL (^)(DELayer *model))test
{
  // If this layer passes the test then return verbatim (all sublayers + masked layers).
  if (test(self)) {
    return self;
  }

  DELayer *filtered = [self _filteredModel:self withTest:test];

  if (filtered.sublayers.count == 0 && filtered.maskedLayers.count == 0) {
    return nil;
  } else if (filtered.sublayers.count == 1 && filtered.maskedLayers.count == 0) {
    return filtered.sublayers.firstObject;
  }
  return filtered;
}

- (instancetype)_filteredModel:(DELayer *)model withTest:(BOOL (^)(DELayer *model))test
{
  NSMutableArray *filteredSublayers = [NSMutableArray array];
  NSMutableArray *filteredMaskedLayers = [NSMutableArray array];
  [model.sublayers enumerateObjectsUsingBlock:^(DELayer *sublayer, NSUInteger idx, BOOL *stop) {
    if (test(sublayer)) {
      [filteredSublayers addObject:sublayer];
    } else {
      DELayer *result = [self _filteredModel:sublayer withTest:test];
      [filteredMaskedLayers addObjectsFromArray:result.maskedLayers];
      [filteredSublayers addObjectsFromArray:result.sublayers];
    }
  }];
  [model.maskedLayers enumerateObjectsUsingBlock:^(DELayer *maskedLayer, NSUInteger idx, BOOL *stop) {
    if (test(maskedLayer)) {
      [filteredMaskedLayers addObject:maskedLayer];
    } else {
      DELayer *result = [self _filteredModel:maskedLayer withTest:test];
      [filteredMaskedLayers addObjectsFromArray:result.maskedLayers];
      [filteredSublayers addObjectsFromArray:result.sublayers];
    }
  }];
  return [[self class] modelWithIdentifier:model.identifier
                                 sublayers:filteredSublayers
                              maskedLayers:filteredMaskedLayers];
}

- (instancetype)replaceLayerWithIdentifier:(DEIdentifier)subHierarchy withLayer:(DELayer *)hierarchy
{
  if (!hierarchy) {
    DEReportMustFix(@"Attempted to replace layer with null layer.");
    return self;
  }
  return [self replaceLayerWithIdentifier:subHierarchy withLayers:@[ hierarchy ]];
}

- (instancetype)replaceLayerWithIdentifier:(DEIdentifier)layerToReplace withLayers:(NSArray<DELayer *> *)layers
{
  auto withUpdate = ^NSArray<DELayer *> *(NSArray<DELayer *> *layersToUpdate)
  {
    NSMutableArray<DELayer *> *updated = [NSMutableArray arrayWithCapacity:layersToUpdate.count];

    // This is just a flat map, but it is easier to read like this rather than using flatMap and wraping almost every layer in a single-object array
    for (DELayer *layerToUpdate in layersToUpdate) {
      if (layerToUpdate.identifier == layerToReplace) {
        [updated addObjectsFromArray:layers];
      } else {
        [updated addObject:[layerToUpdate replaceLayerWithIdentifier:layerToReplace withLayers:layers]];
      }
    }

    return updated;
  };

  if (self.identifier == layerToReplace) {
    if (layers.count <= 1) {
      return layers.firstObject;
    } else {
      DEReportMustFix(
        @"A layer can't replace itself with an array. This needs to be done by the parent before we get here.");
      return self;
    }
  }

  return [[self class] modelWithIdentifier:self.identifier
                                 sublayers:withUpdate(self.sublayers)
                              maskedLayers:withUpdate(self.maskedLayers)];
}

- (instancetype)findTopmostHierarchyForLayers:(NSArray<NSNumber *> *)identifiers
{
  if ([identifiers containsObject:@(self.identifier)]) {
    return self;
  }

  // We want to make sure we search sublayers + masked layers at the same hierarchy before recursing
  // Masks visibly render above so check those first
  NSArray<DELayer *> *toSearch = self.allLayers;
  // Traverse backwards because we render hierarchies bottom -> top, this will also search masks first!
  for (NSInteger i = toSearch.count - 1; i >= 0; i--) {
    const auto sub = toSearch[i];
    // See if our children contain an identifier
    if (auto recurResult = [sub findTopmostHierarchyForLayers:identifiers]) {
      return recurResult;
    }
  }

  return nil;
}

- (instancetype)rearrangeSublayersToPutLayer:(nullable DELayer *)firstLayer beforeLayer:(nullable DELayer *)secondLayer
{
  NSInteger secondIndex = [self.sublayers indexOfObject:secondLayer];
  return [self rearrangeSublayersToPutLayer:firstLayer atIndex:secondIndex];
}

- (instancetype)rearrangeSublayersToPutLayer:(nullable DELayer *)firstLayer afterLayer:(nullable DELayer *)secondLayer
{
  NSInteger secondIndex = [self.sublayers indexOfObject:secondLayer];
  return [self rearrangeSublayersToPutLayer:firstLayer atIndex:secondIndex + 1];
}

// This method isn't exposed because it is hard to know if desiredIndex is in the array with our
// without firstLayer. (The answer is that desiredIndex is the index in the array before any changes).
// It is better to use the methods which phrase this operation relative to other layers rather than
// indices.
- (instancetype)rearrangeSublayersToPutLayer:(DELayer *)firstLayer atIndex:(NSInteger)desiredIndex
{
  NSInteger firstIndex = [self.sublayers indexOfObject:firstLayer];

  if (firstIndex == NSNotFound || desiredIndex == NSNotFound) {
    return self;
  }
  if (firstIndex == desiredIndex) {
    // Already in the correct order
    return self;
  }

  NSMutableArray<DELayer *> *newSublayers = [self.sublayers mutableCopy];
  [newSublayers removeObjectAtIndex:firstIndex];

  if (firstIndex < desiredIndex) {
    // Adjust secondIndex to reflect that the first one was removed
    desiredIndex -= 1;
  }
  [newSublayers insertObject:firstLayer atIndex:desiredIndex];

  return [[self class] modelWithIdentifier:self.identifier sublayers:newSublayers maskedLayers:self.maskedLayers];
}

// See note in header about only using on root layer hierarchy model before using.
- (DELayer *)rootHierarchyWithGroupsUngrouped:(NSArray<NSNumber *> *)groupIdentifiers
                             currentContainer:(DEPatchContainer *)currentContainer
{
  DEReportMustFixIf(
    [groupIdentifiers containsObject:@(self.identifier)],
    @"You must have called this with a layer hierarchy that is not the root, since the one you passed in is a group you want to remove!");
  return [self _hierarchyAfterUngroupingGroups:groupIdentifiers currentContainer:currentContainer];
}

- (DELayer *)_hierarchyAfterUngroupingGroups:(NSArray<NSNumber *> *)groupIdentifiers
                            currentContainer:(DEPatchContainer *)currentContainer
{
  return [[self class] modelWithIdentifier:self.identifier
                                 sublayers:[self _sublayers:self.sublayers
                                             afterUngroupingGroups:groupIdentifiers
                                                  currentContainer:currentContainer]
                              maskedLayers:[self _sublayers:self.maskedLayers
                                             afterUngroupingGroups:groupIdentifiers
                                                  currentContainer:currentContainer]];
}

- (NSArray<DELayer *> *)_sublayers:(NSArray<DELayer *> *)sublayers
             afterUngroupingGroups:(NSArray<NSNumber *> *)groupIdentifiers
                  currentContainer:(DEPatchContainer *)currentContainer
{
  NSMutableArray<DELayer *> *newSublayers = [NSMutableArray array];
  for (DELayer *sublayer in sublayers) {
    if (sublayer.identifier == DEIdentifierInvalid) {
      return nil;
    }

    if ([groupIdentifiers containsObject:@(sublayer.identifier)]) {
      [newSublayers addObjectsFromArray:[sublayer _sublayers:sublayer.sublayers
                                          afterUngroupingGroups:groupIdentifiers
                                               currentContainer:currentContainer]];
    } else {
      [newSublayers addObject:[sublayer _hierarchyAfterUngroupingGroups:groupIdentifiers
                                                       currentContainer:currentContainer]];
    }
  }
  return [newSublayers copy];
}

- (BOOL)isTopLevelHierarchy
{
  return (self.identifier == DEIdentifierInvalid);
}

- (DEIdentifier)insertionReferenceLayerID:(const NSSet<NSNumber *> *)selectedLayerIDs
{
  if (selectedLayerIDs.count == 0) {
    // If nothing selected, then the reference layer will just be the root.
    return self.identifier;
  } else if (selectedLayerIDs.count == 1) {
    // If one layer selected, then that will be the reference layer.
    return [selectedLayerIDs.allObjects.firstObject deIdentifierValue];
  } else {
    // If multiple layers selected, then we have to find the top-most one.
    return [self findTopmostHierarchyForLayers:selectedLayerIDs.allObjects].identifier;
  }
}

@end

NS_ASSUME_NONNULL_END
