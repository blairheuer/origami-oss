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

#import "DELogHistory.h"

#import <DEReportObjC/DEReportObjC.h>
#import <Model/DELogMessage.h>
#import <Model/DEPatchIndexPathModel.h>
#import <Utils/NSArray+DAdditions.h>

NS_ASSUME_NONNULL_BEGIN

@implementation DELogHistory {
  uint64_t (^_revisionProvider)(void);
  DELogSource *_Nullable (^_sourceProvider)(DELogMessage *message, DELogHistoryEntryKind kind);
  NSMutableArray<DELogHistoryEntry *> *_entries;
  // Keyed by patch path and watch label, in the order labels were first seen.
  NSMutableArray<DELogMessage *> *_latestWatchMessages;
}

- (instancetype)initWithCapacity:(NSUInteger)capacity
                revisionProvider:(uint64_t (^)(void))revisionProvider
                  sourceProvider:
                    (DELogSource *_Nullable (^)(DELogMessage *message, DELogHistoryEntryKind kind))sourceProvider
{
  self = [super init];
  if (self) {
    _capacity = capacity;
    _revisionProvider = [revisionProvider copy];
    _sourceProvider = [sourceProvider copy];
    _entries = [NSMutableArray arrayWithCapacity:capacity];
    _latestWatchMessages = [NSMutableArray array];
  }
  return self;
}

- (void)recordMessages:(NSArray<DELogMessage *> *)messages kind:(DELogHistoryEntryKind)kind
{
  DEReportMustFixIfNotMainThread();
  const NSTimeInterval time = NSDate.date.timeIntervalSince1970;
  const uint64_t revision = _revisionProvider();
  for (DELogMessage *message in messages) {
    _lastSequence++;
    [_entries addObject:[[DELogHistoryEntry alloc] initWithSequence:_lastSequence
                                                               time:time
                                                           revision:revision
                                                               kind:kind
                                                            message:message
                                                             source:_sourceProvider(message, kind)]];
  }
  if (_entries.count > _capacity) {
    [_entries removeObjectsInRange:NSMakeRange(0, _entries.count - _capacity)];
  }
}

- (void)recordWatchMessages:(NSArray<DELogMessage *> *)messages
{
  DEReportMustFixIfNotMainThread();
  for (DELogMessage *message in messages) {
    const NSUInteger index =
      [_latestWatchMessages indexOfObjectPassingTest:^BOOL(DELogMessage *watch, NSUInteger idx, BOOL *stop) {
        return [watch.patchPath isEqualToPatchIndexPathModel:message.patchPath] &&
          [watch.value isEqualToString:message.value];
      }];
    if (index == NSNotFound) {
      [_latestWatchMessages addObject:message];
    } else {
      _latestWatchMessages[index] = message;
    }
  }
}

- (NSArray<DELogMessage *> *)latestWatchMessages
{
  return [_latestWatchMessages copy];
}

- (void)prototypeDidRestartWithMessage:(DELogMessage *)message
{
  DEReportMustFixIfNotMainThread();
  [_entries removeAllObjects];
  [_latestWatchMessages removeAllObjects];
  [self recordMessages:@[ message ] kind:DELogHistoryEntryKindSystem];
  _restartSequence = _lastSequence;
}

- (NSArray<DELogHistoryEntry *> *)entriesAfterSequence:(uint64_t)sequence
{
  DEReportMustFixIfNotMainThread();
  // Sequences increase by one per entry, so the entries after `sequence` start at a known index.
  const uint64_t first = _entries.firstObject.sequence;
  if (_entries.count == 0 || sequence >= _lastSequence) {
    return @[];
  }
  const NSUInteger start = sequence < first ? 0 : static_cast<NSUInteger>(sequence - first + 1);
  return [_entries subarrayWithRange:NSMakeRange(start, _entries.count - start)];
}

@end

NS_ASSUME_NONNULL_END
