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

#import <Model/DIdentifierMutableDictionary.h>
#import <Utils/DDefines.h>

@class DEComposition;
@class DEPatchContainer;
@class DEPatchInstance;
@class DEPortBindingsState;
@class DEResourceInfo;
@class DEValue;

NS_ASSUME_NONNULL_BEGIN

typedef DEResourceInfo *_Nullable (^ResourceInfoBlock)(const DEIdentifier opaque);

/// This class just wraps the more general DENodeHierarchyIsolator to find layers that can be safely used for rasterize in a container
/// We use this class mostly as an automatization mechanism so the rules are a bit more astringent than what a human can determine as 'safe'
/// In general terms, we're discarding layers that:
/// - Have at least one binding.
/// - Have at least one interaction or layerInfo patch "assigned".
/// - Are components.
/// - Are text, video like, blur, etc...
/// - Have shadows.
/// - Have any transformation (rotation or scale).
///
D_FINAL_CLASS
@interface DERasterizeLayerFinder : NSObject

D_INIT_AND_NEW_UNAVAILABLE

/// Process a single component
- (instancetype)initWithContainer:(DEPatchContainer *)container
                    bindingsState:(DEPortBindingsState *)bindingsState
                    resourceBlock:(ResourceInfoBlock)resourceBlock
                           values:(DIdentifierDictionary<DEValue *> *)values;

/// Processes the 'root' and document components searching for layers that can be safely rasterized.
- (instancetype)initWithComposition:(DEComposition *)composition
                      resourceBlock:(ResourceInfoBlock)resourceBlock
                             values:(DIdentifierDictionary<DEValue *> *)values;

/// Goes through all the found layers that can be safely rasterized per container.
- (void)enumerateLayers:
  (void (^_Nonnull)(DEPatchContainer *container, DEIdentifier canvasState, DEPatchInstance *layer))enumerateBlock;

@end

NS_ASSUME_NONNULL_END
