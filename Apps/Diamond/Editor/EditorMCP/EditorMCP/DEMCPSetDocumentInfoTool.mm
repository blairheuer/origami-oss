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

#import "DEMCPSetDocumentInfoTool.h"

#import <Common/DDocumentInfoModel.h>
#import <EditorLib/DEDocument.h>
#import <EditorLib/DEDocumentController.h>
#import <EditorLib/DEDocumentRegistry.h>
#import <EditorMCP/DEMCPDocumentInfoTool.h>
#import <MCPServer/DEMCPToolResult.h>
#import <Utils/DESafeAccess.h>

NS_ASSUME_NONNULL_BEGIN

/// The video file `path` names, or nil when it isn't an absolute path to a readable .mov, .mp4 or .m4v file.
static NSURL *_Nullable _previewVideoURL(NSString *path)
{
  BOOL isDirectory = NO;
  if (!path.isAbsolutePath || ![@[ @"mov", @"mp4", @"m4v" ] containsObject:path.pathExtension.lowercaseString] ||
      ![NSFileManager.defaultManager fileExistsAtPath:path isDirectory:&isDirectory] || isDirectory ||
      ![NSFileManager.defaultManager isReadableFileAtPath:path]) {
    return nil;
  }
  return [NSURL fileURLWithPath:path isDirectory:NO];
}

static DDocumentInfoModel *_modelWithField(DDocumentInfoModel *model, NSString *field, NSString *value)
{
  if ([field isEqualToString:@"name"]) {
    return [model modelWithName:value];
  }
  if ([field isEqualToString:@"description"]) {
    return [model modelWithDetailedDescription:value];
  }
  if ([field isEqualToString:@"author"]) {
    return [model modelWithAuthor:value];
  }
  return [model modelWithVersion:value];
}

@implementation DEMCPSetDocumentInfoTool {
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
  return @"set_document_info";
}

- (NSString *)toolDescription
{
  return @"Sets an open document's Document Info. Fields left out keep their value; an empty string clears one. It saves with the document but has no undo, and it doesn't make earlier reads stale.";
}

- (NSDictionary<NSString *, id> *)inputSchema
{
  return @{
    @"type" : @"object",
    @"properties" : @ {
      @"document" : @ {@"type" : @"string", @"description" : @"The `document` id from list_documents."},
      @"name" : @ {@"type" : @"string"},
      @"description" : @ {@"type" : @"string"},
      @"author" : @ {@"type" : @"string"},
      @"version" : @ {@"type" : @"string"},
      @"previewVideo" : @ {
        @"type" : @"string",
        @"description" :
          @"Absolute path to a video file, such as a screen recording of the Viewer. It is copied into the document."
      },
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
  NSString *const previewVideo = DESafeString(arguments[@"previewVideo"]);
  if (arguments[@"previewVideo"] != nil && !previewVideo) {
    DESafeCallBlock(completion,
                    [DEMCPToolResult errorWithMessage:@"`previewVideo` must be a string. Nothing was changed."]);
    return;
  }
  NSURL *const previewVideoURL = previewVideo.length > 0 ? _previewVideoURL(previewVideo) : nil;
  if (previewVideo.length > 0 && !previewVideoURL) {
    DESafeCallBlock(
      completion,
      [DEMCPToolResult
        errorWithMessage:[NSString
                           stringWithFormat:@"%@ isn't a readable .mov, .mp4 or .m4v file. Nothing was changed.",
                                            previewVideo]]);
    return;
  }
  if (previewVideoURL) {
    NSError *error = nil;
    if (![document updatePreviewVideoURL:previewVideoURL error:&error]) {
      DESafeCallBlock(
        completion,
        [DEMCPToolResult
          errorWithMessage:[NSString stringWithFormat:@"Couldn't copy %@ into the document: %@. Nothing was changed.",
                                                      previewVideo,
                                                      error.localizedDescription ?: @"unknown error"]]);
      return;
    }
  }

  DDocumentInfoModel *model = document.infoModel ?: [DDocumentInfoModel defaultInfoModel];
  if (previewVideo && previewVideo.length == 0) {
    model = [model modelByClearingPreviewVideo];
  }
  for (NSString *field in @[ @"name", @"description", @"author", @"version" ]) {
    if (arguments[field] == nil) {
      continue;
    }
    NSString *const value = DESafeString(arguments[field]);
    if (!value) {
      DESafeCallBlock(
        completion,
        [DEMCPToolResult
          errorWithMessage:[NSString stringWithFormat:@"`%@` must be a string. Nothing was changed.", field]]);
      return;
    }
    model = _modelWithField(model, field, value);
  }
  document.infoModel = model;
  DESafeCallBlock(completion, [DEMCPToolResult successWithJSONObject:DEMCPDocumentInfoJSON(document.infoModel)]);
}

@end

NS_ASSUME_NONNULL_END
