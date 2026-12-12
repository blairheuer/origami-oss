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

#import <Model/DEEngineTypes.h>
#import <Model/DEIdentifier.h>
#import <Utils/DDefines.h>
#import <Utils/DPair.h>

NS_ASSUME_NONNULL_BEGIN

@class DEComponent;
@class DEEditableComponentWrapper;
@class DEEditor;
@class DEInsertionModel;
@class DEPatchEditorDataLibraryInfoExample;
@class DEPortModel;
@class DETypeInfo;
@class DEValue;

@protocol DEComponentPopoverPortCreator;

@protocol DEComponentPopoverMutationObserver;

/**
 This class is a helper object around insertion model mutations to make it easy to mutate a component.

 This class can have observers for the patch/port changes so that controllers can invalidate state + UI when needed
 */
D_FINAL_CLASS
@interface DEComponentPopoverMutationController : NSObject
D_INIT_AND_NEW_UNAVAILABLE

/**
 Creates a mutation controller for a Component. This manager is the API for all views editing this patch
 and will keep track of changes as well as applying mutations

 @param component The component being edited
 @param modelController An instance of the model controller so this can do insertions
 @return A controller instance that can be passed around and used to mutate data
 */
- (instancetype)initWithEditableComponent:(DEEditableComponentWrapper *)component
                                   editor:(DEEditor *)editor NS_DESIGNATED_INITIALIZER;

/// A convenience initializer that can take a regular DEComponent instead of an Editable Component Wrapper.
- (instancetype)initWithComponent:(DEComponent *)component editor:(DEEditor *)editor;

@property (nonatomic, readonly, strong) DEEditableComponentWrapper *currentComponent;
@property (nonatomic, readonly, strong) DEPatchEditorDataLibraryInfoExample *editingExample;

/**
 Sets the current example context for mutations

 @param example The example to apply example mutations to
 */
- (void)setExampleForEditing:(DEPatchEditorDataLibraryInfoExample *)example;

/**
 Adds an observer for mutation changes. This hook can be used to optimistically update the UI of the popover
 before a mutation has actually been applied

 @param observer The observer, conforming to DEComponentPopoverMutationObserver. Will be held weakly
 */
- (void)addObserver:(id<DEComponentPopoverMutationObserver>)observer;

/**
 Remove an observer. Observers are held weakly so this is not always required but if you want more control
 over observation removal then you can use this explicit API

 @param observer The observer to remove
 */
- (void)removeObserver:(id<DEComponentPopoverMutationObserver>)observer;

#pragma mark - Mutation Methods

- (void)mutateByUpdatingDocumentation:(NSString *)documentation;
- (void)mutateByUpdatingLongFormDocumentation:(NSString *)details;
- (void)mutateByUpdatingExampleImagesSemaphore:(NSString *)exampleImagesSemaphore;
- (void)mutateByUsingNewDocumentation;
- (void)mutateByUpdatingUseNewDocumentation:(BOOL)useNewDocumentation;
- (void)mutateByUpdatingDisableGeneratedPreviewImages:(BOOL)disableGeneratedPreviewImages;
- (void)mutateByUpdatingPreviewImagesDarkWash:(BOOL)previewImagesDarkWash;
- (void)mutateByUpdatingDefaultExampleImage:(DEValue *)value;
- (void)mutateByUpdatingName:(NSString *)name;
- (void)mutateByUpdatingPlatform:(nullable NSString *)platform;
- (void)mutateByUpdatingLibraryCategory:(NSString *)category;
- (void)mutateByDeletingPort:(DEPortModel *)port;
- (void)mutateByAddingPortsFromCreator:(id<DEComponentPopoverPortCreator>)creator
                               isInput:(BOOL)isInput
                              category:(nullable NSString *)category
                   orderWithCategories:(nullable NSArray<NSString *> *)orderedCategories;
- (void)mutateByAddingPorts:(NSArray<DEPortModel *> *)ports isInput:(BOOL)isInput;
- (void)mutateByAddingOutputPort;
- (void)mutateByUpdatingAliases:(NSArray<NSString *> *)aliases;
- (void)mutateByAddingExample;
- (void)mutateByDeletingExample:(DEPatchEditorDataLibraryInfoExample *)example;

#pragma mark - Reordering Ports
- (void)mutateByMovingInputsFrom:(NSIndexSet *)fromIndexes to:(NSUInteger)toIndex;
- (void)mutateByMovingOutputsFrom:(NSIndexSet *)fromIndexes to:(NSUInteger)toIndex;
- (void)mutateByMovingExampleFrom:(NSUInteger)fromIndex to:(NSUInteger)toIndex;
- (void)mutateByMovingPortsFromCategoryIndexes:(NSArray<DPair<NSString *, NSNumber *> *> *)sources
                                    toCategory:(NSString *)dest
                                 categoryIndex:(NSUInteger)destIndex
                                       isInput:(BOOL)isInput;
- (BOOL)mutatePortsByOrderingPortsByCategories:(NSArray<NSString *> *)categories isInput:(BOOL)isInput;

#pragma mark - Port Mutations

- (void)mutatePort:(DEPortModel *)port byUpdatingDocumentation:(NSString *)documentation;
- (void)mutatePort:(DEPortModel *)port byUpdatingName:(NSString *)name;
- (void)mutatePort:(DEPortModel *)port byUpdatingTag:(DEIdentifier)tag;
- (void)mutatePort:(DEPortModel *)port bySettingDefaultValue:(DEValue *)value;
- (void)mutatePort:(DEPortModel *)port byUpdatingType:(DETypeInfo *)typeInfo;
- (void)mutatePort:(DEPortModel *)port bySettingHideValue:(BOOL)hideValue;
- (void)mutatePort:(DEPortModel *)port bySettingLoopBehavior:(DEPortLoopBehavior)loopBehavior;
- (void)mutatePorts:(NSArray<DEPortModel *> *)ports bySettingLoopBehavior:(DEPortLoopBehavior)loopBehavior;
- (void)mutatePorts:(NSArray<DEPortModel *> *)ports byUpdatingCategory:(NSString *)category notify:(BOOL)notify;

// Min/Max - Passing null will clear out this constraint
- (void)mutatePort:(DEPortModel *)port byUpdatingMinValue:(nullable DEValue *)minValue;
- (void)mutatePort:(DEPortModel *)port byUpdatingMaxValue:(nullable DEValue *)maxValue;

// Enums
- (void)mutatePort:(DEPortModel *)port byUpdatingEnumOptions:(NSArray<NSString *> *)options;

#pragma mark - Example Mutations

- (void)mutateExampleByUpdatingName:(NSString *)name;
- (void)mutateExampleByUpdatingHeading:(NSString *)heading;
- (void)mutateExampleByUpdatingVideo:(NSString *)video;
- (void)mutateExampleByUpdatingFile:(NSString *)file;
- (void)mutateExampleByUpdatingCssCover:(BOOL)cssCover;

@end

@protocol DEComponentPopoverMutationObserver <NSObject>
- (void)componentPopoverDidMutateComponent:(DEEditableComponentWrapper *)component
                            insertionModel:(DEInsertionModel *)insertionModel;

/**
 @param port The port that was edited
 */
- (void)componentPopoverDidUpdatePortAfterMutations:(DEPortModel *)port;

- (void)componentPopoverDidChangeCategory:(NSString *)newCategory;

/**
 Some mutations may require UI changes (e.g. if a port title changes we need to update the list of ports).
 In those cases this will be called. The methods above should update the model, but not reload any UI
 */
- (void)componentPopoverReloadData;

- (void)componentPopoverDidAddInputPorts:(NSArray<DEPortModel *> *)inputPorts;

- (void)componentPopoverDidAddOutputPorts:(NSArray<DEPortModel *> *)outputPort;

- (void)componentPopoverDidAddExample:(DEPatchEditorDataLibraryInfoExample *)example;
@end

NS_ASSUME_NONNULL_END
