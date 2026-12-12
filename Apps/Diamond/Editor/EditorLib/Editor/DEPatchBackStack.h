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
#import <Utils/DDefines.h>

NS_ASSUME_NONNULL_BEGIN

@class DEEditorFocus;
@class DEPatchGraphSearchQuery;
@class DEPatchIndexPathModel;
@protocol DEPatchBackStackObserver;

/**
 DEPatchBackStack tracks the current container that is being displayed in the editor
 along with information about how one got to that container, so that you can navigate
 up and down the stack of containers. In general, one can navigate to the following:

 - The document root
 - A component main
 - An instance of a component in the document root, a component main, or another component instance

 This gets calls to reset the stack to a main, push on instances, or pop instances
 to update the stack to one of the possibilities above.

 Additionally, this tracks the last focus for the document root and for components,
 so that when you navigate back to something, the last focus is restored. The document
 root also has multiple renderers which represent artboards, so we can store a different
 focus for each of these as well, which complicates things a bit. Each component always
 has the same renderer, so it can only remember one focus, but this would support multiple
 if we ever have canvas inside components with multiple renderers.

 Because this tracks the path that was used to get to the current container, it is used
 both when populating a stack to pop out (in the top for layer components) and to determine
 which component instance to observe in the engine.
 */
D_FINAL_CLASS
@interface DEPatchBackStack : NSObject

/// Sets the root container identifier so we know what to use to reset to root.
- (void)setRootContainerID:(DEIdentifier)rootContainerID;

/// Resets the stack to the main of the given container (root or component).
- (void)resetToContainerMainID:(DEIdentifier)containerID selectedRendererID:(DEIdentifier)selectedRenderer;

/// Pushes on the container instance inside the current container.
- (void)pushContainerMainID:(DEIdentifier)containerMainID
        containerInstanceID:(DEIdentifier)containerInstanceID
                  loopCount:(NSUInteger)loopCount;

/// Switches the top of the stack to the specified loop index, if possible.
- (void)changeToLoopIndex:(NSUInteger)loopIndex;

/// Removes information about the container and switches to the root if it was active.
- (void)removeContainerMainID:(DEIdentifier)containerMainID;

/// Pops the current container, which moves the top to the previous level.
/// Will go to the document root if popping a container main.
- (void)pop;

/// Pops up to the level with the specified container.
/// Will go to the document root if the container is not found.
- (void)popToContainerMainID:(DEIdentifier)containerMainID;

/// Whether you can pop the current stack.
- (BOOL)canPop;

/// Stores the focus for the top container, so that it can be restored when revisiting
/// this container later. This should be called before pushing/poppping/switching.
- (void)storeCurrentFocusForTopContainer:(DEEditorFocus *)currentFocus;

- (void)storeCurrentPatchGraphSearchQueryForTopContainer:(DEPatchGraphSearchQuery *)searchQuery;

/// The main the stack starts from: the root, or a component main entered directly. The top item's observed instance
/// path is relative to it.
@property (nonatomic, readonly, assign) DEIdentifier baseContainerID;
/// The main container identifier for the top item.
@property (nonatomic, readonly, assign) DEIdentifier topContainerID;
/// The renderer identifier for the top item.
@property (nonatomic, readonly, assign) DEIdentifier topRendererID;
/// The main container focus for the top item.
@property (nullable, nonatomic, readonly, strong) DEEditorFocus *topFocus;
/// The observed instance path for the top item.
@property (nullable, nonatomic, readonly, strong) DEPatchIndexPathModel *topObservedInstancePath;
/// The observed loop index for the top item.
@property (nonatomic, readonly, assign) NSUInteger topLoopIndex;
/// The total loop count for the top item.
@property (nonatomic, readonly, assign) NSUInteger topLoopCount;
/// The whole patch graph search query for the top item.
@property (nullable, nonatomic, readonly, strong) DEPatchGraphSearchQuery *topSearchQuery;

- (void)addObserver:(id<DEPatchBackStackObserver>)observer;
- (void)removeObserver:(id<DEPatchBackStackObserver>)observer;

/// Legacy set of instance identifiers up to but excluding the last item.
- (NSArray<NSNumber /* DEIdentifier */ *> *)identifiers;

@end

@protocol DEPatchBackStackObserver <NSObject>

- (void)patchBackStackUpdated:(DEPatchBackStack *)stack;

@end

NS_ASSUME_NONNULL_END
