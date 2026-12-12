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
 `{ "op": "createComponent", "ids": […], "name", "as" }`: the editor's Create Component around those patches and layers.
 They move into a new document component, an instance of it takes their place, and connections that cross the edge become
 its inputs and outputs. `as` names the instance (`created`) and the component (`components` in the answer, and
 `"container": "$<as>"` for later operations). Several layers are grouped first, measured as `groupLayers` measures; when
 nothing can measure, the group has no size, at 0,0 (the answer's `notes` says so). A single Group is kept as it is.


 `{ "op": "createComponent", "kind": "layer" or "patch", "name", "size", "as" }` without `ids` makes a new empty
 component and no instance. A layer component gets a top Group (`size` is its size), where its layers go; inside the
 component, `$<as>` names that Group, so `"parent": "$<as>"` puts layers in it. Nothing is measured, so it needs no canvas
 and works anywhere in a call; later operations build inside it with `"container": "$<as>"`.
 */
D_FINAL_CLASS
@interface DEMCPCreateComponentOperation : NSObject <DEMCPEditOperation>
@end

NS_ASSUME_NONNULL_END
