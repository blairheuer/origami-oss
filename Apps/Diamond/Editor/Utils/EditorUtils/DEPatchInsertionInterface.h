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

@class DEInsertionModel;
@class DEPatchInstance;
@class DRRenderer;

NS_ASSUME_NONNULL_BEGIN

/**
 Provides the main API for mutating the composition to insert patch(es)
 */
@protocol DEPatchInsertionInterface <NSObject>

/**
 Inserts a single patch into the current container
 */
- (void)insertPatch:(DEPatchInstance *)patch
  withInsertionModel:(DEInsertionModel *)insertionModel
    priorityRenderer:(nullable DRRenderer *)priorityRenderer;

@end

NS_ASSUME_NONNULL_END
