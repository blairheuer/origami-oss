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
@class DEModelController;

NS_ASSUME_NONNULL_BEGIN

/**
 `editor_state`: where the user is in a document's window: the container shown (root or a component), how the editor got
 there through component instances, which values it observes, which panel has focus, what is selected, and the device the
 document is shown on. Ids are the short ids of the reads.
 */
D_FINAL_CLASS
@interface DEMCPEditorStateTool : NSObject <DEMCPTool>

D_INIT_AND_NEW_UNAVAILABLE

- (instancetype)initWithDocumentController:(DEDocumentController *)documentController NS_DESIGNATED_INITIALIZER;

/// The tool's result without `document` and `revision`. Main thread only.
+ (NSDictionary<NSString *, id> *)stateOfEditor:(DEEditor *)editor modelController:(DEModelController *)modelController;

@end

NS_ASSUME_NONNULL_END
