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
 `{ "op": "setType", "id", "type": "<name>" }`: the patch editor's Change Type, to one of the names describe lists in the
 patch's `variableTypes`. The ports that follow the type change with it, and Origami keeps the values and connections it can.
 A JavaScript patch rebuilds its ports from its script. A global broadcaster with receivers is refused, because the editor
 asks the user what to do with them.
 */
D_FINAL_CLASS
@interface DEMCPSetTypeOperation : NSObject <DEMCPEditOperation>
@end

NS_ASSUME_NONNULL_END
