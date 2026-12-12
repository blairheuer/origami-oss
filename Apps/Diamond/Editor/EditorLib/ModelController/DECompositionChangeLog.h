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

#import <EditorLib/DECompositionChange.h>
#import <Utils/DDefines.h>

NS_ASSUME_NONNULL_BEGIN

/**
 Keeps the most recent changes of a document, so the document at a recent revision can be compared with the current one.
 It owns the revision: every recorded change increases it by one. Main thread only.
 */
@interface DECompositionChangeLog : NSObject

D_INIT_AND_NEW_UNAVAILABLE

/// Keeps at most capacity changes, dropping the oldest one first.
- (instancetype)initWithCapacity:(NSUInteger)capacity NS_DESIGNATED_INITIALIZER;

/// Starts at 0 and increases by one for every recorded change, including the ones merged into the previous change.
@property (nonatomic, readonly) uint64_t revision;

/// Oldest first.
@property (nonatomic, readonly, copy) NSArray<DECompositionChange *> *changes;

/// Whether every change since the revision is still in the log. NO for revisions newer than the current one.
- (BOOL)coversRevision:(uint64_t)revision;

@end

NS_ASSUME_NONNULL_END
