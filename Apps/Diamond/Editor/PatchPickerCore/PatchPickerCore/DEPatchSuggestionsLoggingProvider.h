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

#import <PatchPickerCore/DEPatchPickerType.h>

NS_ASSUME_NONNULL_BEGIN

@class DEPatchLibraryMain;
@class DEPatchSuggestionModel;
@protocol DEPatchSuggestionsLoggingContext;

/**
 An optional protocol that can be implemented by a patch suggestions provider (or a custom object) and will receive certain
 hooks where analytics data can be logged from.

 Note that it's likely that whatever instance conforms to this will hold additional internal state. These hooks are meant to be the logging points,
 but logging objects may keep track of state across various sessions/user actions.
 */
@protocol DEPatchSuggestionsLoggingProvider <NSObject>

/**
 Will be called whenever the patch picker shows suggestions. Will be called even if suggestions is empty.
 */
- (void)loggingProviderDidSuggestPatches:(id<DEPatchSuggestionsLoggingContext>)context
                        suggestedPatches:(NSArray<DEPatchSuggestionModel *> *)suggestions;

/**
 Called when a suggestion was selected from the patch picker.
 */
- (void)loggingProviderDidAcceptSuggestion:(id<DEPatchSuggestionsLoggingContext>)context
                          withSearchFilter:(NSString *)searchFilter
                                suggestion:(DEPatchSuggestionModel *)suggestion;

/**
 Called when the user cancels the patch picker (clicks off, escapes out etc.) without selecting a patch (any patch: suggestion or from library)
 */
- (void)loggingProviderPatchPickerCancelledWithoutSelectingPatch:(id<DEPatchSuggestionsLoggingContext>)context;

/**
 This is called when the user selects a patch from the picker, but the selection was *not* a suggestion. The suggestions array here could be empty, meaning
 we didn't show any suggestions to begin with. It's up to the logger implementation to decide what to do in these cases.
 */
- (void)loggingProviderSelectedPatchToConnectThatWasntSuggestedPatch:(id<DEPatchSuggestionsLoggingContext>)context
                                                    suggestedPatches:(NSArray<DEPatchSuggestionModel *> *)suggestions
                                                    withSearchFilter:(NSString *)searchFilter
                                                       selectedPatch:(DEPatchLibraryMain *)selectedPatch;

/**
 This event will always be called when the picker is closed. It won't be called when the picker switches tabs
 */
- (void)cleanupLoggingStateForClosedPicker;

@end

/**
 Provides information into the document/session that may be required for analytics logging
 */
@protocol DEPatchSuggestionsLoggingContext <NSObject>
// This is the identifier associated with the DEDocument
@property (nonatomic, readonly, strong) NSString *documentIdentifier;
@property (nullable, nonatomic, readonly, strong) NSString *previousDocumentIdentifier;
@property (nullable, nonatomic, readonly, strong) NSString *pixelcloudCode;
// The patch picker session identifier is generated when the picker is first invoked.
// It will remain the same even if the picker continues to be opened after insertion.
// This ID will be reset whenever the picker is explicitly cancelled
@property (nonatomic, readonly, strong) NSString *patchPickerSessionIdentifier;
// The suggestion identifier is unique for each suggestion -> decision (accept/reject).
// This means that this identifier will change more often than patchPickerSessionIdentifier.
@property (nonatomic, readonly, strong) NSString *suggestionIdentifier;
// Can be used to see if the picker is inserting layers or patches
@property (nonatomic, readonly) DEPatchPickerType pickerType;
@end

NS_ASSUME_NONNULL_END
