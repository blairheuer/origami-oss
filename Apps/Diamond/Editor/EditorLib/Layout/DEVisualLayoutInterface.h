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

#import <EditorUtils/DECanvasPropertyValuesInterface.h>
#import <Model/DEIdentifier.h>

@class DECanvasLayerModel;
@class DEEditorFocus;
@class DEInsertionModel;
@class DEValue;
@class DRRenderer;

struct DELibraryInstance;

@protocol DEVisualLayoutInterface <DECanvasPropertyValuesInterface>

- (void)insertInsertionModel:(DEInsertionModel *)model priorityRenderer:(nullable DRRenderer *)priorityRenderer;

- (DELibraryInstance)libraryPatchWithPrototype:(NSString *)prototype;

- (DEInsertionModel *)currentContainerInsertionModel;

- (DEEditorFocus *)focus;

- (void)setValue:(DEValue *)value forPort:(DEIdentifier)port;

- (CGPoint)convertPointInRenderer:(CGPoint)pointInRenderer toLayerPatch:(DECanvasLayerModel *)layerPatch;

// TODO: Remove in favor of ModelController transactions
- (void)stopUpdatesForSurfaces:(nullable NSSet<NSNumber *> *)surfaceTypes
                 portsToIgnore:(nullable NSSet<NSNumber *> *)portsToIgnore;
// TODO: Remove in favor of ModelController transactions
- (void)resumeUpdatesToSurfaces;

// Might be used to mark the renderer as "priority" when applying an insertion model
@property (nullable, nonatomic, readonly) DRRenderer *activeRenderer;

@end
