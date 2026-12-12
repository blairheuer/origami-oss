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
#import <diamond/foundation/render_state.h>

@class DEDocumentController;
@class DEModelController;

NS_ASSUME_NONNULL_BEGIN

/**
 `render_tree`: the layers the Viewer draws right now, as the renderer receives them: every layout, loop copy and component
 already resolved, each layer with its render properties, front to back.
 */
D_FINAL_CLASS
@interface DEMCPRenderTreeTool : NSObject <DEMCPTool>

D_INIT_AND_NEW_UNAVAILABLE

- (instancetype)initWithDocumentController:(DEDocumentController *)documentController NS_DESIGNATED_INITIALIZER;

/// The tool's result without `document` and `revision` for a render state at `frame`; with `since`, only what changed
/// after that frame unless the tree itself changed. Main thread only.
+ (NSDictionary<NSString *, id> *)treeForRenderState:(const diamond::engine::RenderState &)renderState
                                               frame:(int64_t)frame
                                               since:(nullable NSNumber *)since
                                     modelController:(DEModelController *)modelController;

@end

NS_ASSUME_NONNULL_END
