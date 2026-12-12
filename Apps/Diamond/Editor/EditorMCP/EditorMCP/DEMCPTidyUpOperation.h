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
 `{ "op": "tidyUp", "ids": […] }`: the patch editor's Tidy Up (its ELK auto layout) on those patches, or on the whole
 container without `ids`, as Clean Up does. Comments keep the patches they contain and resize around them. Tidy Up measures
 the patch editor's views, so it works in the container on screen, before any other change in the call.
 */
D_FINAL_CLASS
@interface DEMCPTidyUpOperation : NSObject <DEMCPEditOperation>
@end

NS_ASSUME_NONNULL_END
