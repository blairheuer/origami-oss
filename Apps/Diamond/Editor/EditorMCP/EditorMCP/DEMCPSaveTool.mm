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

#import "DEMCPSaveTool.h"

#import <EditorLib/DEDocument.h>
#import <EditorLib/DEDocumentController.h>
#import <EditorLib/DEDocumentRegistry.h>
#import <MCPServer/DEMCPToolResult.h>
#import <Utils/DESafeAccess.h>

NS_ASSUME_NONNULL_BEGIN

@implementation DEMCPSaveTool {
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
  return @"save";
}

- (NSString *)toolDescription
{
  return @"Saves an open document to its file.";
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
  NSString *const identifier = DESafeString(arguments[@"document"]);
  if (!identifier.length) {
    DESafeCallBlock(
      completion, [DEMCPToolResult errorWithMessage:@"Missing document. Call list_documents for the open documents."]);
    return;
  }
  DEDocument *const document =
    DESafeCastToClass([_documentController.documentRegistry documentForSessionIdentifier:identifier], DEDocument);
  if (!document) {
    DESafeCallBlock(
      completion,
      [DEMCPToolResult
        errorWithMessage:[NSString
                           stringWithFormat:@"Unknown document: %@. Call list_documents for the open documents.",
                                            identifier]]);
    return;
  }
  NSURL *const url = document.fileURL;
  if (!url.isFileURL || document.isDraft) {
    DESafeCallBlock(
      completion,
      [DEMCPToolResult
        errorWithMessage:
          [NSString
            stringWithFormat:@"%@ has no file yet. Nothing was saved; ask the user to save it in Origami first.",
                             document.displayName]]);
    return;
  }
  NSString *const fileType = document.fileType;
  if (!fileType) {
    DESafeCallBlock(completion, [DEMCPToolResult errorWithMessage:@"The document is not ready to save."]);
    return;
  }
  [document saveToURL:url
               ofType:fileType
     forSaveOperation:NSSaveOperation
    completionHandler:^(NSError *_Nullable error) {
      DEMCPToolResult *const result = error
        ? [DEMCPToolResult errorWithMessage:error.localizedDescription ?: @"Couldn't save the document."]
        : [DEMCPToolResult successWithJSONObject:@ {@"path" : url.path ?: @""}];
      DESafeCallBlock(completion, result);
    }];
}

@end

NS_ASSUME_NONNULL_END
