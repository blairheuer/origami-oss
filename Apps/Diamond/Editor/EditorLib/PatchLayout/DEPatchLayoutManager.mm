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

#import "DEPatchLayoutManager.h"

#import <algorithm>
#import <cmath>

#import <JavaScriptCore/JavaScriptCore.h>

#import <EditorLib/DEPatchLayoutInformation+Mutations.h>
#import <Model/DEConnectionModel.h>
#import <Model/DEPortModel.h>
#import <Utils/CGGeometry+DAdditions.h>
#import <Utils/DESafeAccess.h>

static const CGFloat kDECommentPadding = 2.0;
static const CGFloat kDECommentPaddingTop = 4.0;

static const CGFloat kDEELKIslandSpacing = 2.0;

static NSString *DEELKPatchIdentifier(NSNumber *patchIdentifier)
{
  return [@"patch_" stringByAppendingString:patchIdentifier.stringValue];
}

static NSString *DEELKPortIdentifier(DEIdentifier portIdentifier)
{
  return [@"port_" stringByAppendingString:@(portIdentifier).stringValue];
}

static NSNumber *_Nullable DEELKPortPositionY(DEIdentifier portIdentifier,
                                              DEPatchLayoutInformation *nodeInformation,
                                              NSDictionary<NSNumber *, NSNumber *> *portOwners,
                                              NSDictionary<NSNumber *, DEPatchLayoutInformation *> *allSelectedPatches,
                                              NSDictionary<NSNumber *, NSValue *> *portOffsetsByID)
{
  NSNumber *portKey = @(portIdentifier);
  NSNumber *ownerIdentifier = portOwners[portKey];
  if (ownerIdentifier == nil) {
    return nil;
  }
  DEPatchLayoutInformation *ownerInformation = allSelectedPatches[ownerIdentifier];
  NSValue *offsetValue = portOffsetsByID[portKey];
  if (ownerInformation == nil || offsetValue == nil) {
    return nil;
  }
  return @(ownerInformation.position.y + offsetValue.pointValue.y - nodeInformation.position.y);
}

static JSContext *_Nullable DEELKJavaScriptContext(void)
{
  static JSContext *context;
  static dispatch_once_t onceToken;
  dispatch_once(&onceToken, ^{
    NSURL *sourceURL = [[NSBundle bundleForClass:DEPatchLayoutManager.class] URLForResource:@"elk.bundled"
                                                                              withExtension:@"js"
                                                                               subdirectory:@"elkjs-0.13.0/lib"];
    if (sourceURL == nil) {
      NSLog(@"[ELK Layout] Bundled elkjs resource is missing");
      return;
    }

    NSError *sourceError;
    NSString *source = [NSString stringWithContentsOfURL:sourceURL encoding:NSUTF8StringEncoding error:&sourceError];
    if (source == nil) {
      NSLog(@"[ELK Layout] Could not load bundled elkjs: %@", sourceError);
      return;
    }

    context = [JSContext new];
    context.exceptionHandler = ^(JSContext *exceptionContext, JSValue *exception) {
      NSLog(@"[ELK Layout] JavaScript exception: %@", exception);
      exceptionContext.exception = exception;
    };
    [context evaluateScript:@"var global = this; var setTimeout = function(callback, delay) { callback(); };"];
    [context evaluateScript:source];
    if (context.exception != nil || context[@"ELK"].isUndefined) {
      NSLog(@"[ELK Layout] Bundled elkjs did not initialize");
      context = nil;
    }
  });
  return context;
}

@implementation DEPatchLayoutManager

- (nullable NSDictionary<NSNumber *, DEPatchLayoutInformation *> *)
  elkLayoutConnectedPatches:(NSDictionary<NSNumber *, DEPatchLayoutInformation *> *)selection
         allSelectedPatches:(NSDictionary<NSNumber *, DEPatchLayoutInformation *> *)allSelectedPatches
          inputPortsByPatch:(NSDictionary<NSNumber *, NSArray<DEPortModel *> *> *)inputPortsByPatch
         outputPortsByPatch:(NSDictionary<NSNumber *, NSArray<DEPortModel *> *> *)outputPortsByPatch
   outputPortsToConnections:(NSDictionary<NSNumber *, NSArray<DEConnectionModel *> *> *)outputPortsToConnections
    inputPortToCommentPatch:(NSDictionary<NSNumber *, NSNumber *> *)inputPortToCommentPatch
            portOffsetsByID:(NSDictionary<NSNumber *, NSValue *> *)portOffsetsByID
{
  JSContext *context = DEELKJavaScriptContext();
  if (context == nil) {
    NSLog(@"[ELK Layout] JavaScript context is unavailable");
    return nil;
  }
  if (selection.count == 0) {
    NSLog(@"[ELK Layout] Cannot lay out an empty selection");
    return nil;
  }

  NSArray<NSNumber *> *sortedPatchIdentifiers = [selection.allKeys sortedArrayUsingSelector:@selector(compare:)];
  NSMutableArray<NSDictionary<NSString *, id> *> *children = [NSMutableArray new];
  NSMutableDictionary<NSString *, NSNumber *> *patchIdentifiers = [NSMutableDictionary new];
  NSMutableDictionary<NSNumber *, NSString *> *portIdentifiers = [NSMutableDictionary new];
  NSMutableDictionary<NSNumber *, NSNumber *> *portOwners = [NSMutableDictionary new];
  CGFloat anchorX = CGFLOAT_MAX;
  CGFloat anchorY = CGFLOAT_MAX;

  for (NSNumber *ownerIdentifier in allSelectedPatches) {
    DEPatchLayoutInformation *ownerInformation = allSelectedPatches[ownerIdentifier];
    NSArray<DEPortModel *> *ports = [ownerInformation.inputs arrayByAddingObjectsFromArray:ownerInformation.outputs];
    for (DEPortModel *port in ports) {
      portOwners[@(port.identifier)] = ownerIdentifier;
    }
  }

  for (NSNumber *patchIdentifier in sortedPatchIdentifiers) {
    DEPatchLayoutInformation *information = selection[patchIdentifier];
    NSString *elkPatchIdentifier = DEELKPatchIdentifier(patchIdentifier);
    patchIdentifiers[elkPatchIdentifier] = patchIdentifier;
    anchorX = std::min(anchorX, information.position.x);
    anchorY = std::min(anchorY, information.position.y);

    NSMutableArray<NSDictionary<NSString *, id> *> *ports = [NSMutableArray new];
    BOOL hasFixedPortPositions = YES;
    NSArray<DEPortModel *> *inputPorts = inputPortsByPatch[patchIdentifier];
    for (NSUInteger reverseIndex = inputPorts.count; reverseIndex > 0; reverseIndex--) {
      NSUInteger inputPortIndex = reverseIndex - 1;
      DEPortModel *port = inputPorts[inputPortIndex];
      NSString *portIdentifier = DEELKPortIdentifier(port.identifier);
      portIdentifiers[@(port.identifier)] = portIdentifier;
      NSMutableDictionary<NSString *, id> *portDescription = [@{
        @"id" : portIdentifier,
        @"width" : @(0),
        @"height" : @(0),
        @"layoutOptions" : @ {@"elk.port.side" : @"WEST"},
      } mutableCopy];
      NSNumber *portY =
        DEELKPortPositionY(port.identifier, information, portOwners, allSelectedPatches, portOffsetsByID);
      if (portY == nil) {
        hasFixedPortPositions = NO;
      } else {
        portDescription[@"x"] = @(0);
        portDescription[@"y"] = portY;
      }
      [ports addObject:portDescription];
    }
    for (DEPortModel *port in outputPortsByPatch[patchIdentifier]) {
      NSString *portIdentifier = DEELKPortIdentifier(port.identifier);
      portIdentifiers[@(port.identifier)] = portIdentifier;
      NSMutableDictionary<NSString *, id> *portDescription = [@{
        @"id" : portIdentifier,
        @"width" : @(0),
        @"height" : @(0),
        @"layoutOptions" : @ {@"elk.port.side" : @"EAST"},
      } mutableCopy];
      NSNumber *portY =
        DEELKPortPositionY(port.identifier, information, portOwners, allSelectedPatches, portOffsetsByID);
      if (portY == nil) {
        hasFixedPortPositions = NO;
      } else {
        portDescription[@"x"] = @(information.size.width);
        portDescription[@"y"] = portY;
      }
      [ports addObject:portDescription];
    }

    [children addObject:@{
      @"id" : elkPatchIdentifier,
      @"width" : @(information.size.width),
      @"height" : @(information.size.height),
      @"ports" : ports,
      @"layoutOptions" : @ {
        @"elk.alignment" : @"RIGHT",
        @"elk.portConstraints" : hasFixedPortPositions ? @"FIXED_POS" : @"FIXED_ORDER",
      },
    }];
  }

  NSMutableArray<NSDictionary<NSString *, id> *> *edges = [NSMutableArray new];
  NSUInteger edgeIndex = 0;
  for (NSNumber *sourcePatch in sortedPatchIdentifiers) {
    NSArray<DEPortModel *> *outputPorts = outputPortsByPatch[sourcePatch];
    for (NSUInteger outputPortIndex = 0; outputPortIndex < outputPorts.count; outputPortIndex++) {
      DEPortModel *outputPort = outputPorts[outputPortIndex];
      for (DEConnectionModel *connection in outputPortsToConnections[@(outputPort.identifier)]) {
        NSNumber *targetPatch = inputPortToCommentPatch[@(connection.toPort)] ?: @(connection.toPatch);
        NSString *sourcePort = portIdentifiers[@(connection.fromPort)];
        NSString *targetPort = portIdentifiers[@(connection.toPort)];
        if (sourcePort == nil || targetPort == nil || selection[targetPatch] == nil ||
            [sourcePatch isEqualToNumber:targetPatch]) {
          continue;
        }
        [edges addObject:@{
          @"id" : [@"edge_" stringByAppendingString:@(edgeIndex).stringValue],
          @"sources" : @[ sourcePort ],
          @"targets" : @[ targetPort ],
        }];
        edgeIndex++;
      }
    }
  }

  NSDictionary<NSString *, id> *graph = @{
    @"id" : @"root",
    @"children" : children,
    @"edges" : edges,
    @"layoutOptions" : @ {
      @"elk.algorithm" : @"layered",
      @"elk.direction" : @"RIGHT",
      @"elk.edgeRouting" : @"ORTHOGONAL",
      @"elk.padding" : @"[top=0,left=0,bottom=0,right=0]",
      @"elk.spacing.nodeNode" : @"1",
      @"elk.spacing.componentComponent" : @"2",
      @"elk.spacing.edgeNode" : @"1",
      @"elk.spacing.edgeEdge" : @"2",
      @"elk.layered.spacing.baseValue" : @"2",
      @"elk.layered.spacing.nodeNodeBetweenLayers" : @"2",
      @"elk.layered.spacing.edgeNodeBetweenLayers" : @"2",
      @"elk.layered.spacing.edgeEdgeBetweenLayers" : @"2",
      @"elk.layered.crossingMinimization.strategy" : @"LAYER_SWEEP",
      @"elk.layered.crossingMinimization.greedySwitch.type" : @"ONE_SIDED",
      @"elk.layered.thoroughness" : @"20",
      @"elk.layered.nodePlacement.strategy" : @"NETWORK_SIMPLEX",
      @"elk.layered.nodePlacement.favorStraightEdges" : @"true",
      @"elk.randomSeed" : @"1",
      @"elk.separateConnectedComponents" : @"true",
    },
  };

  context.exception = nil;
  context[@"__deElkGraph"] = graph;
  [context evaluateScript:@"var __deElkResult = null; var __deElkError = null;"];
  [context
    evaluateScript:
      @"new ELK().layout(__deElkGraph).then(function(result) { __deElkResult = result; }).catch(function(error) { __deElkError = String(error); });"];

  NSString *layoutError = DESafeString([context[@"__deElkError"] toObject]);
  NSDictionary *layout = DESafeDictionary([context[@"__deElkResult"] toObject]);
  NSArray *laidOutChildren = DESafeArray(layout[@"children"]);
  if (layoutError.length > 0 || context.exception != nil || laidOutChildren.count != selection.count) {
    NSLog(@"[ELK Layout] Layout failed: %@", layoutError ?: @"ELK returned an incomplete graph");
    return nil;
  }

  CGFloat layoutMinX = CGFLOAT_MAX;
  CGFloat layoutMinY = CGFLOAT_MAX;
  for (id childObject in laidOutChildren) {
    NSDictionary *child = DESafeDictionary(childObject);
    NSNumber *x = DESafeNumber(child[@"x"]);
    NSNumber *y = DESafeNumber(child[@"y"]);
    if (child == nil || x == nil || y == nil || !std::isfinite(x.doubleValue) || !std::isfinite(y.doubleValue)) {
      NSLog(@"[ELK Layout] ELK returned a malformed child: %@", childObject);
      return nil;
    }
    layoutMinX = std::min(layoutMinX, x.doubleValue);
    layoutMinY = std::min(layoutMinY, y.doubleValue);
  }

  NSMutableDictionary<NSNumber *, DEPatchLayoutInformation *> *result = [NSMutableDictionary new];
  for (id childObject in laidOutChildren) {
    NSDictionary *child = DESafeDictionary(childObject);
    NSString *identifier = DESafeString(child[@"id"]);
    NSNumber *x = DESafeNumber(child[@"x"]);
    NSNumber *y = DESafeNumber(child[@"y"]);
    if (![identifier hasPrefix:@"patch_"] || x == nil || y == nil) {
      NSLog(@"[ELK Layout] ELK returned an invalid patch result: %@", childObject);
      return nil;
    }

    NSNumber *patchIdentifier = patchIdentifiers[identifier];
    DEPatchLayoutInformation *information = selection[patchIdentifier];
    if (information == nil || result[patchIdentifier] != nil) {
      NSLog(@"[ELK Layout] ELK returned unknown patch identifier %@", patchIdentifier);
      return nil;
    }
    CGPoint position = CGPointMake(anchorX + x.doubleValue - layoutMinX, anchorY + y.doubleValue - layoutMinY);
    result[patchIdentifier] = [information patchLayoutInformationWithPosition:position];
  }

  NSLog(@"[ELK Layout] Laid out %@ patches with ELK", @(result.count));
  return [result copy];
}

- (nullable NSDictionary<NSNumber *, DEPatchLayoutInformation *> *)
          elkLayoutPatches:(NSDictionary<NSNumber *, DEPatchLayoutInformation *> *)selection
        allSelectedPatches:(NSDictionary<NSNumber *, DEPatchLayoutInformation *> *)allSelectedPatches
         inputPortsByPatch:(NSDictionary<NSNumber *, NSArray<DEPortModel *> *> *)inputPortsByPatch
        outputPortsByPatch:(NSDictionary<NSNumber *, NSArray<DEPortModel *> *> *)outputPortsByPatch
  outputPortsToConnections:(NSDictionary<NSNumber *, NSArray<DEConnectionModel *> *> *)outputPortsToConnections
   inputPortToCommentPatch:(NSDictionary<NSNumber *, NSNumber *> *)inputPortToCommentPatch
  outputPortToCommentPatch:(NSDictionary<NSNumber *, NSNumber *> *)outputPortToCommentPatch
           portOffsetsByID:(NSDictionary<NSNumber *, NSValue *> *)portOffsetsByID
{
  if (selection.count == 0) {
    NSLog(@"[ELK Layout] Cannot lay out an empty selection");
    return nil;
  }

  NSMutableDictionary<NSNumber *, NSMutableSet<NSNumber *> *> *neighbors = [NSMutableDictionary new];
  for (NSNumber *patchIdentifier in selection) {
    neighbors[patchIdentifier] = [NSMutableSet new];
  }
  for (NSArray<DEConnectionModel *> *connections in outputPortsToConnections.allValues) {
    for (DEConnectionModel *connection in connections) {
      NSNumber *sourcePatch = outputPortToCommentPatch[@(connection.fromPort)] ?: @(connection.fromPatch);
      NSNumber *targetPatch = inputPortToCommentPatch[@(connection.toPort)] ?: @(connection.toPatch);
      if (selection[sourcePatch] == nil || selection[targetPatch] == nil || [sourcePatch isEqualToNumber:targetPatch]) {
        continue;
      }
      [neighbors[sourcePatch] addObject:targetPatch];
      [neighbors[targetPatch] addObject:sourcePatch];
    }
  }

  NSMutableArray<NSDictionary<NSString *, id> *> *components = [NSMutableArray new];
  NSMutableSet<NSNumber *> *visited = [NSMutableSet new];
  NSArray<NSNumber *> *sortedPatchIdentifiers = [selection.allKeys sortedArrayUsingSelector:@selector(compare:)];
  for (NSNumber *startingPatch in sortedPatchIdentifiers) {
    if ([visited containsObject:startingPatch]) {
      continue;
    }

    NSMutableSet<NSNumber *> *componentIdentifiers = [NSMutableSet new];
    NSMutableArray<NSNumber *> *patchesToVisit = [NSMutableArray arrayWithObject:startingPatch];
    [visited addObject:startingPatch];
    while (patchesToVisit.count > 0) {
      NSNumber *currentPatch = patchesToVisit.lastObject;
      [patchesToVisit removeLastObject];
      [componentIdentifiers addObject:currentPatch];
      for (NSNumber *neighbor in neighbors[currentPatch]) {
        if (![visited containsObject:neighbor]) {
          [visited addObject:neighbor];
          [patchesToVisit addObject:neighbor];
        }
      }
    }

    CGFloat minX = CGFLOAT_MAX;
    CGFloat minY = CGFLOAT_MAX;
    for (NSNumber *patchIdentifier in componentIdentifiers) {
      CGPoint position = selection[patchIdentifier].position;
      minX = std::min(minX, position.x);
      minY = std::min(minY, position.y);
    }
    [components addObject:@{
      @"identifiers" : componentIdentifiers,
      @"minX" : @(minX),
      @"minY" : @(minY),
      @"firstIdentifier" : [[componentIdentifiers allObjects] sortedArrayUsingSelector:@selector(compare:)].firstObject,
    }];
  }

  [components
    sortUsingComparator:^NSComparisonResult(NSDictionary<NSString *, id> *first, NSDictionary<NSString *, id> *second) {
      CGFloat firstY = [first[@"minY"] doubleValue];
      CGFloat secondY = [second[@"minY"] doubleValue];
      if (firstY < secondY) {
        return NSOrderedAscending;
      }
      if (firstY > secondY) {
        return NSOrderedDescending;
      }
      CGFloat firstX = [first[@"minX"] doubleValue];
      CGFloat secondX = [second[@"minX"] doubleValue];
      if (firstX < secondX) {
        return NSOrderedAscending;
      }
      if (firstX > secondX) {
        return NSOrderedDescending;
      }
      return [first[@"firstIdentifier"] compare:second[@"firstIdentifier"]];
    }];
  CGFloat stackX = CGFLOAT_MAX;
  CGFloat stackY = CGFLOAT_MAX;
  for (DEPatchLayoutInformation *information in selection.allValues) {
    stackX = std::min(stackX, information.position.x);
    stackY = std::min(stackY, information.position.y);
  }

  NSMutableDictionary<NSNumber *, DEPatchLayoutInformation *> *result = [NSMutableDictionary new];
  CGFloat nextY = stackY;
  for (NSDictionary<NSString *, id> *component in components) {
    NSSet<NSNumber *> *componentIdentifiers = component[@"identifiers"];
    NSMutableDictionary<NSNumber *, DEPatchLayoutInformation *> *componentSelection = [NSMutableDictionary new];
    for (NSNumber *patchIdentifier in componentIdentifiers) {
      componentSelection[patchIdentifier] = selection[patchIdentifier];
    }

    NSDictionary<NSNumber *, DEPatchLayoutInformation *> *componentLayout;
    componentLayout = [self elkLayoutConnectedPatches:componentSelection
                                   allSelectedPatches:allSelectedPatches
                                    inputPortsByPatch:inputPortsByPatch
                                   outputPortsByPatch:outputPortsByPatch
                             outputPortsToConnections:outputPortsToConnections
                              inputPortToCommentPatch:inputPortToCommentPatch
                                      portOffsetsByID:portOffsetsByID];
    if (componentLayout == nil) {
      return nil;
    }

    CGFloat componentMinX = CGFLOAT_MAX;
    CGFloat componentMinY = CGFLOAT_MAX;
    CGFloat componentMaxY = -CGFLOAT_MAX;
    for (DEPatchLayoutInformation *information in componentLayout.allValues) {
      componentMinX = std::min(componentMinX, information.position.x);
      componentMinY = std::min(componentMinY, information.position.y);
      componentMaxY = std::max(componentMaxY, information.position.y + information.size.height);
    }
    CGPoint delta = CGPointMake(stackX - componentMinX, nextY - componentMinY);
    for (NSNumber *patchIdentifier in componentLayout) {
      DEPatchLayoutInformation *information = componentLayout[patchIdentifier];
      result[patchIdentifier] = [information patchLayoutInformationWithPosition:information.position + delta];
    }
    nextY += componentMaxY - componentMinY + kDEELKIslandSpacing;
  }

  NSLog(@"[ELK Layout] Stacked %@ islands vertically", @(components.count));
  return [result copy];
}

- (nullable NSDictionary<NSNumber *, DEPatchLayoutInformation *> *)
                      autoLayoutPatches:(NSDictionary<NSNumber *, DEPatchLayoutInformation *> *)selection
                            connections:(NSArray<DEConnectionModel *> *)connectionsArray
                        portOffsetsByID:(NSDictionary<NSNumber *, NSValue *> *)portOffsetsByID
  commentsToContainedPatchesAndComments:
    (NSMutableDictionary<NSNumber *, NSMutableSet<NSNumber *> *> *)commentsToContainedPatchesAndComments
       patchToSmallestContainingComment:(NSDictionary<NSNumber *, NSNumber *> *)patchToSmallestContainingComment
{
  if (selection.count == 0) {
    return @{};
  }
  for (DEPatchLayoutInformation *information in selection.allValues) {
    if (!std::isfinite(information.position.x) || !std::isfinite(information.position.y) ||
        !std::isfinite(information.size.width) || !std::isfinite(information.size.height) ||
        information.size.width < 0 || information.size.height < 0) {
      return nil;
    }
  }
  for (NSValue *offset in portOffsetsByID.allValues) {
    if (!std::isfinite(offset.pointValue.x) || !std::isfinite(offset.pointValue.y)) {
      return nil;
    }
  }

  NSMutableDictionary<NSNumber *, NSMutableSet<NSNumber *> *> *immediateContainment = [NSMutableDictionary new];
  for (NSNumber *comment in commentsToContainedPatchesAndComments) {
    if (selection[comment] == nil && commentsToContainedPatchesAndComments[comment].count == 0) {
      continue;
    }
    immediateContainment[comment] = [NSMutableSet new];
    for (NSNumber *child in commentsToContainedPatchesAndComments[comment]) {
      NSNumber *parent = patchToSmallestContainingComment[child];
      if (parent == nil || [parent isEqualToNumber:comment]) {
        [immediateContainment[comment] addObject:child];
      }
    }
  }
  commentsToContainedPatchesAndComments = immediateContainment;

  // using connectionsArray, build out dictionaries for faster lookup
  NSMutableDictionary<NSNumber *, NSMutableArray<DEConnectionModel *> *> *outputPortsToConnections =
    [NSMutableDictionary new];

  for (DEConnectionModel *connection in connectionsArray) {
    DEIdentifier fromPort = connection.fromPort;
    if (outputPortsToConnections[@(fromPort)] == nil) {
      outputPortsToConnections[@(fromPort)] = [NSMutableArray new];
    }
    [outputPortsToConnections[@(fromPort)] addObject:connection];
  }

  NSMutableArray<NSNumber *> *commentLayoutOrdering = [NSMutableArray new];
  NSMutableSet<NSNumber *> *pendingComments = [NSMutableSet new];
  for (NSNumber *comment in commentsToContainedPatchesAndComments) {
    if (selection[comment] == nil) {
      return nil;
    }
    for (NSNumber *child in commentsToContainedPatchesAndComments[comment]) {
      if (selection[child] == nil) {
        return nil;
      }
    }
    if (commentsToContainedPatchesAndComments[comment].count > 0) {
      [pendingComments addObject:comment];
    }
  }
  while (pendingComments.count > 0) {
    NSMutableArray<NSNumber *> *readyComments = [NSMutableArray new];
    for (NSNumber *comment in [pendingComments.allObjects sortedArrayUsingSelector:@selector(compare:)]) {
      if (![commentsToContainedPatchesAndComments[comment] intersectsSet:pendingComments]) {
        [readyComments addObject:comment];
      }
    }
    if (readyComments.count == 0) {
      return nil;
    }
    [commentLayoutOrdering addObjectsFromArray:readyComments];
    [pendingComments minusSet:[NSSet setWithArray:readyComments]];
  }

  // now we know the order to lay out comments, so lay them out smallest to biggest
  // includes patches in comments, used for final output
  NSMutableDictionary<NSNumber *, DEPatchLayoutInformation *> *selectionAfterCommentsLaidOut = [selection mutableCopy];
  // excludes patches in comments, used to lay out bigger comments containing smaller comments
  NSMutableDictionary<NSNumber *, DEPatchLayoutInformation *> *selectionWithPreviousCommentsPruned =
    [selection mutableCopy];
  for (NSNumber *comment in commentLayoutOrdering) {
    // get patches in comment so we can run layout on them
    NSMutableDictionary<NSNumber *, DEPatchLayoutInformation *> *patchesInComment = [NSMutableDictionary new];
    for (NSNumber *patch in commentsToContainedPatchesAndComments[comment]) {
      patchesInComment[patch] = selectionAfterCommentsLaidOut[patch];
    }
    // run layout
    NSDictionary<NSNumber *, DEPatchLayoutInformation *> *commentLayout =
      [self layoutSelection:patchesInComment
                           allSelectedPatches:selectionAfterCommentsLaidOut
                     outputPortsToConnections:outputPortsToConnections
        commentsToContainedPatchesAndComments:commentsToContainedPatchesAndComments
                              portOffsetsByID:portOffsetsByID];
    if (commentLayout == nil) {
      return nil;
    }
    for (NSNumber *patch in commentLayout) {
      selectionAfterCommentsLaidOut[patch] = commentLayout[patch];
    }
    // find bounding points for the comment
    CGFloat minX = CGFLOAT_MAX;
    CGFloat minY = CGFLOAT_MAX;
    CGFloat maxX = -CGFLOAT_MAX;
    CGFloat maxY = -CGFLOAT_MAX;
    for (NSNumber *patch in commentLayout) {
      CGPoint position = commentLayout[patch].position;
      CGPoint maxPosition = position +
        CGPointMake(selectionAfterCommentsLaidOut[patch].size.width, selectionAfterCommentsLaidOut[patch].size.height);
      if (position.x <= minX) {
        minX = position.x;
      }
      if (position.y <= minY) {
        minY = position.y;
      }
      if (maxPosition.x >= maxX) {
        maxX = maxPosition.x;
      }
      if (maxPosition.y >= maxY) {
        maxY = maxPosition.y;
      }
    }
    // set comment position and size for both dictionaries
    CGRect newCommentRect = CGRectMake(minX - kDECommentPadding,
                                       minY - 2 * kDECommentPadding,
                                       maxX - minX + 2 * kDECommentPadding,
                                       maxY - minY + kDECommentPaddingTop + kDECommentPadding);
    selectionAfterCommentsLaidOut[comment] =
      [selectionAfterCommentsLaidOut[comment] patchLayoutInformationWithRect:newCommentRect];

    // recursively set patch positions within comments
    selectionAfterCommentsLaidOut =
      [self recursivelyAdjustPatchesInComment:comment
                               oldInformation:selectionAfterCommentsLaidOut
        commentsToContainedPatchesAndComments:commentsToContainedPatchesAndComments
                               anchorPosition:selectionAfterCommentsLaidOut[comment].position +
                               CGPointMake(kDECommentPadding, 2 * kDECommentPadding)];

    // copy results to the selectionWithPreviousCommentsPruned dictionary
    NSMutableDictionary<NSNumber *, DEPatchLayoutInformation *> *newSelectionWithPreviousCommentsPruned =
      [NSMutableDictionary new];
    for (NSNumber *patch in selectionWithPreviousCommentsPruned) {
      newSelectionWithPreviousCommentsPruned[patch] = selectionAfterCommentsLaidOut[patch];
    }
    selectionWithPreviousCommentsPruned = newSelectionWithPreviousCommentsPruned;
    // prune patches in the comment for the next iteration
    selectionWithPreviousCommentsPruned = [self selectionWithPatchesPruned:selectionWithPreviousCommentsPruned
                                                            patchesToPrune:[NSSet setWithArray:commentLayout.allKeys]];
  }

  // comments are laid out, so run layout on remaining patches
  NSDictionary<NSNumber *, DEPatchLayoutInformation *> *finalLayout =
    [self layoutSelection:selectionWithPreviousCommentsPruned
                         allSelectedPatches:selectionAfterCommentsLaidOut
                   outputPortsToConnections:outputPortsToConnections
      commentsToContainedPatchesAndComments:commentsToContainedPatchesAndComments
                            portOffsetsByID:portOffsetsByID];
  if (finalLayout == nil) {
    return nil;
  }
  // recursively set patch positions within comments that have moved
  for (NSNumber *potentialComment in finalLayout) {
    if (commentsToContainedPatchesAndComments[potentialComment] != nil) {
      // if this patch is a comment, move all of its contained patches (recursively, since comments can contain other comments)
      [self recursivelyAdjustPatchesInComment:potentialComment
                               oldInformation:selectionAfterCommentsLaidOut
        commentsToContainedPatchesAndComments:commentsToContainedPatchesAndComments
                               anchorPosition:finalLayout[potentialComment].position +
                               CGPointMake(kDECommentPadding, 2 * kDECommentPadding)];
    }
  }
  for (NSNumber *patch in finalLayout) {
    selectionAfterCommentsLaidOut[patch] = finalLayout[patch];
  }

  return [selectionAfterCommentsLaidOut copy];
}

- (NSMutableDictionary<NSNumber *, DEPatchLayoutInformation *> *)
      recursivelyAdjustPatchesInComment:(NSNumber *)comment
                         oldInformation:(NSMutableDictionary<NSNumber *, DEPatchLayoutInformation *> *)oldInformation
  commentsToContainedPatchesAndComments:
    (NSMutableDictionary<NSNumber *, NSMutableSet<NSNumber *> *> *)commentsToContainedPatchesAndComments
                         anchorPosition:(CGPoint)anchorPosition
{
  return [self recursivelyAdjustPatchesInComment:comment
                                  oldInformation:oldInformation
           commentsToContainedPatchesAndComments:commentsToContainedPatchesAndComments
                                  anchorPosition:anchorPosition
                               processedComments:[NSMutableSet new]];
}

- (NSMutableDictionary<NSNumber *, DEPatchLayoutInformation *> *)
      recursivelyAdjustPatchesInComment:(NSNumber *)comment
                         oldInformation:(NSMutableDictionary<NSNumber *, DEPatchLayoutInformation *> *)oldInformation
  commentsToContainedPatchesAndComments:
    (NSMutableDictionary<NSNumber *, NSMutableSet<NSNumber *> *> *)commentsToContainedPatchesAndComments
                         anchorPosition:(CGPoint)anchorPosition
                      processedComments:(NSMutableSet<NSNumber *> *)processedComments
{
  // Check if we've already processed this comment to prevent infinite recursion
  if ([processedComments containsObject:comment]) {
    return oldInformation;
  }
  [processedComments addObject:comment];

  NSMutableDictionary<NSNumber *, NSValue *> *nextCommentsToAnchorPosition = [NSMutableDictionary new];
  // calculate delta, determined by taking the top left patch and subtracing from anchorPosition
  CGFloat minX = CGFLOAT_MAX;
  CGFloat minY = CGFLOAT_MAX;
  for (NSNumber *patch in commentsToContainedPatchesAndComments[comment]) {
    CGPoint position = oldInformation[patch].position;
    if (position.x < minX) {
      minX = position.x;
    }
    if (position.y < minY) {
      minY = position.y;
    }
  }
  CGPoint delta = anchorPosition - CGPointMake(minX, minY);
  // move over all patches in the comment
  for (NSNumber *patch in commentsToContainedPatchesAndComments[comment]) {
    CGPoint patchPosition = oldInformation[patch].position + delta;
    if (commentsToContainedPatchesAndComments[patch] != nil) {
      nextCommentsToAnchorPosition[patch] = [NSValue valueWithPoint:patchPosition];
    }
    oldInformation[patch] = [oldInformation[patch] patchLayoutInformationWithPosition:patchPosition];
  }
  // recurse on nextCommentsToDelta
  for (NSNumber *nextComment in nextCommentsToAnchorPosition) {
    oldInformation = [self recursivelyAdjustPatchesInComment:nextComment
                                              oldInformation:oldInformation
                       commentsToContainedPatchesAndComments:commentsToContainedPatchesAndComments
                                              anchorPosition:nextCommentsToAnchorPosition[nextComment].pointValue +
                                              CGPointMake(kDECommentPadding, 2 * kDECommentPadding)
                                           processedComments:processedComments];
  }
  return oldInformation;
}

- (NSMutableDictionary<NSNumber *, DEPatchLayoutInformation *> *)
  selectionWithPatchesPruned:(NSMutableDictionary<NSNumber *, DEPatchLayoutInformation *> *)selection
              patchesToPrune:(NSSet<NSNumber *> *)patchesToPrune
{
  NSMutableDictionary<NSNumber *, DEPatchLayoutInformation *> *selectionWithPatchesInCommentsPruned =
    [selection mutableCopy];
  for (NSNumber *patch in patchesToPrune) {
    [selectionWithPatchesInCommentsPruned removeObjectForKey:patch];
  }
  return selectionWithPatchesInCommentsPruned;
}

- (nullable NSDictionary<NSNumber *, DEPatchLayoutInformation *> *)
                        layoutSelection:(NSDictionary<NSNumber *, DEPatchLayoutInformation *> *)selection
                     allSelectedPatches:(NSDictionary<NSNumber *, DEPatchLayoutInformation *> *)allSelectedPatches
               outputPortsToConnections:
                 (NSDictionary<NSNumber *, NSMutableArray<DEConnectionModel *> *> *)outputPortsToConnections
  commentsToContainedPatchesAndComments:
    (NSMutableDictionary<NSNumber *, NSMutableSet<NSNumber *> *> *)commentsToContainedPatchesAndComments
                        portOffsetsByID:(NSDictionary<NSNumber *, NSValue *> *)portOffsetsByID
{
  // used to help quickly determine if a patch is selected or not
  NSSet<NSNumber *> *patchesSelected = [NSSet setWithArray:selection.allKeys];

  // 0. create maps of ports to comments and comments to ports to use in further steps as necessary
  NSMutableDictionary<NSNumber *, NSNumber *> *inputPortToCommentPatch = [NSMutableDictionary new];
  NSMutableDictionary<NSNumber *, NSNumber *> *outputPortToCommentPatch = [NSMutableDictionary new];
  NSMutableDictionary<NSNumber *, NSMutableArray<DEPortModel *> *> *commentToInputPorts = [NSMutableDictionary new];
  NSMutableDictionary<NSNumber *, NSMutableArray<DEPortModel *> *> *commentToOutputPorts = [NSMutableDictionary new];

  for (NSNumber *patch in patchesSelected) {
    NSMutableSet<NSNumber *> *processedPatches = [NSMutableSet new];
    if (commentsToContainedPatchesAndComments[patch] != nil) {
      // gather up all of the patches in the comment (including patches in nested comments)
      NSMutableSet<NSNumber *> *patchesInComment =
        [NSMutableSet setWithSet:commentsToContainedPatchesAndComments[patch]];
      NSMutableSet<NSNumber *> *currentPatchesInComment = [patchesInComment mutableCopy];

      while (currentPatchesInComment.count > 0) {
        NSMutableSet<NSNumber *> *nextPatchesInComment = [NSMutableSet new];
        for (NSNumber *patchInComment in currentPatchesInComment) {
          // Skip if we've already processed this comment to prevent infinite loops
          if ([processedPatches containsObject:patchInComment]) {
            continue;
          }

          NSSet<NSNumber *> *patchesInPotentialComment = commentsToContainedPatchesAndComments[patchInComment];
          // if this patch is a comment, remove it from patchesInComment and add its contained patches to patchesInComment and the next iteration
          if (patchesInPotentialComment != nil) {
            [processedPatches addObject:patchInComment];
            [patchesInComment removeObject:patchInComment];
            for (NSNumber *patchInPotentialComment in patchesInPotentialComment) {
              if (![processedPatches containsObject:patchInPotentialComment]) {
                [nextPatchesInComment addObject:patchInPotentialComment];
                [patchesInComment addObject:patchInPotentialComment];
              }
            }
          }
        }
        currentPatchesInComment = nextPatchesInComment;
      }
      // sort all of the patches in the comment by their positioning, since the comment is laid out
      NSArray<NSNumber *> *patchesInCommentSorted =
        [[patchesInComment allObjects] sortedArrayUsingComparator:^NSComparisonResult(NSNumber *a, NSNumber *b) {
          const CGPoint originFirst = allSelectedPatches[a].position;
          const CGPoint originSecond = allSelectedPatches[b].position;
          if (originFirst.y < originSecond.y) {
            return NSOrderedAscending;
          } else if (originFirst.y == originSecond.y) {
            if (originFirst.x < originSecond.x) {
              return NSOrderedAscending;
            } else if (originFirst.x > originSecond.x) {
              return NSOrderedDescending;
            } else {
              return [a compare:b];
            }
          } else {
            return NSOrderedDescending;
          }
        }];
      // add all of the ports from the patches to the comment in the right order
      for (NSNumber *patchInComment in patchesInCommentSorted) {
        for (DEPortModel *port in allSelectedPatches[patchInComment].inputs) {
          DEIdentifier identifier = port.identifier;
          inputPortToCommentPatch[@(identifier)] = patch;
          if (commentToInputPorts[patch] == nil) {
            commentToInputPorts[patch] = [NSMutableArray new];
          }
          [commentToInputPorts[patch] addObject:port];
        }
        for (DEPortModel *port in allSelectedPatches[patchInComment].outputs) {
          DEIdentifier identifier = port.identifier;
          outputPortToCommentPatch[@(identifier)] = patch;
          if (commentToOutputPorts[patch] == nil) {
            commentToOutputPorts[patch] = [NSMutableArray new];
          }
          [commentToOutputPorts[patch] addObject:port];
        }
      }
    }
  }

  NSMutableDictionary<NSNumber *, NSArray<DEPortModel *> *> *inputPortsByPatch = [NSMutableDictionary new];
  NSMutableDictionary<NSNumber *, NSArray<DEPortModel *> *> *outputPortsByPatch = [NSMutableDictionary new];
  for (NSNumber *patch in patchesSelected) {
    if (commentsToContainedPatchesAndComments[patch] == nil) {
      inputPortsByPatch[patch] = selection[patch].inputs;
      outputPortsByPatch[patch] = selection[patch].outputs;
    } else {
      inputPortsByPatch[patch] = commentToInputPorts[patch] ?: @[];
      outputPortsByPatch[patch] = commentToOutputPorts[patch] ?: @[];
    }
  }
  NSDictionary<NSNumber *, DEPatchLayoutInformation *> *elkLayout = [self elkLayoutPatches:selection
                                                                        allSelectedPatches:allSelectedPatches
                                                                         inputPortsByPatch:inputPortsByPatch
                                                                        outputPortsByPatch:outputPortsByPatch
                                                                  outputPortsToConnections:outputPortsToConnections
                                                                   inputPortToCommentPatch:inputPortToCommentPatch
                                                                  outputPortToCommentPatch:outputPortToCommentPatch
                                                                           portOffsetsByID:portOffsetsByID];
  if (elkLayout != nil) {
    return elkLayout;
  }
  NSLog(@"[ELK Layout] Layout aborted");
  return nil;
}

@end
