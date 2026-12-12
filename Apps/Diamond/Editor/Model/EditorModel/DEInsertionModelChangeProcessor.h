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

@class DEPatchGraphDiff;
@class DEPatchModel;

NS_ASSUME_NONNULL_BEGIN

@interface DEInsertionModelChangeProcessor : NSObject

/**
 * Call with every potentially inserted root patch to validate and determine the
 * diff between it and the previous root patch. This currently does the following:
 *
 * - Validates that there are no duplicate identifiers assigned to patches or ports.
 * - Determines which ports were removed.
 *
 * If valid, the state of the new root patch will be stored to determine diff the
 * next time we process a new root patch.
 *
 * This should also be called with the initial root patch of the document. Otherwise,
 * we can't calculate the removed ports for the first insertion model.
 *
 * @param rootPatch The new root patch to process.
 * @param diff A diff for between this root and the last one. If nil is passed it will
 *   use a slower codepath rebuilding everything
 * @returns Whether the new root patch is valid.
 */
- (BOOL)processNextRootPatch:(DEPatchModel *)rootPatch diff:(nullable DEPatchGraphDiff *)diff;

/// The ports that were removed in the most recently processed root patch.
@property (nonatomic, readonly, strong) NSArray<NSNumber *> *removedPortIDs;

@end

NS_ASSUME_NONNULL_END
