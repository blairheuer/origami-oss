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

#import <EditorLib/DELayout.h>
#import <Utils/DDefines.h>

NS_ASSUME_NONNULL_BEGIN

@class DESnappingGuide;
/**
 A possible layout scenario calculated via speculative layout.
*/
@interface DEVisualLayoutScenario : NSObject

/// The original input hierarchy. This is the baseline in which we simulate this scenario.
@property (nonatomic, readonly, strong) DEVisualLayoutContainer *inputHierarchy;

/// The root of the scenario. It will be the parent in which the subject was added.
@property (nonatomic, readonly, strong) DEVisualLayoutContainer *hierarchy;

/// The layers that were selected during this scenario. There are all sublayers of hierarchy.
@property (nonatomic, readonly, copy) NSArray<DEVisualLayoutLayer __kindof *> *selectedLayers;

/// The parent of the subject.
@property (nonatomic, readonly, strong) DEVisualLayoutContainer *parent;

/**
 The subject layer of the scenario. If the speculation was around adding a layer, this will be it.
 This is a pointer to one of the layers in hierarchy
 */
@property (nullable, nonatomic, readonly, strong) DEVisualLayoutLayer __kindof *subject;

/// The layout direction used for the container in which the subject was added.
@property (nonatomic, readonly, assign) DEContainerDirection direction;

/// The layout alignment used for the container in which the subject was added.
@property (nonatomic, readonly, assign) DEContainerAlignment alignment;

/// The index in which the subject lives inside the array of children of the parent
@property (nonatomic, readonly, assign) NSUInteger insertionPoint;

D_INIT_AND_NEW_UNAVAILABLE

- (instancetype)initWithInputHierarchy:(DEVisualLayoutContainer *)inputHierarchy
                             hierarchy:(DEVisualLayoutContainer *)hierarchy
                        selectedLayers:(NSArray<DEVisualLayoutLayer __kindof *> *)selectedLayers
                                parent:(DEVisualLayoutContainer *)parent
                               subject:(nullable DEVisualLayoutLayer __kindof *)subject
                             direction:(DEContainerDirection)direction
                             alignment:(DEContainerAlignment)alignment
                        insertionPoint:(NSUInteger)insertionPoint;

@end

@interface DEVisualLayout : NSObject

/**
 Given a layer hierarchy and an additional layer to add to this hierarchy, this method returns
 all possible layer hierarchies resulting from adding the and inferring some layout attributes
 of the new parent.

 The argument `selectedLayers` is used by the user to indicate where the layer should be placed.
 The new layer can only be added as a sibling or a child of a selected layer. If no selected layer
 is provided, the root would be considered as the only possible parent.

 When adding a layer four things need to be guessed:
 - The parent of that layer
 - The alignment of the parent
 - The direction of the parent
 - The position in which to insert the layer in the parent

 @param layer the layer that we are trying to add
 @param root the root of the existing hierarchy
 @param selectedLayers zero or more layers contained in `root`
 @return a possibly empty list of scenarios.
 @see DEVisualLayoutScenario

 */
+ (NSArray<DEVisualLayoutScenario *> *)possibleTargetsForLayer:(DEVisualLayoutLayer *)layer
                                                   inHierarchy:(DEVisualLayoutContainer *)root
                                                selectedLayers:(NSArray<DEVisualLayoutLayer *> *)selectedLayers;

/**
 Given a list of possible scenarios, this method selects the most fitting one based on the pointer position.
 It may take into account the distance to the subject or which layer is being hovered but those are all implementation details.

 @param possibleScenarios a possibly list of scenarios previously computed
 @param pointerPosition the absolute position of the pointer in the coordinate space of the input root
 @return the most fitting scenario based on the criteria or nil if no scenario is relevant or available.
 */
+ (nullable DEVisualLayoutScenario *)selectScenario:(NSArray<DEVisualLayoutScenario *> *)possibleScenarios
                             basedOnPointerPosition:(DEPosition)pointerPosition;

/**
 Given a layer hierarchy and a subset of its direct children, this method returns all possible scenarios in which
 the selected layers where reordered, adjacent to each other, into all possible insertion points

 Example:
 Given a parent with 4 children. If I start dragging the third, this method will return four scenarios:
 - The selected layer moved to index 0
 - The selected layer moved to index 1
 - The selected layer moved to index 2 (which is the same case as the input hierarchy)
 - The selected layer moved to index 3
 */
+ (NSArray<DEVisualLayoutScenario *> *)possibleTargetsForReorderingLayers:
                                         (NSArray<DEVisualLayoutLayer __kindof *> *)layers
                                                              inHierarchy:(DEVisualLayoutContainer *)root;

/**
 Given a list of possible scenarios for reordering layers, this method selects the most fitting one based exclusively on the pointer position.
 It does not take into account which layers are being hovered since, if you are outside the bounds of the parent, we may want to move the layer
 to the beginning or end of its children list

 @param possibleScenarios the list of possible scenarios calculated with +[DEVisualLayout possivleTargetsForReoderingLayers:inHierarchy:]
 @param pointerPosition the absolute position of the pointer in the coordinate space of the input root
 */
+ (nullable DEVisualLayoutScenario *)selectScenarioForReorderingLayers:
                                       (NSArray<DEVisualLayoutScenario *> *)possibleScenarios
                                                basedOnPointerPosition:(DEPosition)pointerPosition;

/**
 Given a hierarchy and one sublayer in this hierarchy, returns the snapping guides that would set the layer being resized to either Auto or Grow

 @param layer the layer being resized, which has to be a sublayer of root
 @param root the root layer in which the resizing is happening
 */
+ (NSArray<__kindof DESnappingGuide *> *)snappingGuidesForResizingLayer:(DEVisualLayoutLayer __kindof *)layer
                                                            inHierarchy:(DEVisualLayoutContainer *)root;

@end

NS_ASSUME_NONNULL_END
