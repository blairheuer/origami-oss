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
 `{ "op": "setScope", "id", "scope": "Local" | "Global" }`: a Variable Broadcaster's Scope menu. A Local broadcaster reaches
 the receivers linked to it in its container; a Global one reaches, by name and type, global receivers in its container and
 every component inside it. A Receiver's scope follows what its `In[0]` links to. Making a global broadcaster with receivers
 Local is refused when no broadcaster above would take them over, because the editor asks the user first.
 */
D_FINAL_CLASS
@interface DEMCPSetScopeOperation : NSObject <DEMCPEditOperation>
@end

NS_ASSUME_NONNULL_END
