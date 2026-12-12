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
 `{ "op": "editComponent", "component": <prototype or $name>, … }`: what the component popover edits, through its
 `DEComponentPopoverMutationController`.
 - `name`; `about`, the one line describe lists; `documentation`, the longer text read and list_components show.
 - `addInputs` / `addOutputs`: `[{ "name", "type", "default", "documentation", "as", … }]`, appended in order; `type` is a
   name `read` shows (default Number). `as` names the patch inside the component that publishes the new port, so later
   operations can connect to it (`{ "from": "$val.Out[0]" }` for an input; set its `In[0]` for an output).
 - `inputs` / `outputs`: `{ "<port name>": { "name", "type", "default", "documentation" } }` for existing ports; a port's
   `documentation` is what read shows on it.
 - A port also takes what its popover shows: `options` (an Enum's menu labels), `category` (a layer component groups
   and orders its ports by category) and, for inputs, `loopBehavior` ("Pass into Component" or "Loop the Component").
   Hidden ports are not offered: the popover cannot make them.
 - `deleteInputs` / `deleteOutputs`: port names; their connections inside and outside go with them.
 */
D_FINAL_CLASS
@interface DEMCPEditComponentOperation : NSObject <DEMCPEditOperation>
@end

NS_ASSUME_NONNULL_END
