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
#import <EditorLib/DEInsertionControllerInterface.h>
#import <PatchPickerCore/DEPatchPickerType.h>
#import <Utils/DDefines.h>

NS_ASSUME_NONNULL_BEGIN

@class DEModelController;
@class DEPatchLibrary;
@protocol DEPatchPickerAsyncSectionController;
@protocol DEPatchPickerSectionController;
@protocol DEPatchSuggestionsLoggingProvider;
@protocol DEPatchSuggestionsProvider;
@protocol DEPatchSuggestionsUIProvider;

/**
 The patch picker controller manages the popover that can be opened to insert new layers/patches.
 The patch picker controller can optionally suggest patches based on editor focus, as well as showing
 patches that are installed from component libraries.
 */
@interface DEPatchPickerController : NSObject <DEInsertionControllerInterface>

D_INIT_AND_NEW_UNAVAILABLE

/**
 Main initializer for the patch picker controller.
 @param patchLibrary The patch library containing all the information about loaded patches and component libraries
 @param modelController The controller that wraps a loaded Origami prototype and handles updating the model when editor actions occur
 @param editorInterface This is the primary API that the picker controller can use to get information from the editor
 @param patchSuggestionsProvider The suggestions implementation to use to suggest patches. If nil then no suggestions will show
 @param additionalSections Provides additional, custom UI sections that we will render as entry points in the picker. Eventually, sections will drive the entire picker.
 @param asyncResultProviders These providers can inject async results into the patch picker
 */
- (instancetype)initWithPatchLibrary:(DEPatchLibrary *)patchLibrary
                     modelController:(DEModelController *)modelController
                     editorInterface:(id<DEEditorControllerInterface>)editorInterface
            patchSuggestionsProvider:(nullable id<DEPatchSuggestionsProvider>)patchSuggestionsProvider
          patchSuggestionsUIProvider:(nullable id<DEPatchSuggestionsUIProvider>)patchSuggestionsUIProvider
     patchSuggestionsLoggingProvider:(nullable id<DEPatchSuggestionsLoggingProvider>)patchSuggestionsLoggingProvider
                  additionalSections:(NSArray<id<DEPatchPickerSectionController>> *)additionalSections
                asyncResultProviders:(NSArray<id<DEPatchPickerAsyncSectionController>> *)asyncResultProviders
  NS_DESIGNATED_INITIALIZER;

@end

NS_ASSUME_NONNULL_END
