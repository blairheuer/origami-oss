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

#import <Model/DEPatchModel.h>
#import <Utils/DDefines.h>

NS_ASSUME_NONNULL_BEGIN

/**
 This diff stores changes to a DEPatchInstance.
 Unlike DEContainerDiff which handles DERoot/DEComponent, this handles
 leaf instances like DEBuiltinInstance and DEComponentInstance.
 */
@interface DEInstanceDiff : NSObject <NSCopying>

@property (nonatomic, readonly, copy) DEPatchInstance *oldInstance;
@property (nonatomic, readonly, copy) DEPatchInstance *updatedInstance;
@property (nonatomic, readonly, assign) BOOL didAnythingChange;

D_INIT_AND_NEW_UNAVAILABLE

+ (nullable instancetype)diffChangesFromInstance:(DEPatchInstance *)oldInstance
                                      toInstance:(DEPatchInstance *)updatedInstance;

@end

NS_ASSUME_NONNULL_END
