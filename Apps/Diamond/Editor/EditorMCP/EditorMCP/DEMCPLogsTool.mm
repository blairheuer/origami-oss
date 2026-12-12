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

#import "DEMCPLogsTool.h"

#include <algorithm>
#include <cmath>

#import <DEReportObjC/DEReportObjC.h>
#import <EditorLib/DEDocument.h>
#import <EditorLib/DEDocumentController.h>
#import <EditorLib/DEDocumentRegistry.h>
#import <EditorLib/DELogHistory.h>
#import <EditorLib/DEModelController.h>
#import <EditorMCP/DEMCPPatchLocation.h>
#import <MCPServer/DEMCPToolResult.h>
#import <Model/DELogMessage.h>
#import <Utils/DESafeAccess.h>
#import <Utils/NSArray+DAdditions.h>

static const NSUInteger kDEMCPLogsDefaultLimit = 200;
static const NSUInteger kDEMCPLogsMaximumLimit = 1000;
/// Longer messages are shortened, with their full `length`.
static const NSUInteger kDEMCPLogsMessageLimit = 4096;

NS_ASSUME_NONNULL_BEGIN

static NSString *_kindName(DELogHistoryEntryKind kind)
{
  switch (kind) {
    case DELogHistoryEntryKindPatch:
      return @"log";
    case DELogHistoryEntryKindViewerClick:
      return @"click";
    case DELogHistoryEntryKindSystem:
      return @"system";
    default:
      DECReportMustFix(@"Unknown DELogHistoryEntryKind %tu", static_cast<NSUInteger>(kind));
      return @"unknown";
  }
}

static NSString *_levelName(DELogType logType)
{
  switch (logType) {
    case DELogType::WATCH:
      return @"watch";
    case DELogType::INFO:
      return @"info";
    case DELogType::VERBOSE:
      return @"verbose";
    case DELogType::WARNING:
      return @"warning";
    case DELogType::ERROR:
      return @"error";
    default:
      DECReportMustFix(@"Unknown DELogType %u", static_cast<unsigned>(logType));
      return @"unknown";
  }
}

/// `{ label, value, at }`: a Watch log's label (what the patch named it) and its latest value.
static NSDictionary<NSString *, id> *_watchEntry(DELogMessage *message, DEModelController *modelController)
{
  NSMutableDictionary<NSString *, id> *const entry = [NSMutableDictionary dictionary];
  entry[@"label"] = message.value ?: @"";
  entry[@"value"] = message.message;
  entry[@"at"] = DEMCPLocationOfPatchPath(message.patchPath, modelController);
  return entry;
}

/// A history entry with when it was recorded, the document's revision then, and `at`: where it happened as the document
/// is now. Each handler of a press gets its own `at`.
static NSDictionary<NSString *, id> *_historyEntry(DELogHistoryEntry *historyEntry, DEModelController *modelController)
{
  DELogMessage *const message = historyEntry.message;
  NSMutableDictionary<NSString *, id> *const entry = [NSMutableDictionary dictionary];
  entry[@"seq"] = @(historyEntry.sequence);
  entry[@"revision"] = @(historyEntry.revision);
  entry[@"time"] = @(std::round(historyEntry.time * 1000.) / 1000.);
  if (message.frame > 0 && std::isfinite(message.time)) {
    entry[@"frame"] = @(message.frame);
    entry[@"t"] = @(std::round(message.time * 1000.) / 1000.);
  }
  entry[@"kind"] = _kindName(historyEntry.kind);
  if (historyEntry.kind == DELogHistoryEntryKindPatch) {
    entry[@"level"] = _levelName(message.logType);
  }
  if (historyEntry.source) {
    entry[@"name"] = historyEntry.source.name;
  }
  if (message.loopIndex >= 0) {
    entry[@"loop"] = @(message.loopIndex);
  }
  if (message.valueType) {
    entry[@"type"] = message.valueType;
  }
  NSString *text = message.message;
  if (text.length > kDEMCPLogsMessageLimit) {
    entry[@"length"] = @(text.length);
    // Cut before the character at the limit, so a character made of several UTF-16 units stays whole.
    text = [text substringToIndex:[text rangeOfComposedCharacterSequenceAtIndex:kDEMCPLogsMessageLimit].location];
  }
  entry[@"message"] = text;
  if (message.value.length > 0) {
    entry[@"value"] = message.value;
  }
  entry[@"at"] = DEMCPLocationOfPatchPath(message.patchPath, modelController);
  if (historyEntry.source.handlers.count > 0) {
    entry[@"handledBy"] = [historyEntry.source.handlers map:^id(DELogHandler *handler) {
      NSMutableDictionary<NSString *, id> *const handlerEntry = [NSMutableDictionary dictionary];
      handlerEntry[@"name"] = handler.name;
      handlerEntry[@"at"] = DEMCPLocationOfPatchPath(handler.patchPath, modelController);
      return handlerEntry;
    }];
  }
  return entry;
}

@implementation DEMCPLogsTool {
  DEDocumentController *_documentController;
}

- (instancetype)initWithDocumentController:(DEDocumentController *)documentController
{
  self = [super init];
  if (self) {
    _documentController = documentController;
  }
  return self;
}

- (NSString *)name
{
  return @"logs";
}

- (NSString *)toolDescription
{
  return @"Returns what the running prototype logged after `since`, oldest first.\n"
         @"\n"
         @"- Patch logs: JavaScript console output and errors, and Log patches (`builtin.debugOutputLog`), which log a value every time it changes, with its `type` and, for a looped value, its `loop` index.\n"
         @"- Viewer presses and releases: `value` is the point, `at` the layer hit, and `handledBy` the patches whose layer input is that layer.\n"
         @"- Origami messages, such as \"Prototype restarted\".\n"
         @"- `watch`: the latest value of each Watch log, until restart.\n"
         @"\n"
         @"Reading the result:\n"
         @"- `frame` and `t`: the engine frame and seconds since the prototype started.\n"
         @"- `name`: the patch or layer that logged the entry.\n"
         @"- `length` marks a message that was cut short, with its full length.\n"
         @"- `reset`: entries start over from the beginning.\n"
         @"- `at` is resolved against the document as it is now; `gone` marks a patch deleted or moved since.";
}

- (NSDictionary<NSString *, id> *)inputSchema
{
  return @{
    @"type" : @"object",
    @"properties" : @ {
      @"document" : @ {@"type" : @"string", @"description" : @"The `document` id from list_documents."},
      @"since" : @ {@"type" : @"integer", @"description" : @"The `cursor` from your previous call."},
      @"limit" : @ {@"type" : @"integer", @"description" : @"Default 200, max 1000."},
    },
    @"required" : @[ @"document" ],
  };
}

- (void)resultForArguments:(NSDictionary<NSString *, id> *)arguments completion:(DEMCPToolCompletion)completion
{
  DESafeCallBlock(completion, [self _resultForArguments:arguments]);
}

- (DEMCPToolResult *)_resultForArguments:(NSDictionary<NSString *, id> *)arguments
{
  NSString *const sessionIdentifier = DESafeString(arguments[@"document"]);
  if (!sessionIdentifier) {
    return [DEMCPToolResult errorWithMessage:@"Missing `document`. Call list_documents for the open documents."];
  }
  DEDocument *const document = DESafeCastToClass(
    [_documentController.documentRegistry documentForSessionIdentifier:sessionIdentifier], DEDocument);
  if (!document) {
    return [DEMCPToolResult
      errorWithMessage:[NSString stringWithFormat:@"Unknown document: %@. Call list_documents for the open documents.",
                                                  sessionIdentifier]];
  }
  NSNumber *const since = DESafeNumber(arguments[@"since"]) ?: @0;
  NSNumber *const limit = DESafeNumber(arguments[@"limit"]) ?: @(kDEMCPLogsDefaultLimit);
  if (since.longLongValue < 0 || limit.longLongValue < 1 || limit.unsignedIntegerValue > kDEMCPLogsMaximumLimit) {
    return [DEMCPToolResult
      errorWithMessage:[NSString stringWithFormat:@"`since` must be 0 or more and `limit` from 1 to %lu.",
                                                  static_cast<unsigned long>(kDEMCPLogsMaximumLimit)]];
  }
  NSMutableDictionary<NSString *, id> *const result = [NSMutableDictionary dictionary];
  result[@"document"] = sessionIdentifier;
  [result addEntriesFromDictionary:[[self class] logsAfterSequence:since.unsignedLongLongValue
                                                             limit:limit.unsignedIntegerValue
                                                   modelController:document.modelController]];
  return [DEMCPToolResult successWithJSONObject:result];
}

+ (NSDictionary<NSString *, id> *)logsAfterSequence:(uint64_t)sequence
                                              limit:(NSUInteger)limit
                                    modelController:(DEModelController *)modelController
{
  DEReportMustFixIfNotMainThread();
  DELogHistory *const history = modelController.logHistory;
  // The history starts over when the document is reopened, so a newer cursor is from before that.
  const BOOL reset = sequence > history.lastSequence;
  // A restart cleared everything before its own entry.
  const uint64_t clearedThrough = history.restartSequence > 0 ? history.restartSequence - 1 : 0;
  const BOOL restarted = !reset && sequence < clearedThrough;
  const uint64_t after = reset ? 0 : std::max(sequence, clearedThrough);
  NSArray<DELogHistoryEntry *> *const entries = [history entriesAfterSequence:after];
  NSArray<DELogHistoryEntry *> *const returned =
    [entries subarrayWithRange:NSMakeRange(0, std::min(limit, entries.count))];

  NSMutableDictionary<NSString *, id> *const result = [NSMutableDictionary dictionary];
  result[@"revision"] = @(modelController.revision);
  result[@"cursor"] = @(returned.lastObject ? returned.lastObject.sequence : history.lastSequence);
  if (reset) {
    result[@"reset"] = @YES;
  }
  if (restarted) {
    result[@"restarted"] = @YES;
  }
  result[@"entries"] = [returned map:^id(DELogHistoryEntry *entry) {
    return _historyEntry(entry, modelController);
  }];
  const uint64_t firstKept = entries.firstObject ? entries.firstObject.sequence : history.lastSequence + 1;
  if (firstKept > after + 1) {
    result[@"dropped"] = @(firstKept - after - 1);
  }
  if (entries.count > returned.count) {
    result[@"more"] = @YES;
  }
  result[@"watch"] = [history.latestWatchMessages map:^id(DELogMessage *message) {
    return _watchEntry(message, modelController);
  }];
  return result;
}

@end

NS_ASSUME_NONNULL_END
