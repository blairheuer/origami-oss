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

#import <AppKit/AppKit.h>

@class DECodeEditorView;
@class DEEditor;
@class DEPatchPromptEditorAnalyticsSession;
@class DEPatchInstance;
@class DEPatchPromptRequestOutcome;
@class DEPatchPromptState;
@class DESystemPromptLibrary;
@protocol DEEditorControllerInterface;

NS_ASSUME_NONNULL_BEGIN

/// Called on the main thread when a request completes for the editor.
typedef void (^DEPatchPromptOutcomeBlock)(DEPatchPromptRequestOutcome *outcome);

/**
 Supplies the content-specific behavior behind the shared patch prompt editor
 (DEPatchPromptEditorViewController). A provider encapsulates
 everything that differs between content types — Javascript and shader — so the
 editor UI and flow can be shared unchanged. All methods are called on the main
 thread.
 */
@protocol DEPatchPromptEditorContentProvider <NSObject>

/// Called once after the editor has its editor + interface available, before any
/// other method that touches the model.
- (void)configureWithEditor:(DEEditor *)editor editorInterface:(id<DEEditorControllerInterface>)editorInterface;

#pragma mark - Code Editor

/// A fresh, unconfigured code editor view (with the right language/theme). The
/// editor installs scrolling and the debounced-editing plugin itself.
- (DECodeEditorView *)newCodeEditorView;

/// Debounce delay applied to manual edits before they are persisted.
- (NSTimeInterval)manualEditingDebounceDelay;

#pragma mark - Source

/// The current source for the patch (read from a file, port, etc.).
- (NSString *)loadCurrentSourceForInstance:(DEPatchInstance *)instance;

/// The default/boilerplate source, used to detect customization and to reset.
/// Returns nil when the content type has no resettable default.
- (nullable NSString *)defaultSourceTemplate;

/// Persist the given source to the patch model. Returns a human-readable error
/// message (e.g. shader compile errors) to display inline, or nil on success.
- (nullable NSString *)applySource:(NSString *)source forInstance:(DEPatchInstance *)instance;

/// Wrap freshly generated source before it is shown and saved (e.g. add a
/// provenance header). The default behavior is to return the source unchanged.
- (NSString *)decorateGeneratedSource:(NSString *)source promptState:(DEPatchPromptState *)promptState;

#pragma mark - System Prompt

/// The system prompt library backing the system-prompt dropdown.
- (DESystemPromptLibrary *)systemPromptLibrary;

#pragma mark - Requests

- (BOOL)hasActiveRequestForInstance:(DEPatchInstance *)instance;

- (nullable DEPatchPromptRequestOutcome *)consumePendingOutcomeForInstance:(DEPatchInstance *)instance;

- (void)submitGenerationForInstance:(DEPatchInstance *)instance
                             prompt:(NSString *)prompt
                         completion:(DEPatchPromptOutcomeBlock)completion;

- (void)submitEditForInstance:(DEPatchInstance *)instance
                   editPrompt:(NSString *)editPrompt
                currentSource:(NSString *)currentSource
                   completion:(DEPatchPromptOutcomeBlock)completion;

- (void)observeRequestForInstance:(DEPatchInstance *)instance completion:(DEPatchPromptOutcomeBlock)completion;

- (void)removeObserverForInstance:(DEPatchInstance *)instance;

- (void)cancelRequestForInstance:(DEPatchInstance *)instance;

#pragma mark - Prompt State (editor data)

/// The stored prompt history for the patch, or nil if none.
- (nullable DEPatchPromptState *)loadPromptStateForInstance:(DEPatchInstance *)instance;

/// Persist the prompt history into the patch's editor data.
- (void)storePromptState:(DEPatchPromptState *)state forInstance:(DEPatchInstance *)instance;

#pragma mark - More Menu + Analytics

/// Extra items appended to the "…" menu (e.g. Open JavaScript Console). Empty if none.
- (NSArray<NSMenuItem *> *)additionalMoreMenuItemsForInstance:(DEPatchInstance *)instance;

/// An analytics session for the editor, or nil to disable analytics.
- (nullable DEPatchPromptEditorAnalyticsSession *)makeAnalyticsSessionForInstance:(DEPatchInstance *)instance
                                                                  editorInterface:
                                                                    (id<DEEditorControllerInterface>)editorInterface;

@end

NS_ASSUME_NONNULL_END
