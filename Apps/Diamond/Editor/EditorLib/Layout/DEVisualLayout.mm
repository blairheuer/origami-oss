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

#import "DEVisualLayout.h"

#import <EditorLib/DELayout.h>
#import <EditorLib/DESnappingGuide.h>
#import <Utils/NSArray+DAdditions.h>

@implementation DEVisualLayoutScenario
- (instancetype)initWithInputHierarchy:(DEVisualLayoutContainer *)inputHierarchy
                             hierarchy:(DEVisualLayoutContainer *)hierarchy
                        selectedLayers:(NSArray<DEVisualLayoutLayer __kindof *> *)selectedLayers
                                parent:(DEVisualLayoutContainer *)parent
                               subject:(nullable DEVisualLayoutLayer __kindof *)subject
                             direction:(DEContainerDirection)direction
                             alignment:(DEContainerAlignment)alignment
                        insertionPoint:(NSUInteger)insertionPoint
{
  self = [super init];
  if (!self) {
    return nil;
  }
  _inputHierarchy = inputHierarchy;
  _hierarchy = hierarchy;
  _selectedLayers = [selectedLayers copy];
  _parent = parent;
  _subject = subject;
  _direction = direction;
  _alignment = alignment;
  _insertionPoint = insertionPoint;
  return self;
}

- (BOOL)isEqual:(id)object
{
  if (object == self) {
    return YES;
  }
  return [object isKindOfClass:[DEVisualLayoutScenario class]] && [self isEqualToScenario:object];
}

- (BOOL)isEqualToScenario:(DEVisualLayoutScenario *)other
{
  return other && [_inputHierarchy isEqual:other->_inputHierarchy] &&
    [_selectedLayers isEqualToArray:other->_selectedLayers] && [_parent isEqual:other->_parent] &&
    [_subject isEqual:other->_subject] && _direction == other->_direction && _alignment == other->_alignment &&
    _insertionPoint == other->_insertionPoint && [_hierarchy isEqual:other->_hierarchy];
}

@end

@interface DEVisualLayoutCase : NSObject
@property (nonatomic, strong) DEVisualLayoutContainer *parent;
@property (nonatomic, assign) DEContainerAlignment alignment;
@property (nonatomic, assign) DEContainerDirection direction;
@property (nonatomic, assign) NSUInteger insertionPoint;
@end
@implementation DEVisualLayoutCase
@end

/// A couple of private queries
@interface DEVisualLayoutContainer (Helpers)
- (NSUInteger)numberOfAbsoluteChildren;
- (NSUInteger)numberOfRelativeChildren;
@end
@implementation DEVisualLayoutContainer (Helpers)

- (NSUInteger)numberOfAbsoluteChildren
{
  NSUInteger numberOfAbsoluteChildren = 0;
  for (DEVisualLayoutLayer __kindof *child in self.children) {
    if (child.origin.type == DEPositionTypeAbsolute) {
      numberOfAbsoluteChildren++;
    }
  }
  return numberOfAbsoluteChildren;
}

- (NSUInteger)numberOfRelativeChildren
{
  return self.children.count - self.numberOfAbsoluteChildren;
}

@end

/**
 This class encapsulates the logic behind Visual Layout.

 Visual Layout is a way of inferring the layout rules of a layout container based on
 direct manipulation of the layers (as opposed to setting the layout rules via the
 inspector)

 A layer hierarchy is formed by DEVisualLayoutLayers and DEVisualLayoutContainers. Some of
 the layout properties are initially undefined or initiallized with default values. The goal
 of Visual Layout is to infer confirmed values of these properties based on user intent.

 */

@implementation DEVisualLayout

#pragma mark - Adding layers

/**
 This method enumerates cases to try based on the state of the hiearchy and selected layers.

 First, it infers a list of possible parents.
 - If no selected layer, the only possible parent is the root
 - If the is one selected layer, it adds the select layer (if it's a container) and the parent of the selected layer
 - If multiple layers are selected, this case has not been implemented yet

 Now, for each possible parent:
 - If it has no children, consider each possible alignment, 9 cases (TL, T, TR, R, BR, B, BL, L, C), or the existing alignment otherwise.
 - If it has one child, consider each possible direction, 2 cases (Vertical and Horizontal), or the existing direction otherwise
 - In each cases, consider all insertion points, N+1 cases, where N is the number of children in the parent.

 Generate a DEVisualCase for each possible combination of parent, alignment, direction and insertion point.

 @param root the hierarchy where the layer will be added
 @parem selectedLayers the list of selected layers, descendants of root.
 */
+ (NSMutableArray<DEVisualLayoutCase *> *)enumerateCasesFor:(DEVisualLayoutContainer *)root
                                             selectedLayers:(NSArray<DEVisualLayoutLayer *> *)selectedLayers
{
  NSMutableArray<DEVisualLayoutContainer *> *potentialParents = [NSMutableArray new];
  if (selectedLayers.count == 0) {
    [potentialParents addObject:root];
  } else if (selectedLayers.count == 1) {
    DEVisualLayoutLayer *selectedLayer = selectedLayers.firstObject;
    if ([selectedLayer isKindOfClass:[DEVisualLayoutContainer class]]) {
      [potentialParents addObject:(DEVisualLayoutContainer *)selectedLayer];
    }
    DEVisualLayoutContainer *parentOfSelectedLayer = [root parentOfLayer:selectedLayer];
    if (parentOfSelectedLayer) {
      [potentialParents addObject:parentOfSelectedLayer];
    }
  }
  // TODO: Missing case when multiple layers are selected.

  // Only consider parents that have layout enabled
  [potentialParents
    filterUsingPredicate:[NSPredicate predicateWithBlock:^BOOL(DEVisualLayoutContainer *_Nullable potentialParent,
                                                               NSDictionary<NSString *, id> *_Nullable _) {
      return potentialParent.hasLayoutEnabled;
    }]];

  NSMutableArray<DEVisualLayoutCase *> *cases = [NSMutableArray new];

  for (DEVisualLayoutContainer *potentialParent in potentialParents) {
    NSUInteger numberOfRelativeChildren = potentialParent.numberOfRelativeChildren;

    NSMutableArray<NSNumber *> *potentialAlignments = [NSMutableArray new];
    NSMutableArray<NSNumber *> *potentialDirections = [NSMutableArray new];
    NSMutableArray<NSNumber *> *potentialInsertionPoints = [NSMutableArray new];

    if (numberOfRelativeChildren == 0) {
      for (NSNumber *alignment in DEContainerAlignmentSet()) {
        [potentialAlignments addObject:alignment];
      }
    } else {
      [potentialAlignments addObject:@(potentialParent.alignment)];
    }
    if (numberOfRelativeChildren == 1) {
      [potentialDirections addObject:@(DEContainerDirectionVertical)];
      [potentialDirections addObject:@(DEContainerDirectionHorizontal)];
      // we don't try to guess Grid
    } else {
      [potentialDirections addObject:@(potentialParent.direction)];
    }

    for (NSUInteger i = 0; i <= numberOfRelativeChildren; i++) {
      [potentialInsertionPoints addObject:@(i)];
    }

    for (NSNumber *alignment in potentialAlignments) {
      for (NSNumber *direction in potentialDirections) {
        for (NSNumber *insertionPoint in potentialInsertionPoints) {
          DEVisualLayoutCase *acase = [DEVisualLayoutCase new];
          acase.parent = potentialParent;
          acase.alignment = (DEContainerAlignment)alignment.unsignedIntegerValue;
          acase.direction = (DEContainerDirection)direction.unsignedIntegerValue;
          acase.insertionPoint = insertionPoint.unsignedIntegerValue;
          [cases addObject:acase];
        }
      }
    }
  }
  return cases;
}

+ (NSArray<DEVisualLayoutScenario *> *)possibleTargetsForLayer:(DEVisualLayoutLayer *)layer
                                                   inHierarchy:(DEVisualLayoutContainer *)root
                                                selectedLayers:(NSArray<DEVisualLayoutLayer *> *)selectedLayers
{
  /*
   The way this method works is by first, enumerating all the combinations of values that can be guessed at a given time.
   - The list of possible parents is generated based on the selected layers
   - The alignment property of a parent can only be guessed when adding the first children
   - The direction property of a parent can only be guessed when adding the second children
   - The insertion point applies to all cases.
   Each possible permutation is materialized in a DEVisualLayoutCase

   The second step is to simulate each scenario using Yoga. For each case:
   - We recreate part of the layer hiearchy in Yoga (the potential parent and its children only is enough)
   - We configure alignment and direction in the parent based on the current case
   - We insert the new layer, with its respective size

   Finally, we calculate the layout of the Yoga hierarchy, which tells us the final position of the new layer inside
   the parent as well as the updated position of the existing children, which get moved around by adding a new layer.

   This method then returns a list of DEVisualLayoutScenario. Each scenario contains a copy of the input hierarchy.
   A copy of the input layer has been added to the output hierarchy
   The added layer has been inserted in the right position in the children array of its parent
   The parent of the added layer may have had some layout properties confirmed

   Let's see some examples:
   Empty container, first child
   - Given an empty container, size 100x100 (the alignment is undefined, the direction is vertical by default)
   - When attempting to add a new child, size 100x100
   - The only thing that we can guess in this case is the alignment of the parent. The new layer can go to the
   top left corner, top, top right corner, etc. which gives us 9 cases to try.
   - We recreate with yoga each of those cases (empty parent, 100x100, add one child 10x10, set the parent's alignment to TL)
   - Calculate layout with Yoga (the position of the new child goes to 0,0 because the alignment is TL)
   - Repeat for every single alignment

   Container with one children, adding a second
   - Given a container, size 100x100, it has one child size 10x10 and the alignment was set to bottom right (during the insertion of the first children)
   - When attempting to add a second child, size 100x100
   - There are 2 variables that we can infer in this scenario: the direction and the index of the new children
   - The direction can be vertical (the new layer would go above or below the existing one) or horizontal (left or right)
   - The index of the new layer can be either 0 (before the existing layer) or 1 (after the existing layer)
   - This results in 4 cases:
   - Direction: horizontal, index: 0 (left to the existing layer)
   - Direction: horizontal, index: 1 (right to the existing layer)
   - Direction: vertical, index: 0 (above to the existing layer)
   - Direction: vertical, index: 1 (below to the existing layer)
   - We recreate with yoga each case
   - Calculate layout with Yoga
   - Repeat for each case.
   */

  DEVisualLayoutContainer *inputRootWithLayout = [DELayout calculateLayoutOfHierarchy:root];
  NSMutableArray<DEVisualLayoutCase *> *cases = [self enumerateCasesFor:root selectedLayers:selectedLayers];

  NSMutableArray<DEVisualLayoutScenario *> *result = [NSMutableArray new];
  for (DEVisualLayoutCase *currentCase in cases) {
    // Unbundle the case
    DEVisualLayoutContainer *clonedRoot =
      [root replaceLayerWithId:currentCase.parent.identifier
                         block:^DEVisualLayoutContainer *_Nonnull(__kindof DEVisualLayoutContainer *_Nonnull o) {
                           NSMutableArray<DEVisualLayoutLayer *> *children = [o.children mutableCopy];
                           [children insertObject:layer atIndex:currentCase.insertionPoint];
                           DEVisualLayoutContainer *newParent =
                             [[DEVisualLayoutContainer alloc] initWithIdentifier:o.identifier
                                                                          origin:o.origin
                                                                          anchor:o.anchor
                                                                            size:o.size
                                                                         margins:o.margins
                                                                   layoutEnabled:o.hasLayoutEnabled
                                                                        paddings:o.paddings
                                                                       direction:currentCase.direction
                                                                       alignment:currentCase.alignment
                                                               horizontalSpacing:o.horizontalSpacing
                                                                 verticalSpacing:o.verticalSpacing
                                                                        children:children];
                           return newParent;
                         }];

    // Compute the layout
    DEVisualLayoutContainer *clonedRootWithLayout = [DELayout calculateLayoutOfHierarchy:clonedRoot];

    NSSet<NSNumber *> *selectedIDs = [selectedLayers mapToSet:^id(DEVisualLayoutLayer *l) {
      return @(l.identifier);
    }];
    NSArray<DEVisualLayoutLayer __kindof *> *selected = [self findLayersWithIDs:selectedIDs
                                                                    inHierarchy:clonedRootWithLayout];

    DEVisualLayoutContainer *parentInCurrentCase =
      [[self findLayersWithIDs:[NSSet setWithObject:@(currentCase.parent.identifier)]
                   inHierarchy:clonedRootWithLayout] firstObject];
    DEVisualLayoutLayer *added = parentInCurrentCase.children[currentCase.insertionPoint];

    // Add computed hierarchy to result
    [result addObject:[[DEVisualLayoutScenario alloc] initWithInputHierarchy:inputRootWithLayout
                                                                   hierarchy:clonedRootWithLayout
                                                              selectedLayers:selected
                                                                      parent:parentInCurrentCase
                                                                     subject:added
                                                                   direction:currentCase.direction
                                                                   alignment:currentCase.alignment
                                                              insertionPoint:currentCase.insertionPoint]];
  }

  return result;
}

+ (nullable DEVisualLayoutScenario *)selectScenario:(NSArray<DEVisualLayoutScenario *> *)possibleScenarios
                             basedOnPointerPosition:(DEPosition)pointerPosition
{
  if (possibleScenarios.count == 0) {
    return nil;
  }

  NSArray<DEVisualLayoutScenario *> *candidateScenarios = [self filterOutScenariosThatDontQualify:possibleScenarios
                                                                                  pointerPosition:pointerPosition];

  return [self closestScenario:candidateScenarios
        basedOnPointerPosition:pointerPosition
                   usingCenter:^CGPoint(DEVisualLayoutScenario *scenario) {
                     DEVisualLayoutLayer *subject = scenario.subject;
                     return CGPointMake(subject.origin.x + subject.size.width.value / 2,
                                        subject.origin.y + subject.size.height.value / 2);
                   }];
}

+ (NSArray<DEVisualLayoutScenario *> *)filterOutScenariosThatDontQualify:
                                         (NSArray<DEVisualLayoutScenario *> *)possibleScenarios
                                                         pointerPosition:(DEPosition)pointerPosition
{
  DEVisualLayoutScenario *firstScenario = possibleScenarios.firstObject;
  CGPoint cgPointerPosition = CGPointMake(pointerPosition.x, pointerPosition.y);
  DEVisualLayoutLayer __kindof *selectedLayer = firstScenario.selectedLayers.firstObject;
  BOOL isPointerHoveringTheSelectedLayer = NO;
  BOOL isSelectedLayerAContainer = [selectedLayer isKindOfClass:[DEVisualLayoutContainer class]];
  if (firstScenario.selectedLayers.count == 1) {
    DEVisualLayoutContainer *inputHierarchy = firstScenario.inputHierarchy;
    NSMutableSet<NSNumber *> *hoveredLayers = [NSMutableSet new];
    [self hitTestPoint:cgPointerPosition inHierarchy:inputHierarchy result:hoveredLayers];
    isPointerHoveringTheSelectedLayer = [hoveredLayers containsObject:@(selectedLayer.identifier)];
  }
  return [possibleScenarios filter:^BOOL(DEVisualLayoutScenario *scenario) {
    BOOL shouldThisScenarioBeConsidered =
      ((isPointerHoveringTheSelectedLayer && !isSelectedLayerAContainer) ||
       (isPointerHoveringTheSelectedLayer && scenario.parent.identifier == selectedLayer.identifier) ||
       (!isPointerHoveringTheSelectedLayer && scenario.parent.identifier != selectedLayer.identifier));
    return shouldThisScenarioBeConsidered;
  }];
}

#pragma mark - Reordering layers

+ (NSMutableArray<DEVisualLayoutCase *> *)enumerateCasesForReorderingLayers:
                                            (NSArray<DEVisualLayoutLayer *> *)selectedLayers
                                                                   inParent:(DEVisualLayoutContainer *)root
{
  NSMutableArray<DEVisualLayoutCase *> *cases = [NSMutableArray new];
  if (!root.hasLayoutEnabled) {
    return cases;
  }

  // Ignore any selected layers that are absolute
  selectedLayers = [selectedLayers filter:^BOOL(DEVisualLayoutLayer *obj) {
    return obj.origin.type == DEPositionTypeRelative;
  }];

  if (selectedLayers.count == 0) {
    return cases;
  }

  if (root.children.count == 0) {
    return cases;
  }

  NSMutableArray<NSNumber *> *potentialAlignments = [NSMutableArray new];
  NSMutableArray<NSNumber *> *potentialDirections = [NSMutableArray new];
  NSMutableArray<NSNumber *> *potentialInsertionPoints = [NSMutableArray new];

  NSUInteger remainingRelativeChildren = root.numberOfRelativeChildren - selectedLayers.count;

  if (remainingRelativeChildren == 0) {
    for (NSNumber *alignment in DEContainerAlignmentSet()) {
      [potentialAlignments addObject:alignment];
    }
  } else {
    [potentialAlignments addObject:@(root.alignment)];
  }
  if (remainingRelativeChildren == 1 && selectedLayers.count == 1 &&
      selectedLayers.firstObject.origin.type == DEPositionTypeRelative) {
    [potentialDirections addObject:@(DEContainerDirectionVertical)];
    [potentialDirections addObject:@(DEContainerDirectionHorizontal)];
    // we don't try to guess Grid
  } else {
    [potentialDirections addObject:@(root.direction)];
  }

  for (NSUInteger i = 0; i <= remainingRelativeChildren; i++) {
    [potentialInsertionPoints addObject:@(i)];
  }

  for (NSNumber *alignment in potentialAlignments) {
    for (NSNumber *direction in potentialDirections) {
      for (NSNumber *insertionPoint in potentialInsertionPoints) {
        DEVisualLayoutCase *acase = [DEVisualLayoutCase new];
        acase.parent = root;
        acase.alignment = (DEContainerAlignment)alignment.unsignedIntegerValue;
        acase.direction = (DEContainerDirection)direction.unsignedIntegerValue;
        acase.insertionPoint = insertionPoint.unsignedIntegerValue;
        [cases addObject:acase];
      }
    }
  }
  return cases;
}

+ (NSArray<DEVisualLayoutScenario *> *)possibleTargetsForReorderingLayers:
                                         (NSArray<DEVisualLayoutLayer __kindof *> *)layers
                                                              inHierarchy:(DEVisualLayoutContainer *)root
{
  if (layers.count < 1) {
    return @[];
  }
  auto layersSet = [layers mapToSet:^id(__kindof DEVisualLayoutLayer *obj) {
    return @(obj.identifier);
  }];
  auto childrenSet = [root.children mapToSet:^id(__kindof DEVisualLayoutLayer *obj) {
    return @(obj.identifier);
  }];
  BOOL isSubset = [layersSet isSubsetOfSet:childrenSet];
  if (!isSubset) {
    return @[];
  }

  NSMutableArray<DEVisualLayoutCase *> *cases = [self enumerateCasesForReorderingLayers:layers inParent:root];
  NSMutableArray<DEVisualLayoutScenario *> *result = [NSMutableArray new];

  NSMutableArray<DEVisualLayoutLayer __kindof *> *mutableChildren = [root.children mutableCopy];
  NSIndexSet *absoluteLayerIndeces = [mutableChildren
    indexesOfObjectsPassingTest:^BOOL(__kindof DEVisualLayoutLayer *_Nonnull obj, NSUInteger idx, BOOL *_Nonnull stop) {
      return obj.origin.type == DEPositionTypeAbsolute;
    }];
  NSArray<DEVisualLayoutLayer __kindof *> *absoluteLayers = [mutableChildren objectsAtIndexes:absoluteLayerIndeces];
  [mutableChildren removeObjectsAtIndexes:absoluteLayerIndeces];
  BOOL areAllAbsoluteLayersAtTheBottom = absoluteLayerIndeces.firstIndex == root.children.count - absoluteLayers.count;

  [mutableChildren removeObjectsInArray:layers];

  NSIndexSet *finalPositionOfAbsoluteLayers;
  if (areAllAbsoluteLayersAtTheBottom) {
    finalPositionOfAbsoluteLayers = absoluteLayerIndeces;
  } else {
    finalPositionOfAbsoluteLayers = [NSIndexSet indexSetWithIndexesInRange:NSMakeRange(0, absoluteLayers.count)];
  }

  for (DEVisualLayoutCase *currentCase in cases) {
    NSMutableIndexSet *indices = [NSMutableIndexSet new];
    for (NSUInteger j = 0; j < layers.count; j++) {
      [indices addIndex:j + currentCase.insertionPoint];
    }
    [mutableChildren insertObjects:layers atIndexes:indices];
    [mutableChildren insertObjects:absoluteLayers atIndexes:finalPositionOfAbsoluteLayers];

    DEVisualLayoutContainer *clonedRoot =
      [root replaceLayerWithId:currentCase.parent.identifier
                         block:^DEVisualLayoutContainer *_Nonnull(__kindof DEVisualLayoutContainer *_Nonnull o) {
                           DEVisualLayoutContainer *newParent =
                             [[DEVisualLayoutContainer alloc] initWithIdentifier:o.identifier
                                                                          origin:o.origin
                                                                          anchor:o.anchor
                                                                            size:o.size
                                                                         margins:o.margins
                                                                   layoutEnabled:o.hasLayoutEnabled
                                                                        paddings:o.paddings
                                                                       direction:currentCase.direction
                                                                       alignment:currentCase.alignment
                                                               horizontalSpacing:o.horizontalSpacing
                                                                 verticalSpacing:o.verticalSpacing
                                                                        children:[mutableChildren copy]];

                           return newParent;
                         }];

    [mutableChildren removeObjectsAtIndexes:finalPositionOfAbsoluteLayers];
    [mutableChildren removeObjectsAtIndexes:indices];

    // Compute the layout
    DEVisualLayoutContainer *clonedRootWithLayout = [DELayout calculateLayoutOfHierarchy:clonedRoot];

    NSSet<NSNumber *> *selectedIDs = [layers mapToSet:^id(DEVisualLayoutLayer *l) {
      return @(l.identifier);
    }];
    NSArray<DEVisualLayoutLayer __kindof *> *selected = [self findLayersWithIDs:selectedIDs
                                                                    inHierarchy:clonedRootWithLayout];

    // Add computed hierarchy to result
    [result addObject:[[DEVisualLayoutScenario alloc] initWithInputHierarchy:root
                                                                   hierarchy:clonedRootWithLayout
                                                              selectedLayers:selected
                                                                      parent:clonedRootWithLayout
                                                                     subject:nil
                                                                   direction:currentCase.direction
                                                                   alignment:currentCase.alignment
                                                              insertionPoint:currentCase.insertionPoint]];
  }

  return result;
}

+ (nullable DEVisualLayoutScenario *)selectScenarioForReorderingLayers:
                                       (NSArray<DEVisualLayoutScenario *> *)possibleScenarios
                                                basedOnPointerPosition:(DEPosition)pointerPosition
{
  if (possibleScenarios.count == 0) {
    return nil;
  }

  return [self closestScenario:possibleScenarios
        basedOnPointerPosition:pointerPosition
                   usingCenter:^CGPoint(DEVisualLayoutScenario *scenario) {
                     return [self centroidOfLayers:scenario.selectedLayers];
                   }];
}

#pragma mark - Snapping to Grow and Auto

+ (NSArray<__kindof DESnappingGuide *> *)snappingGuidesForResizingLayer:(DEVisualLayoutLayer __kindof *)layer
                                                            inHierarchy:(DEVisualLayoutContainer *)initialRoot
{
  NSMutableArray<DESnappingGuide *> *result = [NSMutableArray array];

  if ([initialRoot parentOfLayer:layer].hasLayoutEnabled) {
    const DESize growGrow = DESizeMake(DESizeDimensionTypeGrow, DESizeDimensionTypeGrow);
    [self snappingGuidesForResizingLayer:layer
                             inHierarchy:initialRoot
                                      to:growGrow
                                   value:diamond::engine::DimensionMakeGrow()
                                  output:result];
  }

  if (layer.asContainer.hasLayoutEnabled) {
    const DESize autoAuto = DESizeMake(DESizeDimensionTypeAuto, DESizeDimensionTypeAuto);
    [self snappingGuidesForResizingLayer:layer
                             inHierarchy:initialRoot
                                      to:autoAuto
                                   value:diamond::engine::DimensionMakeAuto()
                                  output:result];
  }

  if (layer.naturalSize.has_value()) {
    [self snappingGuidesForResizingLayer:layer
                             inHierarchy:initialRoot
                                      to:layer.naturalSize.value()
                                   value:diamond::engine::DimensionMakeAuto()
                                  output:result];
  }

  return result;
}

+ (void)snappingGuidesForResizingLayer:(DEVisualLayoutLayer __kindof *)layer
                           inHierarchy:(DEVisualLayoutContainer *)initialRoot
                                    to:(DESize)newSize
                                 value:(diamond::engine::Dimension)value
                                output:(NSMutableArray<DESnappingGuide *> *)output
{
  static CGFloat tolerance = 10.;

  DEVisualLayoutContainer *withSizeApplied =
    [initialRoot replaceLayerWithId:layer.identifier
                              block:^__kindof DEVisualLayoutLayer *_Nonnull(__kindof DEVisualLayoutLayer *_Nonnull l) {
                                return [l withSize:newSize];
                              }];
  DEVisualLayoutContainer *withLayoutCalculated = [DELayout calculateLayoutOfHierarchy:withSizeApplied];
  DEVisualLayoutLayer *resized = [withLayoutCalculated findLayerWithID:layer.identifier];

  CGPoint origin = [self convertPoint:CGPointZero fromDescendant:resized toAncestor:withLayoutCalculated].value();
  CGPoint bottomRight = [self convertPoint:CGPointMake(resized.size.width.value, resized.size.height.value)
                            fromDescendant:resized
                                toAncestor:withLayoutCalculated]
                          .value();

  if (resized.size.width.value > 0) {
    [output addObject:[[DEDimensionSnappingGuide alloc] initWithLayer:resized.identifier
                                                                 axis:DECanvasGuideAxisHorizontal
                                                            tolerance:tolerance
                                                    dimensionToSnapTo:resized.size.width.value
                                                        minCoordinate:origin.x
                                                        maxCoordinate:bottomRight.x
                                                                value:value]];
  }

  if (resized.size.height.value > 0) {
    [output addObject:[[DEDimensionSnappingGuide alloc] initWithLayer:resized.identifier
                                                                 axis:DECanvasGuideAxisVertical
                                                            tolerance:tolerance
                                                    dimensionToSnapTo:resized.size.height.value
                                                        minCoordinate:origin.y
                                                        maxCoordinate:bottomRight.y
                                                                value:value]];
  }
}

#pragma mark - Helpers

+ (nullable DEVisualLayoutScenario *)closestScenario:(NSArray<DEVisualLayoutScenario *> *)possibleScenarios
                              basedOnPointerPosition:(DEPosition)pointerPosition
                                         usingCenter:(CGPoint (^)(DEVisualLayoutScenario *scenario))centerBlock
{
  CGPoint cgPointerPosition = CGPointMake(pointerPosition.x, pointerPosition.y);
  CGFloat minDistance = CGFLOAT_MAX;
  DEVisualLayoutScenario *selectedScenario = nil;
  for (DEVisualLayoutScenario *scenario in possibleScenarios) {
    CGPoint subjectCenter = centerBlock(scenario);
    CGPoint pointerInSubject =
      [self convertPoint:cgPointerPosition fromAncestor:scenario.hierarchy toDescendant:scenario.parent].value();
    CGFloat horizonalDistance = subjectCenter.x - pointerInSubject.x;
    CGFloat verticalDistance = subjectCenter.y - pointerInSubject.y;
    CGFloat distanceToPointer = hypotf(horizonalDistance, verticalDistance);
    if (distanceToPointer <= minDistance) {
      if (distanceToPointer == minDistance) {
        // We can have to scenarios in which the placeholder ends in the same absolute position
        // If that's the case, we disambiguate based on where the mouse is relative to the center
        // We draw an X centered in the center and determine in which of the four quadrants of the X
        // the mouse is in. We select the right direction based on that.
        BOOL isAboveLineA = verticalDistance > horizonalDistance; // LineA has slope 1, goes up and to the right
        BOOL isAboveLineB = verticalDistance > -horizonalDistance; // LineB has slope -1, goes down and to the right
        BOOL isAbove = isAboveLineA && isAboveLineB;
        BOOL isBelow = !isAboveLineA && !isAboveLineB;
        BOOL isLeft = isAboveLineA && !isAboveLineB;
        BOOL isRight = !isAboveLineA && isAboveLineB;
        if (selectedScenario &&
            ((selectedScenario.direction == DEContainerDirectionHorizontal && !(isAbove || isBelow)) ||
             (selectedScenario.direction == DEContainerDirectionVertical && !(isLeft || isRight)))) {
          continue;
        }
      }
      minDistance = distanceToPointer;
      selectedScenario = scenario;
    }
  }
  return selectedScenario;
}

+ (CGPoint)centroidOfLayers:(NSArray<DEVisualLayoutLayer __kindof *> *)layers
{
  CGPoint result = CGPointZero;
  for (DEVisualLayoutLayer __kindof *layer in layers) {
    CGPoint layerCenter =
      CGPointMake(layer.origin.x + layer.size.width.value / 2, layer.origin.y + layer.size.height.value / 2);
    result.x += layerCenter.x;
    result.y += layerCenter.y;
  }
  result.x /= layers.count;
  result.y /= layers.count;
  return result;
}

+ (NSArray<DEVisualLayoutLayer __kindof *> *)findLayersWithIDs:(NSSet<NSNumber *> *)ids
                                                   inHierarchy:(DEVisualLayoutLayer __kindof *)root
{
  __block NSMutableArray<DEVisualLayoutLayer __kindof *> *result = [NSMutableArray new];
  [root forEach:^(__kindof DEVisualLayoutLayer *_Nonnull layer, DEVisualLayoutContainer *_Nullable parent, BOOL *stop) {
    if ([ids containsObject:@(layer.identifier)]) {
      [result addObject:layer];
    }
  }];
  return result;
}

+ (void)hitTestPoint:(CGPoint)point
         inHierarchy:(DEVisualLayoutLayer __kindof *)layer
              result:(NSMutableSet<NSNumber *> *)result
{
  CGRect currentRect = CGRectMake(0, 0, layer.size.width.value, layer.size.height.value);
  if (CGRectContainsPoint(currentRect, point)) {
    [result addObject:@(layer.identifier)];
  }

  DEVisualLayoutContainer *asContainer = [layer asContainer];
  if (asContainer) {
    for (DEVisualLayoutLayer __kindof *child in asContainer.children) {
      CGPoint convertedPoint = CGPointMake(point.x - child.origin.x, point.y - child.origin.y);
      [self hitTestPoint:convertedPoint inHierarchy:child result:result];
    }
  }
}

+ (std::optional<CGPoint>)convertPoint:(CGPoint)point
                          fromAncestor:(DEVisualLayoutLayer __kindof *)initialCoordinateSystem
                          toDescendant:(DEVisualLayoutLayer __kindof *)desiredCoordinateSystem
{
  if (initialCoordinateSystem.identifier == desiredCoordinateSystem.identifier) {
    return point;
  }
  DEVisualLayoutContainer *asContainer = [initialCoordinateSystem asContainer];
  if (asContainer) {
    for (DEVisualLayoutLayer __kindof *child in asContainer.children) {
      auto result = [self convertPoint:CGPointMake(point.x - child.origin.x, point.y - child.origin.y)
                          fromAncestor:child
                          toDescendant:desiredCoordinateSystem];
      if (result.has_value()) {
        return result;
      }
    }
  }
  return std::nullopt;
}

+ (std::optional<CGPoint>)convertPoint:(CGPoint)point
                        fromDescendant:(DEVisualLayoutLayer __kindof *)initialCoordinateSystem
                            toAncestor:(DEVisualLayoutLayer __kindof *)desiredCoordinateSystem
{
  if (initialCoordinateSystem.identifier == desiredCoordinateSystem.identifier) {
    return point;
  }
  DEVisualLayoutContainer *asContainer = [desiredCoordinateSystem asContainer];
  if (asContainer) {
    for (DEVisualLayoutLayer __kindof *child in asContainer.children) {
      auto result = [self convertPoint:CGPointMake(point.x + child.origin.x, point.y + child.origin.y)
                        fromDescendant:initialCoordinateSystem
                            toAncestor:child];
      if (result.has_value()) {
        return result;
      }
    }
  }
  return std::nullopt;
}

@end
