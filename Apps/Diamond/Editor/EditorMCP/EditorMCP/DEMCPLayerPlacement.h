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

#import <EditorMCP/DEMCPEditResult.h>
#import <Model/DEIdentifier.h>
#import <Utils/DDefines.h>

@class DEMCPEditRun;
@class DEPatchContainer;

NS_ASSUME_NONNULL_BEGIN

/**
 Where layers go (`Docs/plans/OrigamiMCPWriteFormat.md`, Insertion points): `parent`, a layer that holds layers or null for
 the top level, and `index` among its children front to back as read lists them (0 is the frontmost). Both are required:
 there is no default place.
 */
D_FINAL_CLASS
@interface DEMCPLayerPlacement : NSObject

D_INIT_AND_NEW_UNAVAILABLE

/// The operation's `parent` and `index` in `container`, or why they cannot be used.
+ (DEMCPEditResult<DEMCPLayerPlacement *> *)placementForOperation:(NSDictionary<NSString *, id> *)operation
                                                      inContainer:(DEPatchContainer *)container
                                                              run:(DEMCPEditRun *)run;

/// The parent layer, the root of the container's layer hierarchy for the top level.
@property (nonatomic, readonly, assign) DEIdentifier parent;
@property (nonatomic, readonly, assign) BOOL isTopLevel;
@property (nonatomic, readonly, assign) NSUInteger index;

/// The layers `references` (a list of ids, or `$name`s) name in `container`, in order; an error names the first that is not a layer.
+ (DEMCPEditResult<NSArray<NSNumber *> *> *)layersForReferences:(nullable id)references
                                                    inContainer:(DEPatchContainer *)container
                                                            run:(DEMCPEditRun *)run;

/// Why `index` does not fit among `count` children, nil when it does.
- (nullable NSString *)problemWithChildCount:(NSUInteger)count;

@end

NS_ASSUME_NONNULL_END
