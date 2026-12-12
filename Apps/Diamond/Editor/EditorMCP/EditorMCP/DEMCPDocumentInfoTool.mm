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

#import "DEMCPDocumentInfoTool.h"

#import <Common/DDocumentInfoModel.h>
#import <EditorLib/DEDocument.h>
#import <EditorLib/DEDocumentController.h>
#import <EditorLib/DEDocumentRegistry.h>
#import <MCPServer/DEMCPToolResult.h>
#import <Utils/DESafeAccess.h>

NS_ASSUME_NONNULL_BEGIN

NSDictionary<NSString *, NSString *> *DEMCPDocumentInfoJSON(DDocumentInfoModel *_Nullable infoModel)
{
  NSMutableDictionary<NSString *, NSString *> *const info = [NSMutableDictionary dictionary];
  NSString *const name = infoModel.name;
  NSString *const description = infoModel.detailedDescription;
  NSString *const author = infoModel.author;
  NSString *const version = infoModel.version;
  if (name.length > 0) {
    info[@"name"] = name;
  }
  if (description.length > 0) {
    info[@"description"] = description;
  }
  if (author.length > 0) {
    info[@"author"] = author;
  }
  if (version.length > 0) {
    info[@"version"] = version;
  }
  NSString *const previewVideo = infoModel.previewVideoPath;
  if (previewVideo.length > 0) {
    info[@"previewVideo"] = previewVideo;
  }
  return info;
}

@implementation DEMCPDocumentInfoTool {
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
  return @"document_info";
}

- (NSString *)toolDescription
{
  return @"Returns an open document's Document Info: name, description, author, version and preview video.";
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
  DESafeCallBlock(completion, [DEMCPToolResult successWithJSONObject:DEMCPDocumentInfoJSON(document.infoModel)]);
}

@end

NS_ASSUME_NONNULL_END
