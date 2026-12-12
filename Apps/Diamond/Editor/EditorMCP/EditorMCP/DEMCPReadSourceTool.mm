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

#import "DEMCPReadSourceTool.h"

#import <DEReportObjC/DEReportObjC.h>
#import <EditorLib/DEDocument.h>
#import <EditorLib/DEDocumentController.h>
#import <EditorLib/DEDocumentRegistry.h>
#import <EditorLib/DEModelController.h>
#import <EditorLib/DEModelController+JavaScriptSource.h>
#import <EditorMCP/DEMCPInstanceTarget.h>
#import <EditorMCP/DEMCPPatchLocation.h>
#import <MCPServer/DEMCPToolResult.h>
#import <Model/DECommonPatches.h>
#import <Model/DECompactIdentifierRegistry.h>
#import <Model/DEPatchModel.h>
#import <Model/DEPatchModel+Search.h>
#import <Model/DEPortModel.h>
#import <Model/DEValue.h>
#import <Utils/DESafeAccess.h>
#import <diamond/foundation/layer_ports.h>

NS_ASSUME_NONNULL_BEGIN

@implementation DEMCPReadSourceTool {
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
  return @"read_source";
}

- (NSString *)toolDescription
{
  return @"Returns a JavaScript patch's script or a Shader layer's SKSL. setSource changes every patch in `sharedWith` too.";
}

- (NSDictionary<NSString *, id> *)inputSchema
{
  return @{
    @"type" : @"object",
    @"properties" : @ {
      @"document" : @ {@"type" : @"string", @"description" : @"The `document` id from list_documents."},
      @"container" : @ {@"type" : @"string", @"description" : @"\"root\" or a component prototype."},
      @"id" : @ {@"type" : @"string", @"description" : @"The JavaScript patch or Shader layer, as read shows it."},
    },
    @"required" : @[ @"document", @"container", @"id" ],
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
      [DEMCPToolResult errorWithMessage:[NSString stringWithFormat:@"Unknown document: %@. Call list_documents "
                                                                   @"for the open documents.",
                                                                   sessionIdentifier ?: @"(missing)"]]);
    return;
  }
  NSDictionary<NSString *, id> *const source = [[self class] sourceWithArguments:arguments
                                                                 modelController:document.modelController];
  if (NSString *const error = DESafeString(source[@"error"])) {
    DESafeCallBlock(completion, [DEMCPToolResult errorWithMessage:error]);
    return;
  }
  NSMutableDictionary<NSString *, id> *const result = [NSMutableDictionary dictionaryWithObject:sessionIdentifier
                                                                                         forKey:@"document"];
  [result addEntriesFromDictionary:source];
  DESafeCallBlock(completion, [DEMCPToolResult successWithJSONObject:result]);
}

+ (NSDictionary<NSString *, id> *)sourceWithArguments:(NSDictionary<NSString *, id> *)arguments
                                      modelController:(DEModelController *)modelController
{
  DEReportMustFixIfNotMainThread();
  DEMCPInstanceTarget *const target =
    [DEMCPInstanceTarget targetWithArguments:@{@"container" : arguments[@"container"] ?: [NSNull null]}
                             modelController:modelController];
  DEPatchContainer *const container = target.container;
  if (!container) {
    return @{@"error" : target.errorMessage ?: @"Unknown container."};
  }
  NSString *const identifier = DESafeString(arguments[@"id"]) ?: @"";
  DEPatchInstance *const patch = DEMCPPatchForShortID(identifier, container, modelController);
  if (!patch) {
    return @{
      @"error" : [NSString stringWithFormat:@"No patch or layer %@ in %@.", identifier, DEMCPContainerKey(container)]
    };
  }

  NSMutableDictionary<NSString *, id> *const result = [NSMutableDictionary dictionary];
  result[@"revision"] = @(modelController.revision);
  result[@"container"] = DEMCPContainerKey(container);
  result[@"id"] = identifier;
  if ([patch.prototype isEqualToString:DEPatchPrototypeJavascript]) {
    result[@"kind"] = @"javascript";
    result[@"source"] = [modelController javaScriptSourceOfPatch:patch] ?: @"";
    NSMutableArray<NSDictionary<NSString *, id> *> *const sharedWith = [NSMutableArray array];
    [modelController
      enumerateJavaScriptPatchesSharingScriptOfPatch:patch
                                               block:^(DEPatchContainer *sharingContainer, DEPatchInstance *instance) {
                                                 if (instance.identifier == patch.identifier) {
                                                   return;
                                                 }
                                                 NSString *const shortID = [[modelController
                                                   compactIdentifierRegistryForContainer:sharingContainer]
                                                   compactStringForIdentifier:instance.identifier];
                                                 if (shortID) {
                                                   [sharedWith addObject:@ {
                                                     @"container" : DEMCPContainerKey(sharingContainer),
                                                     @"id" : shortID
                                                   }];
                                                 }
                                               }];
    if (sharedWith.count > 0) {
      result[@"sharedWith"] = sharedWith;
    }
    return result;
  }
  if ([patch.prototype isEqualToString:DEPatchPrototypeShaderLayer]) {
    DEPortModel *const sourcePort = [patch findInputPortWithTag:diamond::engine::LayerPorts::SHADER_SKSL_SOURCE];
    DEValue *const value =
      sourcePort ? [modelController staticPortValuesForContainer:container][@(sourcePort.identifier)] : nil;
    result[@"kind"] = @"shader";
    result[@"source"] = (value ?: sourcePort.defaultValue).stringValue ?: @"";
    return result;
  }
  return @{
    @"error" : [NSString stringWithFormat:@"%@ is %@: read_source works on JavaScript patches and Shader layers.",
                                          identifier,
                                          patch.prototype]
  };
}

@end

NS_ASSUME_NONNULL_END
