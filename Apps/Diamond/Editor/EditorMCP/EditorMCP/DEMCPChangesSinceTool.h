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
@class DEModelController;

NS_ASSUME_NONNULL_BEGIN

/**
 `changes_since`: what changed in a document since a revision the agent read, in the read's vocabulary
 (`Docs/plans/OrigamiMCPReadFormat.md`, Delta updates). Full deltas only for the containers the agent keeps current
 (`components`, default the root); other changed components are only named, so the agent decides whether to read them.
 */
D_FINAL_CLASS
@interface DEMCPChangesSinceTool : NSObject <DEMCPTool>

D_INIT_AND_NEW_UNAVAILABLE

- (instancetype)initWithDocumentController:(DEDocumentController *)documentController NS_DESIGNATED_INITIALIZER;

/// The tool's result without `document`: `status`, `revision`, and with changes `fromRevision`, `containers`,
/// `componentsAdded`, `componentsRemoved` and `otherChanges`. Main thread only.
+ (NSDictionary<NSString *, id> *)changesSinceRevision:(uint64_t)revision
                                            components:(NSArray<NSString *> *)components
                                       modelController:(DEModelController *)modelController;

@end

NS_ASSUME_NONNULL_END
