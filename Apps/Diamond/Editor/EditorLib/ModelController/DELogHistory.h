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

#import <EditorLib/DELogHistoryEntry.h>
#import <Utils/DDefines.h>

@class DELogMessage;

NS_ASSUME_NONNULL_BEGIN

/**
 The most recent log lines of a document in the order they happened: patch logs, Viewer clicks and Origami's own
 messages, each numbered so a reader can ask for what came after the last line it saw. Independent of what the HUD
 consoles show or clear. Main thread only.
 */
D_FINAL_CLASS
@interface DELogHistory : NSObject

D_INIT_AND_NEW_UNAVAILABLE

/// Keeps at most capacity entries, dropping the oldest one first. `revisionProvider` gives the document's revision to
/// record with each entry; `sourceProvider` resolves the patch or layer that logged each message, once, when it's
/// recorded.
- (instancetype)initWithCapacity:(NSUInteger)capacity
                revisionProvider:(uint64_t (^)(void))revisionProvider
                  sourceProvider:
                    (DELogSource *_Nullable (^)(DELogMessage *message, DELogHistoryEntryKind kind))sourceProvider
  NS_DESIGNATED_INITIALIZER;

/// The most entries the history keeps.
@property (nonatomic, readonly, assign) NSUInteger capacity;
/// The sequence of the newest entry, 0 before the first one.
@property (nonatomic, readonly, assign) uint64_t lastSequence;

/// The sequence of the entry that marks the last prototype restart, 0 before the first restart. Entries before it were
/// cleared by the restart.
@property (nonatomic, readonly, assign) uint64_t restartSequence;

/// The latest message of each Watch log (per patch and label), oldest label first. Watch messages arrive only in the
/// frames where their patch runs; this keeps the last one until the prototype restarts.
@property (nonatomic, readonly, copy) NSArray<DELogMessage *> *latestWatchMessages;

- (void)recordMessages:(NSArray<DELogMessage *> *)messages kind:(DELogHistoryEntryKind)kind;

- (void)recordWatchMessages:(NSArray<DELogMessage *> *)messages;

/// Clears the entries and watches of the previous run and records `message` as the first entry of the new one. Sequences
/// keep increasing, so readers' cursors stay valid.
- (void)prototypeDidRestartWithMessage:(DELogMessage *)message;

/// The entries kept that came after the sequence, oldest first.
- (NSArray<DELogHistoryEntry *> *)entriesAfterSequence:(uint64_t)sequence;

@end

NS_ASSUME_NONNULL_END
