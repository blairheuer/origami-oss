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

#import <EditorLib/DESemaphoreSource.h>
#import <Model/DEConnectionModel.h>
#import <Utils/DDefines.h>
#import <diamond/foundation/render_layer_enums_generated.h>
#import <diamond/foundation/types.h>

@class DEExternalComponent;
@class DEPatchInstance;
@class DEValue;

NS_ASSUME_NONNULL_BEGIN

D_FINAL_CLASS
@interface DESemaphoreReaderState : NSObject

// State that is built up as you process the semaphore data.
@property (nonatomic, readonly, strong) NSMutableArray<DEPatchInstance *> *patches;
@property (nonatomic, readonly, strong) NSMutableArray<DEConnectionModel *> *connections;
@property (nonatomic, readonly, strong) NSMutableDictionary<NSNumber *, DEValue *> *values;
@property (nonatomic, readonly, strong)
  NSMutableDictionary<NSString *, DEExternalComponent *> *insertedExternalComponentMains;
@property (nonatomic, readonly, strong)
  NSMutableDictionary<NSNumber *, NSMutableArray<NSNumber *> *> *masksToMaskedLayers;
@property (nonatomic, readonly, strong) NSMutableArray<NSError *> *warnings;
@property (nonatomic, readonly, assign) DESemaphoreSource semaphoreSource;

// State that can change as you go down the semaphore layer tree.
@property (nonatomic, readonly, assign) diamond::engine::Dimension parentWidth;
@property (nonatomic, readonly, assign) diamond::engine::Dimension parentHeight;
@property (nonatomic, readonly, assign) BOOL inLayout;
@property (nonatomic, readonly, assign) diamond::engine::SublayerStacking sublayerStacking;

D_INIT_AND_NEW_UNAVAILABLE

// Initial state when starting to process semaphore.
- (instancetype)rootStateWithParentSize:(DEValue *)parentSize semaphoreSource:(DESemaphoreSource)source;

// Child state when starting to process the children of a semaphore layer.
- (instancetype)childStateWithParentSize:(DEValue *)parentSize
                                inLayout:(BOOL)inLayout
                        sublayerStacking:(diamond::engine::SublayerStacking)sublayerStacking;

@end

NS_ASSUME_NONNULL_END
