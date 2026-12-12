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

/**
 Indicates the source of the mutation, so that logic downstream can be customized when
 handling the mutation, if necessary.

 NOTE: This is currently only used/needed for knowing if the mutation is from a canvas
 drawing operation, so we can know how to handle the layer insertion differently.
 */
typedef NS_ENUM(NSUInteger, DEMutationSource) {
  // The source of this mutation is unknown, so no customization necessary/possible.
  DEMutationSourceUnknown = 0,

  // This mutation is the result of drawing in canvas, such as drawing a new rectangle.
  DEMutationSourceCanvasDrawing,

  // This mutation is the result of dragging and dropping resources into the editor.
  DEMutationSourceDragAndDrop,

  // This is the result of selecting layers/patches and using -duplicate or -copy/-paste
  DEMutationSourcePastingPatchesAndLayers,
};
