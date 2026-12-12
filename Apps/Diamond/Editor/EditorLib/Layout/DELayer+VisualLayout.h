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

#import <optional>

#import <unordered_set>

#import <Foundation/Foundation.h>

#import <EditorLib/DEVisualLayoutInterface.h>
#import <Model/DELayer.h>

@class DEVisualLayoutLayer;
struct DESize;

NS_ASSUME_NONNULL_BEGIN

@interface DELayer (VisualLayout)

/**
 Converts the layer hierarchy using the layoutInterface (which reads port values and queries the Renderer) into a
 model which layout queries can be run against.
 @param interestingLayers For many cases, a complete hierarchy isn't required. If possible, a shallow copy (where a complex
 nested group is converted as a single fixed-size layer), will be much faster to compute. You can pass in a list of
 interesting layers and we will prune irrelavant ones. The interesting layers will be included and their direct
 children will also be included but converted to absolute sizes.
 Use std::nullopt to say all layers are interest and there should be no pruning.
 */
- (nullable DEVisualLayoutLayer __kindof *)
  convertHierarchyToVisualLayout:(id<DECanvasPropertyValuesInterface>)layoutInterface
               interestingLayers:(const std::optional<std::unordered_set<DEIdentifier>> &)interestingLayers
           convertToAbsoluteSize:(BOOL (^_Nullable)(DESize, DEVisualLayoutLayer __kindof *))convertToAbsoluteSizeBlock;
@end

NS_ASSUME_NONNULL_END
