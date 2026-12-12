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
 `{ "op": "groupLayers", "ids": […], "as", "name", "fit": "selection" | "parent", "layout": true }`: the editor's Group,
 which puts the layers in a new Group at the place of the frontmost one and keeps how they look. `fit` is Group ▸ Fit to
 Selection (⌘G, the default) or Fit to Parent; `layout` is Group with Layout. Group measures as the editor does
 (`DEMCPCanvasInspector`); when nothing can measure, it goes ahead as the editor does, and the group has no size, at 0,0
 (the answer's `notes` says so).
 */
D_FINAL_CLASS
@interface DEMCPGroupLayersOperation : NSObject <DEMCPEditOperation>
@end

NS_ASSUME_NONNULL_END
