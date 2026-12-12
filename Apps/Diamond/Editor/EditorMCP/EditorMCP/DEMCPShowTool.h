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
@class DEEditor;
@class DEMCPToolResult;
@class DEModelController;

NS_ASSUME_NONNULL_BEGIN

/**
 `show`: takes the user to patches and layers. Enters their container (through the component instances of `path`, so the
 editor shows that instance's values, or else the root or the main component), selects them and frames them. Returns
 `editor_state` afterwards.
 */
D_FINAL_CLASS
@interface DEMCPShowTool : NSObject <DEMCPTool>

D_INIT_AND_NEW_UNAVAILABLE

- (instancetype)initWithDocumentController:(DEDocumentController *)documentController NS_DESIGNATED_INITIALIZER;

/// The tool's result for `container`, `ids` and `path` (the arguments without `document`), without `document` and
/// `revision`. Main thread only.
+ (DEMCPToolResult *)showWithArguments:(NSDictionary<NSString *, id> *)arguments
                                editor:(DEEditor *)editor
                       modelController:(DEModelController *)modelController;

@end

NS_ASSUME_NONNULL_END
