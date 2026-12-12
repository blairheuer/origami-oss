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

#import <Utils/DDefines.h>

@class DEMCPDocumentComponent;
@class DEModelController;
@class DEPatchContainer;
@class DEPatchIndexPathModel;
@class DEPatchInstance;

NS_ASSUME_NONNULL_BEGIN

/// The patch or layer in `container` with the short id, as read shows it, or nil.
FOUNDATION_EXPORT DEPatchInstance *_Nullable DEMCPPatchForShortID(NSString *shortID,
                                                                  DEPatchContainer *container,
                                                                  DEModelController *modelController);

/**
 The place a tool's `container` and `path` arguments name: the container, and the component instances from the root that
 lead to the instance the user means (show, runtime_values). Without `path`, the root or a component's main component.
 Invalid arguments give an `errorMessage` that says what to fix.
 */
D_FINAL_CLASS
@interface DEMCPInstanceTarget : NSObject

D_INIT_AND_NEW_UNAVAILABLE

+ (instancetype)targetWithArguments:(NSDictionary<NSString *, id> *)arguments
                    modelController:(DEModelController *)modelController;

/// Set unless `errorMessage` is.
@property (nullable, nonatomic, readonly, strong) DEPatchContainer *container;
/// The component `container` is, nil for the root.
@property (nullable, nonatomic, readonly, strong) DEMCPDocumentComponent *component;
/// The instances from the root, nil without `path`.
@property (nullable, nonatomic, readonly, strong) DEPatchIndexPathModel *instancePath;
@property (nullable, nonatomic, readonly, copy) NSString *errorMessage;

@end

NS_ASSUME_NONNULL_END
