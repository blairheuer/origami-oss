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

#import <Foundation/Foundation.h>

#import <MCPServer/DEMCPTool.h>
#import <Utils/DDefines.h>

@class DEDocumentController;
@class DEMCPAgentDocs;
@class DEModelController;
@class DEPatchLibrary;

NS_ASSUME_NONNULL_BEGIN

/**
 `describe`: the patches and layers Origami offers (built-ins and installed libraries), as the patch and layer picker
 does, plus a document's own components when given one. Without `prototypes`, every item's prototype, name and one-line description. With `prototypes`, each one's ports
 (types, defaults, options, ranges, layer port tags) from its definition, and its documentation; `detail: "full"` adds the
 long-form agent documentation. With `types`, the catalog of value types.
 */
D_FINAL_CLASS
@interface DEMCPDescribeTool : NSObject <DEMCPTool>

D_INIT_AND_NEW_UNAVAILABLE

- (instancetype)initWithDocumentController:(DEDocumentController *)documentController
                              patchLibrary:(DEPatchLibrary *)patchLibrary NS_DESIGNATED_INITIALIZER;

/// The tool's result for the arguments, or `{ error }`. Main thread only.
+ (NSDictionary<NSString *, id> *)describeWithArguments:(NSDictionary<NSString *, id> *)arguments
                                           patchLibrary:(DEPatchLibrary *)patchLibrary
                                        modelController:(nullable DEModelController *)modelController
                                                   docs:(DEMCPAgentDocs *)docs;

@end

NS_ASSUME_NONNULL_END
