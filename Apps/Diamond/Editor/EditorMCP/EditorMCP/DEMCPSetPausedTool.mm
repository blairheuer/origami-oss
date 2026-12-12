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

#import "DEMCPSetPausedTool.h"

#import <EditorLib/DEDocument.h>
#import <EditorLib/DEDocumentController.h>
#import <EditorLib/DEDocumentRegistry.h>
#import <EditorLib/DEEditor.h>
#import <EditorLib/DEEditorControllerInterface.h>
#import <EditorLib/DEModelController.h>
#import <MCPServer/DEMCPToolResult.h>
#import <Utils/DESafeAccess.h>

NS_ASSUME_NONNULL_BEGIN

NSDictionary<NSString *, id> *DEMCPPauseState(id<DEEditorControllerInterface> window)
{
  if (!window.viewerPaused) {
    return @{@"paused" : @NO};
  }
  const BOOL byAgent = window.prototypePauseOverride == DEPrototypePauseOverridePaused;
  return @{@"paused" : @YES, @"pausedBy" : byAgent ? @"agent" : @"background"};
}

@implementation DEMCPSetPausedTool {
  DEDocumentController *_documentController;
}

- (instancetype)initWithDocumentController:(DEDocumentController *)documentController
{
  self = [super init];
  if (self) {
    _documentController = documentController;
  }
  return self;
}

- (NSString *)name
{
  return @"set_paused";
}

- (NSString *)toolDescription
{
  return @"Pauses or resumes the prototype. With Pause background documents on, Origami Studio pauses a document's "
         @"prototype while its window isn't on screen: viewer_image refuses and render_tree, runtime_values and logs "
         @"stop advancing. editor_state shows `paused`.";
}

- (NSDictionary<NSString *, id> *)inputSchema
{
  return @{
    @"type" : @"object",
    @"properties" : @ {
      @"document" : @ {@"type" : @"string", @"description" : @"The `document` id from list_documents."},
      @"paused" : @ {
        @"type" : @"boolean",
        @"description" : @"false keeps it running in the background until you pause it. true pauses it until you "
                         @"resume it or the user returns to the document."
      },
    },
    @"required" : @[ @"document", @"paused" ],
  };
}

- (void)resultForArguments:(NSDictionary<NSString *, id> *)arguments completion:(DEMCPToolCompletion)completion
{
  NSString *const sessionIdentifier = DESafeString(arguments[@"document"]);
  DEDocument *const document = sessionIdentifier
    ? DESafeCastToClass([_documentController.documentRegistry documentForSessionIdentifier:sessionIdentifier],
                        DEDocument)
    : nil;
  if (!document) {
    DESafeCallBlock(
      completion,
      [DEMCPToolResult
        errorWithMessage:[NSString stringWithFormat:@"Unknown document: %@. Call list_documents for the open "
                                                    @"documents.",
                                                    sessionIdentifier ?: @"(missing)"]]);
    return;
  }
  NSNumber *const paused = DESafeNumber(arguments[@"paused"]);
  if (!paused) {
    DESafeCallBlock(completion, [DEMCPToolResult errorWithMessage:@"`paused` must be true or false."]);
    return;
  }
  id<DEEditorControllerInterface> const window =
    DESafeCastToProtocol(document.modelController.editor.delegate, DEEditorControllerInterface);
  if (!window) {
    DESafeCallBlock(
      completion,
      [DEMCPToolResult
        errorWithMessage:[NSString stringWithFormat:@"Document %@ has no editor window yet.", sessionIdentifier]]);
    return;
  }
  [window overridePrototypePausing:paused.boolValue ? DEPrototypePauseOverridePaused : DEPrototypePauseOverrideRunning
                        completion:^{
                          NSMutableDictionary<NSString *, id> *const result = [DEMCPPauseState(window) mutableCopy];
                          result[@"document"] = sessionIdentifier;
                          DESafeCallBlock(completion, [DEMCPToolResult successWithJSONObject:result]);
                        }];
}

@end

NS_ASSUME_NONNULL_END
