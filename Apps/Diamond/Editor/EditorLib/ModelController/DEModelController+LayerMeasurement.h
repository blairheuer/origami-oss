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

#import <EditorLib/DEModelController.h>

@class DEPatchContainer;
@class DERendererInspector;

NS_ASSUME_NONNULL_BEGIN

@interface DEModelController (LayerMeasurement)

/**
 What Group, Ungroup and Create Component measure `layers` of `container` (the root or a document component's main)
 with: `inspector` (the canvas's or the Viewer's) when it has laid out each of them, else `container` laid out once by
 the engine as the canvas would draw it, with `layers` and every layer holding them laid out even when disabled or on a
 Screen nothing presents. So they measure real sizes (Auto, Grow, Layout) instead of empty rects. Patches among `layers`
 are ignored. Main thread; waits for the engine.
 */
- (nullable DERendererInspector *)rendererInspector:(nullable DERendererInspector *)inspector
                                    measuringLayers:(NSArray<NSNumber *> *)layers
                                        inContainer:(DEPatchContainer *)container;

@end

NS_ASSUME_NONNULL_END
