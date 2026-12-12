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

#import "DEMCPShowTool.h"

#import <DEReportObjC/DEReportObjC.h>
#import <EditorLib/DEDocument.h>
#import <EditorLib/DEDocumentController.h>
#import <EditorLib/DEDocumentRegistry.h>
#import <EditorLib/DEEditor.h>
#import <EditorLib/DEModelController.h>
#import <EditorMCP/DEMCPDocumentComponent.h>
#import <EditorMCP/DEMCPEditorStateTool.h>
#import <EditorMCP/DEMCPInstanceTarget.h>
#import <EditorMCP/DEMCPPatchLocation.h>
#import <MCPServer/DEMCPToolResult.h>
#import <Model/DECompactIdentifierRegistry.h>
#import <Model/DEComposition.h>
#import <Model/DEPatchModel.h>
#import <Utils/DESafeAccess.h>
#import <Utils/NSArray+DAdditions.h>

static const NSUInteger kDEMCPShowMaximumIDs = 50;
static NSString *const kDEMCPShowRoot = @"root";

NS_ASSUME_NONNULL_BEGIN

@implementation DEMCPShowTool {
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
  return @"show";
}

- (NSString *)toolDescription
{
  return @"Takes the user to patches and layers in the document's window.\n"
         @"\n"
         @"- `container` and `ids`: enter the container, select the ids and frame them. Empty `ids` only navigates.\n"
         @"- `path`: go to one instance of a component.\n"
         @"\n"
         @"Call show first before edit's tidyUp or comment.";
}

- (NSDictionary<NSString *, id> *)inputSchema
{
  return @{
    @"type" : @"object",
    @"properties" : @ {
      @"document" : @ {@"type" : @"string", @"description" : @"The `document` id from list_documents."},
      @"container" : @ {@"type" : @"string", @"description" : @"\"root\" or the component prototype that holds `ids`."},
      @"ids" : @ {
        @"type" : @"array",
        @"items" : @ {@"type" : @"string"},
        @"description" : @"Patches and layers in `container`, at most 50.",
      },
      @"path" : @ {
        @"type" : @"array",
        @"description" :
          @"The component instances from the root to the one the user means. Pass it for the instance the user means; without it, show opens the main component, with default values instead of the ones the user sees.",
        @"items" : @ {
          @"type" : @"object",
          @"properties" : @ {
            @"instance" : @ {@"type" : @"string", @"description" : @"Instance id in the container that holds it."},
            @"loopIndex" : @ {
              @"type" : @"integer",
              @"description" :
                @"Above 0 needs the engine's loop count. If it isn't reported yet, show stops in the holding container and says so."
            },
          },
          @"required" : @[ @"instance" ],
        },
      },
    },
    @"required" : @[ @"document", @"container" ],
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
  return [[[self class] showWithArguments:arguments editor:editor modelController:modelController]
    mapSuccess:^id(id JSONObject) {
      NSMutableDictionary<NSString *, id> *const result = [NSMutableDictionary dictionary];
      result[@"document"] = sessionIdentifier;
      result[@"revision"] = @(modelController.revision);
      [result addEntriesFromDictionary:DESafeDictionary(JSONObject) ?: @ {}];
      return [DEMCPToolResult successWithJSONObject:result];
    }
    error:^id(NSString *message) {
      return [DEMCPToolResult errorWithMessage:message];
    }];
}

+ (DEMCPToolResult *)showWithArguments:(NSDictionary<NSString *, id> *)arguments
                                editor:(DEEditor *)editor
                       modelController:(DEModelController *)modelController
{
  DEReportMustFixIfNotMainThread();
  DEComposition *const composition = modelController.composition;
  DEMCPInstanceTarget *const target = [DEMCPInstanceTarget targetWithArguments:arguments
                                                               modelController:modelController];
  DEPatchContainer *const container = target.container;
  if (!container) {
    return [DEMCPToolResult errorWithMessage:target.errorMessage ?: @"Invalid `container` or `path`."];
  }
  NSString *const containerName = DEMCPContainerKey(container);
  DEMCPDocumentComponent *const component = target.component;

  NSArray *const shortIDs = DESafeArray(arguments[@"ids"]) ?: @[];
  if (shortIDs.count > kDEMCPShowMaximumIDs) {
    return
      [DEMCPToolResult errorWithMessage:[NSString stringWithFormat:@"At most %lu ids at a time; got %lu.",
                                                                   static_cast<unsigned long>(kDEMCPShowMaximumIDs),
                                                                   static_cast<unsigned long>(shortIDs.count)]];
  }
  NSArray<NSString *> *const unknownIDs = [shortIDs filter:^BOOL(id shortID) {
    NSString *const string = DESafeString(shortID);
    return !string || !DEMCPPatchForShortID(string, container, modelController);
  }];
  if (unknownIDs.count > 0) {
    return [DEMCPToolResult
      errorWithMessage:[NSString stringWithFormat:@"Not patches or layers of %@: %@. Use the ids read shows for it.",
                                                  containerName,
                                                  [unknownIDs componentsJoinedByString:@", "]]];
  }
  NSArray<NSNumber *> *const patches = [shortIDs map:^id(NSString *shortID) {
    return @(DEMCPPatchForShortID(shortID, container, modelController).identifier);
  }];

  const DEIdentifier pendingInstance = [editor showPatches:patches
                                               inContainer:container
                                              instancePath:target.instancePath];
  if (pendingInstance != DEIdentifierInvalid) {
    DEPatchContainer *const shown = editor.currentContainer;
    NSString *const pendingID =
      [[modelController compactIdentifierRegistryForContainer:shown] compactStringForIdentifier:pendingInstance]
      ?: [NSString stringWithFormat:@"%llx", pendingInstance];
    return [DEMCPToolResult
      errorWithMessage:
        [NSString
          stringWithFormat:@"Stopped in %@: the loop index for instance %@ needs its loop "
                           @"count, which the engine reports once %@ is shown. Call show again with the same "
                           @"arguments; if it stops here again, the instance loops fewer times than that index.",
                           shown ? DEMCPContainerKey(shown) : kDEMCPShowRoot,
                           pendingID,
                           shown ? DEMCPContainerKey(shown) : kDEMCPShowRoot]];
  }
  NSMutableDictionary<NSString *, id> *const state = [[DEMCPEditorStateTool stateOfEditor:editor
                                                                          modelController:modelController] mutableCopy];
  const NSUInteger instanceCount = component && !target.instancePath
    ? [[DEMCPDocumentComponent instanceCountsOfComposition:composition] countForObject:containerName]
    : 0;
  if (instanceCount > 0) {
    NSString *const name = component.component.name;
    state[@"note"] =
      [NSString stringWithFormat:
                  @"Opened the main component of %@, which shows default values. %@ has %lu "
                  @"instance%@ in this document, each with its own values: to show the one the user means, call show "
                  @"with its `path` (find instance ids with read of the root and of the components that contain them).",
                  name,
                  name,
                  static_cast<unsigned long>(instanceCount),
                  instanceCount == 1 ? @"" : @"s"];
  }
  return [DEMCPToolResult successWithJSONObject:state];
}

@end

NS_ASSUME_NONNULL_END
