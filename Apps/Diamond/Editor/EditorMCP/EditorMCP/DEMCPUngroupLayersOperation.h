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

@class DEMCPEditRun;
@class DEPatchContainer;

@class DERendererInspector;

NS_ASSUME_NONNULL_BEGIN

/**
 `{ "op": "ungroupLayers", "ids": […] }`: the editor's Ungroup (⇧⌘G). Each layer, a group or a component holding layers and
 masking none, gives its children to its parent and goes away; the children keep how they look. Ungroup measures as the
 editor does; when nothing can measure (inside a component the canvas does not show), it goes ahead as the editor does and
 the children may move (the answer's `notes` says so).
 */
D_FINAL_CLASS
@interface DEMCPUngroupLayersOperation : NSObject <DEMCPEditOperation>
@end

/// What measures `layers` of `container` for Group, Ungroup and Create Component: as the editor does
/// (`-[DEModelController rendererInspector:measuringLayers:inContainer:]`), the canvas when it shows them, else the root
/// laid out once by the engine, which also has what this call changed. Inside a component without the canvas, nil, as the
/// editor measures nothing then, and the call gets a note.
DERendererInspector *_Nullable DEMCPCanvasInspector(NSString *operation,
                                                    NSArray<NSNumber *> *layers,
                                                    DEPatchContainer *container,
                                                    DEMCPEditRun *run);

NS_ASSUME_NONNULL_END
