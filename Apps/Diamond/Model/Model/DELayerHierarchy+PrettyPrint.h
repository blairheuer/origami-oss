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

#import <Model/DELayerHierarchy.h>

@class DEPatchGraph;

NS_ASSUME_NONNULL_BEGIN

/**
 * Category for pretty printing layer hierarchy information
 */
@interface DELayerHierarchy (PrettyPrint)

/**
 * Returns a pretty-printed string representation of the layer hierarchy as a list
 * showing display names and IDs.
 *
 * @param patchGraph The patch graph to look up layer names from
 * @return A formatted string with layer names and IDs
 */
- (NSString *)prettyPrintWithPatchGraph:(DEPatchGraph *)patchGraph;

@end

NS_ASSUME_NONNULL_END
