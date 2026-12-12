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

#import "DEMCPListDocumentsTool.h"

#import <unistd.h>

#import <EditorLib/DEDocument.h>
#import <EditorLib/DEDocumentController.h>
#import <EditorLib/DEDocumentRegistry.h>
#import <EditorLib/DEModelController.h>
#import <MCPServer/DEMCPToolResult.h>
#import <Utils/DESafeAccess.h>
#import <Utils/NSArray+DAdditions.h>

NS_ASSUME_NONNULL_BEGIN

@implementation DEMCPListDocumentsTool {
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
  return @"list_documents";
}

- (NSString *)toolDescription
{
  return @"Lists open Origami documents with the `document` id every other tool takes. `app` tells apart several Origami Studio builds running at once.";
}

- (NSDictionary<NSString *, id> *)inputSchema
{
  return @{@"type" : @"object", @"properties" : @ {}};
}

- (void)resultForArguments:(NSDictionary<NSString *, id> *)arguments completion:(DEMCPToolCompletion)completion
{
  DESafeCallBlock(completion, [self _resultForArguments:arguments]);
}

- (DEMCPToolResult *)_resultForArguments:(NSDictionary<NSString *, id> *)arguments
{
  DEDocumentRegistry *const registry = _documentController.documentRegistry;
  NSDictionary<NSString *, id> *const info = NSBundle.mainBundle.infoDictionary;
  NSDictionary<NSString *, id> *const app = @{
    @"name" : info[@"CFBundleName"] ?: @"Origami Studio",
    @"version" : info[@"CFBundleShortVersionString"] ?: @"0",
    @"path" : NSBundle.mainBundle.bundlePath,
    @"pid" : @(getpid()),
  };
  NSArray<NSDictionary<NSString *, id> *> *const documents =
    [_documentController.documentsOrderedFrontToBack map:^id _Nullable(DEDocument *document) {
      NSString *const sessionIdentifier = [registry sessionIdentifierForDocument:document];
      if (!sessionIdentifier) {
        return nil;
      }
      return @{
        @"document" : sessionIdentifier,
        @"name" : document.displayName ?: @"",
        @"path" : document.fileURL.path ?: [NSNull null],
        @"revision" : @(document.modelController.revision),
        @"app" : app,
      };
    }];
  return [DEMCPToolResult successWithJSONObject:@{@"documents" : documents}];
}

@end

NS_ASSUME_NONNULL_END
