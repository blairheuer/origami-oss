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

#import <EditorMCP/DEMCPEditOperation.h>
#import <Utils/DDefines.h>

NS_ASSUME_NONNULL_BEGIN

/**
 `{ "op": "unlink", "id", "name", "as" }`: the editor's Unlink Component on an instance in the container. The instance
 gets its own copy of the component, a new document component named `name` (default: the instance's name) that no
 longer follows the original. `as` names the instance (`created`) and the new component (`components`).
 */
D_FINAL_CLASS
@interface DEMCPUnlinkOperation : NSObject <DEMCPEditOperation>
@end

NS_ASSUME_NONNULL_END
