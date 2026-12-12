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
 `{ "op": "moveLayers", "ids": […], "parent": <layer> | null, "index": n }`: moves layers, in the order given (the first
 ends up frontmost), to `index` among the parent's other children (0 is the frontmost). A masked layer leaves its mask; a
 mask brings the layers it masks along. Input values stay as they are: set Position for a new place in the new parent.
 */
D_FINAL_CLASS
@interface DEMCPMoveLayersOperation : NSObject <DEMCPEditOperation>
@end

NS_ASSUME_NONNULL_END
