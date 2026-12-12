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

@class DEMCPEditRun;
@class DEPatchContainer;

NS_ASSUME_NONNULL_BEGIN

/// One kind of `edit` operation (`{ "op": "<name>", … }`, `Docs/plans/OrigamiMCPWriteFormat.md`).
@protocol DEMCPEditOperation <NSObject>

/// The `op` it handles.
- (NSString *)name;

/// Applies `operation` in `container` through `run`. A message for the agent when it cannot, in which case the whole call
/// is rolled back.
- (nullable NSString *)applyOperation:(NSDictionary<NSString *, id> *)operation
                          inContainer:(DEPatchContainer *)container
                                  run:(DEMCPEditRun *)run;

@end

NS_ASSUME_NONNULL_END
