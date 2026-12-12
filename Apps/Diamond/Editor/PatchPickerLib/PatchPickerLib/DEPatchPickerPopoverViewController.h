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

#import <Cocoa/Cocoa.h>
#import <DYDesktop/DYContainerView.h>
#import <DYDesktop/DYView.h>
#import <EditorLib/DEPatchInfoDescriptionParser.h>
#import <EditorLib/DEPatchPickerAction.h>
#import <EditorLib/DEPatchPickerCollectionViewCategory.h>
#import <EditorLib/DEPatchPickerViewModel.h>
#import <Utils/DDefines.h>

#import "DEPatchPickerCollectionViewItem.h"
#import "DEPatchPickerToggleButtonComponent.h"

NS_ASSUME_NONNULL_BEGIN

@class DEModelController;
@class DEPatchLibrary;
@class DEPatchLibraryMain;
@class DEPatchMain;
@class DEPortModel;
@protocol DEEditorControllerInterface;
@protocol DEPatchPickerAsyncSectionController;
@protocol DEPatchPickerSectionController;
@protocol DEPatchPickerPopoverViewControllerDelegate;
@protocol DEPatchSuggestionsLoggingContext;
@protocol DEPatchSuggestionsLoggingProvider;
@protocol DEPatchSuggestionsProvider;
@protocol DEPatchSuggestionsUIProvider;

// Subclassing the backing view is necessary in order to make the NSPopover "triangle"
// the correct color. See also: https://stackoverflow.com/a/39572835
@interface DEPatchPickerPopoverStackView : DYContainerView
@end

/**
 This controller is used internally by DEPatchPickerController as the actual view controller
 that is managing the content of the actual NSPopover showing the patch picker
 */
@interface DEPatchPickerPopoverViewController : NSViewController <NSCollectionViewDelegate,
                                                                  NSCollectionViewDelegateFlowLayout,
                                                                  NSTextFieldDelegate,
                                                                  NSTouchBarDelegate,
                                                                  DEPatchInfoDescriptionParserDelegate,
                                                                  DEPatchPickerToggleButtonComponentDelegate,
                                                                  DEPatchPickerCollectionViewCategoryDelegate,
                                                                  DEPatchPickerCollectionViewItemDelegate>

D_INIT_AND_NEW_UNAVAILABLE
D_INIT_WITH_CODER_UNAVAILABLE
D_INIT_WITH_NIB_NAME_UNAVAILABLE

- (instancetype)initWithPatchType:(DEPatchPickerType)patchPickerType
                     patchLibrary:(DEPatchLibrary *)patchLibrary
         patchSuggestionsProvider:(nullable id<DEPatchSuggestionsProvider>)patchSuggestionsProvider
       patchSuggestionsUIProvider:(nullable id<DEPatchSuggestionsUIProvider>)patchSuggestionsUIProvider
  patchSuggestionsLoggingProvider:(nullable id<DEPatchSuggestionsLoggingProvider>)patchSuggestionsLoggingProvider
   patchSuggestionsLoggingContext:(nullable id<DEPatchSuggestionsLoggingContext>)patchSuggestionsLoggingContext
                  modelController:(DEModelController *)modelController
                  editorInterface:(id<DEEditorControllerInterface>)editorInterface
                    layersEnabled:(BOOL)layersEnabled
        selectedPatchesPrototypes:(NSArray<NSString *> *)selectedPatchesPrototypes
                      isReplacing:(BOOL)isReplacing
               additionalSections:(NSArray<id<DEPatchPickerSectionController>> *)additionalSections
             asyncResultProviders:(NSArray<id<DEPatchPickerAsyncSectionController>> *)asyncResultProviders
  NS_DESIGNATED_INITIALIZER;

- (DEPatchPickerType)activeTab;
- (void)setActiveTab:(DEPatchPickerType)tab;
- (void)switchToAdditionalSectionAtIndex:(NSUInteger)sectionIndex;
- (void)getComponentStoreSearchResults:(NSString *)searchText;

// Can be used to programatically select the patch being inserted (same result as hitting enter)
- (void)insertTheCurrentPatchBeingInserted;

@property (nonatomic, readwrite, strong) NSString *searchText;

#pragma mark - Common Properties

@property (nonatomic, readwrite, copy) DEDeviceInfo *device;
@property (nonatomic, readwrite, weak) id<DEPatchPickerPopoverViewControllerDelegate> delegate;
@property (nonatomic, readwrite, assign) BOOL showHidden;
@property (nonatomic, readwrite, assign) BOOL showResults;
@property (nonatomic, readwrite, assign) BOOL isReplacing;
@property (nonatomic, readwrite, assign) BOOL itemsLoaded;

#pragma mark - Graph Specific Properties

@property (nonatomic, readwrite, strong) DEPortModel *port;

@end

@protocol DEPatchPickerPopoverViewControllerDelegate <NSObject>

- (void)patchPickerPopoverController:(DEPatchPickerPopoverViewController *)controller
            didChooseDeleteComponent:(DEPatchLibraryMain *)main
                              ofType:(DEPatchPickerType)patchPickerType
                    withSuccessBlock:(void (^)())onSuccess;

- (void)patchPickerPopoverController:(DEPatchPickerPopoverViewController *)controller
                  didPickLibraryMain:(DEPatchLibraryMain *)main
      suggestedInsertedPortToConnect:(nullable NSNumber *)suggestedInsertedPortToConnect
            analyticsExtraDataFields:(NSDictionary<NSString *, id> *)analyticsExtraDataFields
                              ofType:(DEPatchPickerType)patchPickerType
                              action:(DEPatchPickerAction)action;

- (void)patchPickerPopoverController:(DEPatchPickerPopoverViewController *)controller
                 changedSelectedMain:(nullable DEPatchLibraryMain *)main
                   isPatchSuggestion:(BOOL)isPatchSuggestion
      suggestedInsertedPortToConnect:(nullable NSNumber *)suggestedInsertedPortToConnect;

// Called whenever we have no results and shouldn't be showing a preview
- (void)patchPickerPopoverControllerDeselectedMain:(DEPatchPickerPopoverViewController *)controller;

- (void)patchPickerPopoverControllerCancelled:(DEPatchPickerPopoverViewController *)controller;

- (void)patchPickerPopoverController:(DEPatchPickerPopoverViewController *)controller
                        didChangeTab:(DEPatchPickerType)tab;

- (BOOL)doesPatchHaveUpgrade:(id<DEPatchMain>)main;

- (void)patchPickerPopoverControllerUpdateComponents;

- (BOOL)currentContainerIsRoot;

- (nullable DEPatchInstance *)patchPickerPopoverControllerDidRequestCurrentlySelectedPatch:
  (DEPatchPickerPopoverViewController *)controller;

- (nullable DPair<DEPatchInstance *, DEPatchInstance *> *)
  patchPickerPopoverControllerDidRequestCurrentlySelectedConnectedPatches:
    (DEPatchPickerPopoverViewController *)controller;

- (nullable DPair<DEPortModel *, DEPortModel *> *)patchPickerPopoverControllerDidRequestConnectedPorts:
  (DEPatchPickerPopoverViewController *)controller;

- (nullable DEPortModel *)patchPickerPopoverControllerDidRequestCurrentlySelectedInputPort:
  (DEPatchPickerPopoverViewController *)controller;

- (nullable DEPortModel *)patchPickerPopoverControllerDidRequestCurrentlySelectedOutputPort:
  (DEPatchPickerPopoverViewController *)controller;

#pragma mark - Additional Sections API

// TODO: This API should become the default way for ALL communication from the picker.

// Called when the search icon is selected. Will show the standard UI when this fires
- (void)patchPickerDidSwitchToDefaultSections;

// Called before an additional section will render
- (void)patchPickerDidSwitchToAdditionalSection:(id<DEPatchPickerSectionController>)section;

@end

NS_ASSUME_NONNULL_END
