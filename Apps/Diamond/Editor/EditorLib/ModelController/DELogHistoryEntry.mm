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

#import "DELogHistoryEntry.h"

NS_ASSUME_NONNULL_BEGIN

@implementation DELogHandler

- (instancetype)initWithPatchPath:(DEPatchIndexPathModel *)patchPath name:(NSString *)name
{
  self = [super init];
  if (self) {
    _patchPath = patchPath;
    _name = [name copy];
  }
  return self;
}

@end

@implementation DELogSource

- (instancetype)initWithName:(NSString *)name
                   prototype:(NSString *)prototype
                    handlers:(NSArray<DELogHandler *> *)handlers
{
  self = [super init];
  if (self) {
    _name = [name copy];
    _prototype = [prototype copy];
    _handlers = [handlers copy];
  }
  return self;
}

@end

@implementation DELogHistoryEntry

- (instancetype)initWithSequence:(uint64_t)sequence
                            time:(NSTimeInterval)time
                        revision:(uint64_t)revision
                            kind:(DELogHistoryEntryKind)kind
                         message:(DELogMessage *)message
                          source:(nullable DELogSource *)source
{
  self = [super init];
  if (self) {
    _sequence = sequence;
    _time = time;
    _revision = revision;
    _kind = kind;
    _message = message;
    _source = source;
  }
  return self;
}

@end

NS_ASSUME_NONNULL_END
