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

#ifndef DE_DEPatchView_h
#define DE_DEPatchView_h

#import <optional>

#import <DEView/DEView.h>
#import <EditorLib/DEGraphComponentResponder.h>
#import <EditorLib/DEPatchViewLayout.h>
#import <EditorLib/DEPortValueViewController.h>
#import <Model/DEIdentifier.h>
#import <Utils/DDefines.h>

#import "DEPatchPortView.h"

@class DEComponentIndexPath;
@class DEConnectionDraggingTarget;
@class DEDoubleClickGestureRecognizer;
@class DEEditorFocus;
@class DEModelController;
@class DEPanGestureRecognizer;
@class DEPatchContainer;
@class DEPatchInstance;
@class DEPatchSelectionView;
@class DEPatchView;
@class DEPatchViewLayout;
@class DEPortValuesManager;
@class DEResourceManager;
@class DESimpleMouseDownGestureRecognizer;
@class DESystemLookup;
@class DEValueFormatter;
@protocol DEPatchObserver;

typedef NS_ENUM(NSUInteger, DEPatchViewDragMode) {
  DEPatchViewDragModeNone,
  DEPatchViewDragModePatch,
  DEPatchViewDragModePortCount,
};

enum DEPatchSearchStyle {
  DEPatchSearchStyleNotSearching,
  DEPatchSearchStyleNotMatched,
  DEPatchSearchStyleMatchedNotActive,
  DEPatchSearchStyleMatchedActive,
};

NS_ASSUME_NONNULL_BEGIN

@protocol DEPatchViewDelegate <DEGraphPatchEvents,
                               DEMediaPreviewComponentResponder,
                               DEGraphPatchTitleEvents,
                               DEGraphWirelessEvents,
                               DEGraphPatchMovement,
                               DEGraphPortDotEvents>

- (void)patchClickedDuringInsertion:(DEIdentifier)patch;
- (void)rightClickSelectionForPatch:(DEIdentifier)patch;
- (nullable NSMenu *)contextMenuForNativePatch:(DEIdentifier)patch;
- (void)patchLayerPreviewSingleClicked:(DEIdentifier)patch;
- (BOOL)hasTypeMenuForNativePath:(DEIdentifier)patch;
- (void)contextMenuChangeNumberOfInputs:(NSUInteger)inputCount forPatch:(DEPatchInstance *)patch;
- (void)contextMenuChangeNumberOfOutputs:(NSUInteger)inputCount forPatch:(DEPatchInstance *)patch;
- (void)patchPortCountBeganChanging:(DEIdentifier)patch;
- (void)patchPortCountEndedChanging:(DEIdentifier)patch;
- (void)updatePatchEditingPortCountFieldInWindow:(CGPoint)locationInWindow
                                 shouldShowCount:(BOOL)shouldShowCount
                                            text:(NSAttributedString *)text;
- (void)autoLayoutSelectedPatches:(NSArray<NSNumber *> *)patches;
- (void)autoLayoutComment:(DEIdentifier)commentIdentifier;
- (void)showExtendedValue:(nullable DEPortValueViewController *)portValueViewController
           componentIndex:(NSUInteger)componentIndex
                  editing:(BOOL)editing
                    force:(BOOL)force;
- (BOOL)shouldDismissExtendedPortViewUsingMouseLocation:(CGPoint)mouseLocationInWindow;
- (BOOL)isDisplayingExtendedViewForPortController:(DEPortValueViewController *)portValueViewController
                                   editingSubport:(NSUInteger)editingSubport;
- (CGPoint)originInEditorPosition:(CGPoint)position;
- (void)updatePatchLayout:(DEPatchViewLayout *)patchViewLayout;

- (BOOL)isTopPatchForHoverEvents:(DEPatchView *)patchView atPoint:(NSPoint)point;

- (DEPatchViewLayout *)patchLayoutByID:(DEIdentifier)patchID;
- (BOOL)canEditCurrentContainer;

@end

/**
 * This is an abstract base class for the patch view. Use a subclass of this for a specific patch.
 */
@interface DEPatchView : DEView <DEPatchPortViewDelegate>

D_INIT_AND_NEW_UNAVAILABLE

/**
 Use this the first time a patch model is going to be mounted. It will calculate layout

 @param instance The patch instance to associate with this view.
 */
- (void)mountPatch:(DEPatchInstance *)instance;

/**
 Use this to export the patch as an image
 */
- (NSImage *)imageRepresentation;

/**
 Renders `rect`, in the view's coordinates, at `scale` pixels per point, for
 exports that need a fixed resolution or controls drawn outside the bounds.
 */
- (NSBitmapImageRep *)bitmapImageRepForRect:(CGRect)rect scale:(CGFloat)scale;

// Set this using -mountPatchModel
@property (nonatomic, readonly, strong) DEPatchInstance *patch;
@property (nonatomic, readonly, assign) DEIdentifier patchID;

/**
 When set to true we will hide and delay content updates until we are onscreen again.
 */
@property (nonatomic, assign) BOOL isOffscreen;

/**
 This will render a patch "dimmed" because it hasn't yet been committed.
 */
@property (nonatomic, assign) BOOL isStillBeingInserted;

/**
 This property allows the selection color to render with the AI gradient branding. Currently unused.
 */
@property (nonatomic, assign) BOOL isOrigamiAISelectionMode;

/**
 Rendering style for search.
 */
@property (nonatomic, assign) enum DEPatchSearchStyle searchStyle;
@property (nullable, nonatomic, strong) DEEditorFocus *focus;
@property (nullable, nonatomic, strong) DEPortValuesManager *portValuesManager;
@property (nullable, nonatomic, strong) DEResourceManager *resourceManager;
@property (nullable, nonatomic, strong) DESystemLookup *systemLookup;
@property (nullable, nonatomic, strong) DEValueFormatter *valueFormatter;
@property (nullable, nonatomic, strong) DEPatchContainer *currentContainer;

@property (nonatomic, readonly, weak) DEModelController *modelController;
@property (nonatomic, assign) CGFloat contentsScale;
@property (nonatomic, assign) CGFloat magnification;
@property (nonatomic, readonly, weak) id<DEPatchViewDelegate> delegate;
@property (nonatomic, readonly) CALayer *backgroundLayer;
@property (nonatomic, assign) DEPatchViewDragMode dragMode;
@property (nonatomic, readonly) DEPatchSelectionView *selectionView;
@property (nonatomic, copy) NSSet<NSNumber *> *connectedPorts;
@property (nonatomic, copy) NSSet<NSNumber *> *loopedPorts;

@property (nonatomic, readonly) BOOL isEditingTitle;

// Info drawer properties that are updated at runtime, so not part of layout.
@property (nonatomic, assign) std::optional<CGFloat> evaluationPercent;
@property (nonatomic, assign) NSUInteger loopCount;

/*
 Default construtor. Always use this for proper initialization.
 */
- (instancetype)initWithPatch:(DEPatchInstance *)patch
                     delegate:(id<DEPatchViewDelegate>)delegate
              modelController:(DEModelController *)modelController
               valueFormatter:(DEValueFormatter *)valueFormatter
              resourceManager:(DEResourceManager *)resourceManager NS_DESIGNATED_INITIALIZER;
D_INIT_WITH_CODER_AND_FRAME_UNAVAILABLE

- (nullable DEComponentIndexPath *)nextEditingPortInForwardDirection:(BOOL)isForward;

- (void)forceOneComponentUpdateEvenOffscreen;

/*
 Call this in subclasses when an input changes. This is already called when properties defined on this base class are changed.
 When this is triggered eventually reconfigureIfNeeded will be called.
 */
- (void)setNeedsReconfiguration;

/*
 Call this to force reconfiguration immediately.
 */
- (void)reconfigureIfNeeded;

/*
 This will be called during the view layout pass. Subclasses should override this to update their appearance lazily.
 */
- (void)reconfigure;

/*
 Helper during the initialization of subclasses so layers can be tacked on after the base layers are
 initialized.
 */
- (void)setupViewsAndLayers;

- (BOOL)gestureRecognizerShouldBegin:(NSGestureRecognizer *)gestureRecognizer;
- (BOOL)gestureRecognizer:(NSGestureRecognizer *)gestureRecognizer
  shouldRecognizeSimultaneouslyWithGestureRecognizer:(NSGestureRecognizer *)otherGestureRecognizer;
- (void)mouseDownOnPatch:(DESimpleMouseDownGestureRecognizer *)recognizer;
- (void)doubleClick:(DEDoubleClickGestureRecognizer *)recognizer;
- (void)dragOnPatch:(DEPanGestureRecognizer *)recognizer;
- (BOOL)isDraggingPatch;
- (void)rightClickSelectionForPatch:(NSGestureRecognizer *)recognizer;

/*
 Notify the patch on hover events while dragging a connection from an output port.
 */
- (void)connectionDragEnteredFrame;
- (void)connectionDragEventAtPoint:(CGPoint)point;
- (void)connectionDragExitedFrame;
- (void)connectionCompletedForTarget:(DEConnectionDraggingTarget *)target;

/*
 This can be used to show the port as "accented" to indicate a drop event would
 make a new connection to this port. Used in association with snapping to provide more
 clarity about where the connection is going to go. Set to DEIdentifierInvalid to remove.
 */
- (void)setInputPortAsConnectionCreationTarget:(DEIdentifier)portID;

#pragma mark - Colors/Dimmed

/// Tells the patch to update colors.
- (void)updatePatchColors;
/// Tells the patch to update the dimmed state.
- (void)updateDimmed;

#pragma mark - Observation

- (void)addObserver:(id<DEPatchObserver>)observer;

- (void)removeObservers;

@end

NS_ASSUME_NONNULL_END
#endif // DE_DEPatchView_h
