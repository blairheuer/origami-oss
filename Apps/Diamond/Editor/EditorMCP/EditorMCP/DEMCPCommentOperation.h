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
 `{ "op": "comment", "contains": […], "title", "color", "as" }`: the patch editor's Comment command around those patches
 and comments. `color` is one of the comment colors by name (Gray, Green, Blue, Red, …). Membership is geometric (DECommentMembership), so the comment frames them as the patch editor lays them out,
 and read then lists what it contains: those, plus anything else that sits entirely inside the frame. A patch the patch
 editor has not placed yet (one added while its container was not on screen) is refused: show the container first.
 */
D_FINAL_CLASS
@interface DEMCPCommentOperation : NSObject <DEMCPEditOperation>
@end

NS_ASSUME_NONNULL_END
