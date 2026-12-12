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

#ifndef DE_DECanvasHitTestFilter_h
#define DE_DECanvasHitTestFilter_h

#import <Foundation/Foundation.h>

#import <Model/DEIdentifier.h>
#import <Utils/DDefines.h>
#import <diamond/foundation/PatchIndexPath.h>

typedef BOOL (^DEHitTestFilter)(DEIdentifier layerId, DEIdentifier builtin, NSString *prototype);
typedef BOOL (^DERendererHitTestFilter)(const diamond::engine::PatchIndexPath &path);

// Default filter to not hit test color and gradient fill layers
D_EXTERN DEHitTestFilter DECanvasFilterOutFillLayers();

@class DECanvasStateModel;
@class DEPatchContainer;

// This model object holds a map of what layers should be hit in a given artboard/subhierarchy
// It also provides query methods to easily see what the result of a hit test should be for different contexts
@interface DECanvasHitTestFilter : NSObject

+ (instancetype)hitTestFilterForCurrentContainer:(DEPatchContainer *)currentContainer
                                    canvasStates:(NSArray<DECanvasStateModel *> *)canvasStates;

- (NSSet<NSNumber *> *)layersAvailableToHitInState:(DEIdentifier)canvasState;
- (NSSet<NSNumber *> *)layersAvailableToHitInState:(DEIdentifier)canvasState excludeFilter:(DEHitTestFilter)filter;

// Helper method to map a DEHitTestFilter + filtering by layers available in state to a block that can be passed to DRRenderer -hitTest
- (DERendererHitTestFilter)hitTestFilterForState:(DEIdentifier)state excludeFilter:(DEHitTestFilter)filter;

@end

#endif // DE_DECanvasHitTestFilter_h
