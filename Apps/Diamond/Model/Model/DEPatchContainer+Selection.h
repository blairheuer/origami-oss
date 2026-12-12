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

#import <Model/DEPatchModel.h>

@class DELayer;

NS_ASSUME_NONNULL_BEGIN

@interface DEPatchContainer (Selection)

- (nullable DEBuiltinInstance *)hiddenVectorPatchForBinding:(DEBuiltinInstance *)binding;
/// Returns a selection of all needed patches based on the original selection.
/// There are two main cases this method cover:
/// a) The selection includes some patches that shouldn't be in it, so we need to remove them.
/// b) The selection requires some extra patches that were not selected but are needed to work propertly.
- (NSArray<DEPatchInstance *> *)getAllPatchesToGroupFromSelectedIdentifiers:(NSSet<NSNumber *> *)selection
                                                                 groupLayer:(nullable DELayer *)groupLayer
                                                                 portValues:
                                                                   (DIdentifierDictionary<DEValue *> *)portValues;

@end

NS_ASSUME_NONNULL_END
