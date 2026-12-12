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

#import "DEMCPListComponentsTool.h"

#import <EditorLib/DEDocument.h>
#import <EditorLib/DEDocumentController.h>
#import <EditorLib/DEDocumentRegistry.h>
#import <EditorLib/DEModelController.h>
#import <EditorMCP/DEMCPDocumentComponent.h>
#import <EditorMCP/DEMCPReadDocument.h>
#import <MCPServer/DEMCPToolResult.h>
#import <Model/DEComposition.h>
#import <Model/DEPatchEditorData.h>
#import <Model/DEPatchEditorDataLibraryInfo.h>
#import <Model/DEPatchModel.h>
#import <Model/DEPatchModel+Classifications.h>
#import <Utils/DESafeAccess.h>
#import <Utils/NSArray+DAdditions.h>

NS_ASSUME_NONNULL_BEGIN

static NSDictionary<NSString *, id> *_entryForComponent(DEMCPDocumentComponent *documentComponent,
                                                        NSUInteger instanceCount)
{
  DEComponent *const component = documentComponent.component;
  NSMutableDictionary<NSString *, id> *const entry = [NSMutableDictionary dictionary];
  entry[@"component"] = component.prototype;
  entry[@"name"] = component.name;
  entry[@"kind"] = component.isLayer ? @"layer" : @"patch";
  entry[@"instances"] = @(instanceCount);
  if (documentComponent.external) {
    entry[@"external"] = @YES;
  }
  NSString *const documentation = component.editorData.libraryInfo.details;
  NSString *const firstLine =
    [[documentation stringByTrimmingCharactersInSet:NSCharacterSet.whitespaceAndNewlineCharacterSet]
      componentsSeparatedByCharactersInSet:NSCharacterSet.newlineCharacterSet]
      .firstObject;
  if (firstLine.length > 0) {
    entry[@"documentation"] = firstLine;
  }
  return entry;
}

@implementation DEMCPListComponentsTool {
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
  return @"list_components";
}

- (NSString *)toolDescription
{
  return @"Lists a document's components with the `component` prototype read takes, and the first line of each one's documentation.";
}

- (NSDictionary<NSString *, id> *)inputSchema
{
  return @{
    @"type" : @"object",
    @"properties" : @ {
      @"document" :
        @ {@"type" : @"string", @"description" : @"The `document` id from list_documents. Pass this or `path`."},
      @"path" :
        @ {@"type" : @"string", @"description" : @"The absolute path to a .origami file, instead of `document`."},
    },
  };
}

- (void)resultForArguments:(NSDictionary<NSString *, id> *)arguments completion:(DEMCPToolCompletion)completion
{
  DEMCPReadDocument(arguments, _documentController, ^(DEDocument *document, NSString *error) {
    DESafeCallBlock(completion,
                    error ? [DEMCPToolResult errorWithMessage:error]
                          : [self _resultForArguments:arguments document:document]);
  });
}

- (DEMCPToolResult *)_resultForArguments:(NSDictionary<NSString *, id> *)arguments document:(DEDocument *)document
{
  DEComposition *const composition = document.modelController.composition;

  NSCountedSet<NSString *> *const instanceCounts = [DEMCPDocumentComponent instanceCountsOfComposition:composition];

  NSArray<NSDictionary<NSString *, id> *> *const components = [[DEMCPDocumentComponent
    componentsOfComposition:composition] map:^id(DEMCPDocumentComponent *documentComponent) {
    return _entryForComponent(documentComponent, [instanceCounts countForObject:documentComponent.component.prototype]);
  }];
  NSMutableDictionary<NSString *, id> *const result = [@{@"components" : components} mutableCopy];
  if (NSString *const path = DESafeString(arguments[@"path"])) {
    result[@"path"] = path;
    result[@"editable"] = @NO;
  } else {
    result[@"document"] = arguments[@"document"];
  }
  return [DEMCPToolResult successWithJSONObject:result];
}

@end

NS_ASSUME_NONNULL_END
