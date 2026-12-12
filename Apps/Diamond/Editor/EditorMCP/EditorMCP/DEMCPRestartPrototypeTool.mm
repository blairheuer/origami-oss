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

#import "DEMCPRestartPrototypeTool.h"

#import <EditorLib/DEDocument.h>
#import <EditorLib/DEDocumentController.h>
#import <EditorLib/DEDocumentRegistry.h>
#import <EditorLib/DEModelController.h>
#import <EditorLib/DEModelController+RuntimeValues.h>
#import <MCPServer/DEMCPToolResult.h>
#import <Utils/DESafeAccess.h>

NS_ASSUME_NONNULL_BEGIN

@implementation DEMCPRestartPrototypeTool {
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
  return @"restart_prototype";
}

- (NSString *)toolDescription
{
  return @"Restarts the prototype from its first frame. State, animations, runtime values and the log history start over.";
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
  NSString *const sessionIdentifier = DESafeString(arguments[@"document"]);
  if (!sessionIdentifier) {
    DESafeCallBlock(
      completion,
      [DEMCPToolResult errorWithMessage:@"Missing `document`. Call list_documents for the open documents."]);
    return;
  }
  DEDocument *const document = DESafeCastToClass(
    [_documentController.documentRegistry documentForSessionIdentifier:sessionIdentifier], DEDocument);
  if (!document) {
    DESafeCallBlock(
      completion,
      [DEMCPToolResult errorWithMessage:[NSString stringWithFormat:@"Unknown document: %@. Call list_documents "
                                                                   @"for the open documents.",
                                                                   sessionIdentifier]]);
    return;
  }
  [document.modelController restartPrototypeWithCompletion:^{
    DESafeCallBlock(completion, [DEMCPToolResult successWithJSONObject:@{
                      @"document" : sessionIdentifier,
                      @"restarted" : @YES
                    }]);
  }];
}

@end

NS_ASSUME_NONNULL_END
