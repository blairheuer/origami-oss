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

#import "DEMCPEditorStateTool.h"

#import <DEDevice/DEDeviceInfo.h>
#import <DEReportObjC/DEReportObjC.h>
#import <EditorLib/DEDocument.h>
#import <EditorLib/DEDocumentController.h>
#import <EditorLib/DEDocumentRegistry.h>
#import <EditorLib/DEEditor.h>
#import <EditorLib/DEEditorControllerInterface.h>
#import <EditorLib/DEModelController.h>
#import <EditorLib/DEPatchBackStack.h>
#import <EditorMCP/DEMCPDeviceJSON.h>
#import <EditorMCP/DEMCPPatchLocation.h>
#import <EditorMCP/DEMCPSetPausedTool.h>
#import <EditorRemodel/DEEditorFocus.h>
#import <EditorUtils/DEEditorDefines.h>
#import <MCPServer/DEMCPToolResult.h>
#import <Model/DECompactIdentifierRegistry.h>
#import <Model/DEComposition.h>
#import <Model/DEPatchModel.h>
#import <Model/DEPatchModel+Classifications.h>
#import <Model/DEPatchModel+Search.h>
#import <Model/NSNumber+DEIdentifier.h>
#import <Utils/DESafeAccess.h>
#import <Utils/NSArray+DAdditions.h>

NS_ASSUME_NONNULL_BEGIN

static NSString *_focusName(DEEditorResponder responder)
{
  switch (responder) {
    case DEEditorResponderViewer:
      return @"viewer";
    case DEEditorResponderPatchEditor:
      return @"patchEditor";
    case DEEditorResponderLayers:
      return @"layers";
    default:
      DECReportMustFix(@"Unknown DEEditorResponder %tu", static_cast<NSUInteger>(responder));
      return @"unknown";
  }
}

@implementation DEMCPEditorStateTool {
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
  return @"editor_state";
}

- (NSString *)toolDescription
{
  return @"Returns where the user is in the window, what they selected, and the document's device.\n"
         @"\n"
         @"Reading the result: `observing` is `viewer` (the root as it runs), `instance` (the last instance in `path`) or `defaults` (a main component with default inputs). `paused` means the Viewer isn't running; set_paused resumes it.";
}

- (NSDictionary<NSString *, id> *)inputSchema
{
  return @{
    @"type" : @"object",
    @"properties" : @ {
      @"document" : @ {@"type" : @"string", @"description" : @"The `document` id from list_documents."},
    },
    @"required" : @[ @"document" ],
  };
}

- (void)resultForArguments:(NSDictionary<NSString *, id> *)arguments completion:(DEMCPToolCompletion)completion
{
  DESafeCallBlock(completion, [self _resultForArguments:arguments]);
}

- (DEMCPToolResult *)_resultForArguments:(NSDictionary<NSString *, id> *)arguments
{
  NSString *const sessionIdentifier = DESafeString(arguments[@"document"]);
  if (!sessionIdentifier) {
    return [DEMCPToolResult errorWithMessage:@"Missing `document`. Call list_documents for the open documents."];
  }
  DEDocument *const document = DESafeCastToClass(
    [_documentController.documentRegistry documentForSessionIdentifier:sessionIdentifier], DEDocument);
  if (!document) {
    return [DEMCPToolResult
      errorWithMessage:[NSString stringWithFormat:@"Unknown document: %@. Call list_documents for the open documents.",
                                                  sessionIdentifier]];
  }
  DEModelController *const modelController = document.modelController;
  DEEditor *const editor = modelController.editor;
  if (!editor) {
    return [DEMCPToolResult
      errorWithMessage:[NSString stringWithFormat:@"Document %@ has no editor window yet.", sessionIdentifier]];
  }
  NSMutableDictionary<NSString *, id> *const result = [NSMutableDictionary dictionary];
  result[@"document"] = sessionIdentifier;
  result[@"revision"] = @(modelController.revision);
  [result addEntriesFromDictionary:[[self class] stateOfEditor:editor modelController:modelController]];
  return [DEMCPToolResult successWithJSONObject:result];
}

+ (NSDictionary<NSString *, id> *)stateOfEditor:(DEEditor *)editor modelController:(DEModelController *)modelController
{
  DEReportMustFixIfNotMainThread();
  NSMutableDictionary<NSString *, id> *const state = [NSMutableDictionary dictionary];
  if (DEDeviceInfo *const device = modelController.device) {
    state[@"device"] = DEMCPDeviceJSON(device, modelController.deviceColor);
  }
  if (id<DEEditorControllerInterface> const window =
        DESafeCastToProtocol(editor.delegate, DEEditorControllerInterface)) {
    [state addEntriesFromDictionary:DEMCPPauseState(window)];
  }
  DEPatchContainer *const container = editor.currentContainer;
  if (!container) {
    return state;
  }
  state[@"container"] = DEMCPContainerKey(container);
  if (!container.isRoot) {
    state[@"name"] = container.name;
  }

  DEPatchBackStack *const stack = editor.patchBackStack;
  DEPatchContainer *const base = [editor findContainerInCurrentPatchStackWithID:stack.baseContainerID];
  NSArray<NSDictionary<NSString *, id> *> *const path =
    base ? DEMCPInstancePathEntries(base, stack.topObservedInstancePath, modelController) : @[];
  if (path.count > 0) {
    state[@"path"] = path;
  }
  state[@"observing"] = container.isRoot ? @"viewer" : (path.count > 0 ? @"instance" : @"defaults");
  if (stack.topLoopCount > 1) {
    state[@"loop"] = @{@"index" : @(stack.topLoopIndex), @"count" : @(stack.topLoopCount)};
  }

  DEEditorFocus *const focus = editor.focus;
  state[@"focus"] = _focusName(focus.responder);
  DECompactIdentifierRegistry *const registry = [modelController compactIdentifierRegistryForContainer:container];
  NSArray<DEPatchInstance *> *const selected = [focus.selectedPatches ?: @[] map:^id _Nullable(NSNumber *identifier) {
    return [container findPatchWithIdentifier:identifier.deIdentifierValue];
  }];
  NSArray<NSString *> * (^const idsOf)(NSArray<DEPatchInstance *> *) =
    ^NSArray<NSString *> *(NSArray<DEPatchInstance *> *patches)
  {
    return [patches map:^id _Nullable(DEPatchInstance *patch) {
      return [registry compactStringForIdentifier:patch.identifier];
    }];
  };
  state[@"selection"] = @{
    @"patches" : idsOf([selected filter:^BOOL(DEPatchInstance *patch) {
      return !patch.isLayer;
    }]),
    @"layers" : idsOf([selected filter:^BOOL(DEPatchInstance *patch) {
      return patch.isLayer;
    }]),
  };
  return state;
}

@end

NS_ASSUME_NONNULL_END
