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

#import "DELogTableController.h"

#import <EditorLib/DEHUDTableController.h>
#import <EditorLib/DELogHistory.h>
#import <EditorLib/DEModelController.h>
#import <Model/DECommonPatches.h>
#import <Model/DELogMessage.h>
#import <Model/DEPatchIndexPathModel.h>
#import <Utils/NSArray+DAdditions.h>
#import <diamond/foundation/PatchIndexPath.h>

NS_ASSUME_NONNULL_BEGIN

static NSUserInterfaceItemIdentifier const kDELogNameColumn = @"name";
static NSUserInterfaceItemIdentifier const kDELogIndexColumn = @"index";
static NSUserInterfaceItemIdentifier const kDELogValueColumn = @"value";
static NSUserInterfaceItemIdentifier const kDELogEventColumn = @"event";
static NSUserInterfaceItemIdentifier const kDELogPositionColumn = @"position";
static NSUserInterfaceItemIdentifier const kDELogHandledByColumn = @"handledBy";
static NSUserInterfaceItemIdentifier const kDELogMessageColumn = @"message";
static NSUserInterfaceItemIdentifier const kDELogLineColumn = @"line";
/// Longer values are shortened in the table; the log file keeps more.
static const NSUInteger kDELogValueLimit = 1000;

static DEHUDTableConfiguration *_configurationForKind(DELogTableKind kind)
{
  DEHUDTableColumn *const clock = [DEHUDTableColumn columnWithIdentifier:DEHUDTableClockColumn
                                                                   title:@"Time"
                                                                   width:96
                                                                   style:DEHUDTableColumnStyleMetric];
  switch (kind) {
    case DELogTableKindConsole:
      return [[DEHUDTableConfiguration alloc]
           initWithColumns:@[
             clock,
             [DEHUDTableColumn columnWithIdentifier:kDELogNameColumn
                                              title:@"Patch"
                                              width:160
                                              style:DEHUDTableColumnStyleName],
             [DEHUDTableColumn columnWithIdentifier:kDELogLineColumn
                                              title:@"Line"
                                              width:56
                                              style:DEHUDTableColumnStyleMetric],
             [DEHUDTableColumn columnWithIdentifier:kDELogMessageColumn
                                              title:@"Message"
                                              width:400
                                              style:DEHUDTableColumnStyleValue],
           ]
           checklistColumn:kDELogNameColumn
                  itemNoun:@"Patches"
        emptyChecklistText:@"JavaScript patches that print appear here"
              filterColumn:kDELogMessageColumn
            flexibleColumn:kDELogMessageColumn
                 emptyText:@"JavaScript patches write their console output and errors here."
                showsClear:YES];
    case DELogTableKindInteractions:
      return [[DEHUDTableConfiguration alloc]
           initWithColumns:@[
             clock,
             [DEHUDTableColumn columnWithIdentifier:kDELogNameColumn
                                              title:@"Layer"
                                              width:150
                                              style:DEHUDTableColumnStyleName],
             [DEHUDTableColumn columnWithIdentifier:kDELogEventColumn
                                              title:@"Event"
                                              width:80
                                              style:DEHUDTableColumnStyleText],
             [DEHUDTableColumn columnWithIdentifier:kDELogPositionColumn
                                              title:@"Position"
                                              width:90
                                              style:DEHUDTableColumnStyleMetric],
             [DEHUDTableColumn columnWithIdentifier:kDELogHandledByColumn
                                              title:@"Handled by"
                                              width:300
                                              style:DEHUDTableColumnStyleText],
           ]
           checklistColumn:kDELogNameColumn
                  itemNoun:@"Layers"
        emptyChecklistText:@"Layers you press appear here"
              filterColumn:kDELogEventColumn
            flexibleColumn:kDELogHandledByColumn
                 emptyText:@"Press layers in the Viewer to see which layer was hit, where, and which patches respond."
                showsClear:YES];
    case DELogTableKindValues:
    default:
      return [[DEHUDTableConfiguration alloc]
           initWithColumns:@[
             clock,
             [DEHUDTableColumn columnWithIdentifier:kDELogNameColumn
                                              title:@"Patch"
                                              width:160
                                              style:DEHUDTableColumnStyleName],
             [DEHUDTableColumn columnWithIdentifier:kDELogIndexColumn
                                              title:@"Index"
                                              width:56
                                              style:DEHUDTableColumnStyleMetric],
             [DEHUDTableColumn columnWithIdentifier:kDELogValueColumn
                                              title:@"Value"
                                              width:400
                                              style:DEHUDTableColumnStyleValue],
           ]
           checklistColumn:kDELogNameColumn
                  itemNoun:@"Patches"
        emptyChecklistText:@"Log patches you add appear here"
              filterColumn:kDELogValueColumn
            flexibleColumn:kDELogValueColumn
                 emptyText:@"Log patch outputs appear here. Add a Log patch and connect any value to it to record that "
                           @"value while the prototype runs."
                showsClear:YES];
  }
}

/// A patch's or layer's key in a table: its path without loop indices, so every run of it shares a checklist item.
static NSString *_itemKey(DEPatchIndexPathModel *patchPath)
{
  NSMutableArray<NSString *> *const ids = [NSMutableArray array];
  patchPath.enginePatchIndexPath.enumerate(
    [ids](const diamond::engine::PatchID patchID, const diamond::engine::LoopIndex, const size_t) {
      [ids addObject:[NSString stringWithFormat:@"%llu", patchID]];
      return true;
    });
  return [ids componentsJoinedByString:@"/"];
}

/// How a value reads in the table, when its text alone doesn't say what it is.
static NSString *_valueText(DELogMessage *message)
{
  static NSDictionary<NSString *, NSString *> *const resourceNames = @ {
    @"IMAGE" : @"Image",
    @"VIDEO" : @"Video",
    @"SOUND" : @"Sound",
    @"LOTTIE_ANIMATION" : @"Lottie",
    @"MODEL_3D" : @"3D Model",
    @"DATAFILE" : @"File",
    @"KEYFRAMES" : @"Keyframes",
    @"PHOTO_LIBRARY_ASSET" : @"Photo",
  };
  NSString *text = message.message;
  if (NSString *const resourceName = message.valueType ? resourceNames[message.valueType] : nil) {
    text = [text isEqualToString:@"0"] ? [NSString stringWithFormat:@"No %@", resourceName.lowercaseString]
                                       : [NSString stringWithFormat:@"%@ %@", resourceName, text];
  }
  if (text.length > kDELogValueLimit) {
    text = [NSString
      stringWithFormat:@"%@… (%lu characters)",
                       [text substringToIndex:[text rangeOfComposedCharacterSequenceAtIndex:kDELogValueLimit].location],
                       static_cast<unsigned long>(text.length)];
  }
  return text;
}

static BOOL _isJavascript(NSString *_Nullable prototype)
{
  return [prototype isEqualToString:DEPatchPrototypeJavascript] ||
    [prototype isEqualToString:DEPatchPrototypeJavascriptExpression];
}

/// A console message without its stack, and the line and column of the stack's first frame, such as "9:1".
struct DEConsoleText {
  NSString *message;
  NSString *line;
};

static DEConsoleText _consoleText(NSString *text)
{
  static NSRegularExpression *const frame =
    [NSRegularExpression regularExpressionWithPattern:@"^\\s*at .*:(\\d+):(\\d+)\\)?\\s*$" options:0 error:nil];
  NSMutableArray<NSString *> *const lines = [NSMutableArray array];
  NSString *location = @"";
  for (NSString *line in [text componentsSeparatedByCharactersInSet:NSCharacterSet.newlineCharacterSet]) {
    NSTextCheckingResult *const match = [frame firstMatchInString:line options:0 range:NSMakeRange(0, line.length)];
    if (!match) {
      if (line.length > 0) {
        [lines addObject:line];
      }
      continue;
    }
    if (location.length == 0) {
      location = [NSString stringWithFormat:@"%@:%@",
                                            [line substringWithRange:[match rangeAtIndex:1]],
                                            [line substringWithRange:[match rangeAtIndex:2]]];
    }
  }
  return {.message = [lines componentsJoinedByString:@"\n"], .line = location};
}

@implementation DELogTableController {
  DELogTableKind _kind;
  DEHUDTableController *_table;
  uint64_t _renderedThrough;
  uint64_t _clearedThrough;
  uint64_t _restartSequence;
  BOOL _reloadScheduled;
}

- (instancetype)initWithKind:(DELogTableKind)kind
{
  self = [super initWithNibName:nil bundle:nil];
  if (self) {
    _kind = kind;
    _table = [[DEHUDTableController alloc] initWithConfiguration:_configurationForKind(kind)];
    auto __weak weakSelf = self;
    _table.onActivatePatch = ^(DEPatchIndexPathModel *patchPath) {
      [weakSelf _activatePatchAtPath:patchPath];
    };
    _table.onClear = ^{
      [weakSelf _didClear];
    };
  }
  return self;
}

- (NSString *)title
{
  switch (_kind) {
    case DELogTableKindConsole:
      return @"Console";
    case DELogTableKindInteractions:
      return @"Interactions";
    case DELogTableKindValues:
    default:
      return @"Log";
  }
}

- (NSImage *)tabIcon
{
  NSString *const name = _kind == DELogTableKindConsole ? @"chevron.left.forwardslash.chevron.right"
    : _kind == DELogTableKindInteractions               ? @"hand.tap"
                                                        : @"chart.dots.scatter";
  return [NSImage imageWithSystemSymbolName:name
                   accessibilityDescription:[NSString stringWithFormat:@"Tab icon of %@ in Bottom HUD", self.title]]
    ?: [NSImage new];
}

- (NSUInteger)assetsTotalSize
{
  // no-op, this surface doesn't track or display asset sizes
  return 0;
}

- (void)setHUDAPI:(id<DEBottomHUDSurfaceAPI>)HUDAPI
{
}

- (void)loadView
{
  [self addChildViewController:_table];
  self.view = _table.view;
  [self _rebuildRows];
}

#pragma mark - Reloading

- (void)viewDidAppear
{
  [super viewDidAppear];
  [self reload];
}

- (void)reload
{
  // A hidden tab catches up from its cursor when it appears.
  if (_reloadScheduled || !self.isViewLoaded || !self.view.window) {
    return;
  }
  // Frames arrive faster than anyone reads; update the table at most 20 times a second, outside the frame callback.
  _reloadScheduled = YES;
  [self performSelector:@selector(_reloadNow) withObject:nil afterDelay:0.05 inModes:@[ NSRunLoopCommonModes ]];
}

- (void)_reloadNow
{
  _reloadScheduled = NO;
  DELogHistory *const history = _modelController.logHistory;
  if (!history) {
    return;
  }
  if (history.restartSequence != _restartSequence) {
    _restartSequence = history.restartSequence;
    [self _rebuildRows];
    return;
  }
  [_table appendRows:[self _rowsForEntries:[history entriesAfterSequence:_renderedThrough]]];
}

- (void)_rebuildRows
{
  _restartSequence = _modelController.logHistory.restartSequence;
  _renderedThrough = _clearedThrough;
  [_table replaceRows:[self _rowsForEntries:[_modelController.logHistory entriesAfterSequence:_clearedThrough] ?: @[]]];
}

- (NSArray<DEHUDTableRow *> *)_rowsForEntries:(NSArray<DELogHistoryEntry *> *)entries
{
  NSMutableArray<DEHUDTableRow *> *const rows = [NSMutableArray arrayWithCapacity:entries.count];
  for (DELogHistoryEntry *entry in entries) {
    _renderedThrough = entry.sequence;
    if (DEHUDTableRow *const row = [self _rowForEntry:entry]) {
      [rows addObject:row];
    }
  }
  return rows;
}

- (nullable DEHUDTableRow *)_rowForEntry:(DELogHistoryEntry *)entry
{
  DELogMessage *const message = entry.message;
  DEHUDTableRow *const row = [DEHUDTableRow new];
  row.sequence = entry.sequence;
  row.frame = message.frame;
  row.time = message.time;
  row.error = message.logType == DELogType::ERROR;
  row.warning = message.logType == DELogType::WARNING;
  if (entry.kind == DELogHistoryEntryKindSystem) {
    row.system = YES;
    NSUserInterfaceItemIdentifier const column = _kind == DELogTableKindConsole ? kDELogMessageColumn
      : _kind == DELogTableKindInteractions                                     ? kDELogEventColumn
                                                                                : kDELogValueColumn;
    row.cells = @{column : message.message};
    return row;
  }
  const BOOL wanted = _kind == DELogTableKindInteractions ? entry.kind == DELogHistoryEntryKindViewerClick
                                                          : entry.kind == DELogHistoryEntryKindPatch;
  if (!wanted || message.logType == DELogType::WATCH) {
    return nil;
  }
  DELogSource *const source = entry.source;
  if (_kind == DELogTableKindValues && ![source.prototype isEqualToString:DEPatchPrototypeDebugOutputLog]) {
    return nil;
  }
  if (_kind == DELogTableKindConsole && !_isJavascript(source.prototype) && message.logType != DELogType::ERROR) {
    return nil;
  }
  row.itemKey = _itemKey(message.patchPath);
  row.itemName = source.name.length > 0 ? source.name : (_kind == DELogTableKindInteractions ? @"Layer" : @"Patch");
  row.patchPath = message.patchPath;
  if (_kind == DELogTableKindInteractions) {
    [self _fillInteractionRow:row entry:entry];
  } else if (_kind == DELogTableKindConsole) {
    const DEConsoleText text = _consoleText(message.message);
    row.cells = @{
      kDELogNameColumn : row.itemName,
      kDELogMessageColumn : text.message,
      kDELogLineColumn : text.line,
    };
  } else {
    NSString *const value = _valueText(message);
    row.cells = @{
      kDELogNameColumn : row.itemName,
      kDELogIndexColumn : message.loopIndex >= 0 ? [NSString stringWithFormat:@"[%03lld]", message.loopIndex] : @"",
      kDELogValueColumn : value,
    };
  }
  return row;
}

/// The patches that respond to the pressed layer, as the log file and MCP `logs` name them.
- (void)_fillInteractionRow:(DEHUDTableRow *)row entry:(DELogHistoryEntry *)entry
{
  NSArray<DELogHandler *> *const handlers = entry.source.handlers;
  NSString *const handledBy = [[handlers map:^id(DELogHandler *handler) {
    return handler.name;
  }] componentsJoinedByString:@", "];
  row.cells = @{
    kDELogNameColumn : row.itemName,
    kDELogEventColumn : entry.message.message,
    kDELogPositionColumn : entry.message.value ?: @"",
    kDELogHandledByColumn : handledBy.length > 0 ? handledBy : @"Nothing",
  };
  if (DELogHandler *const first = handlers.firstObject) {
    row.columnPaths = @{kDELogHandledByColumn : first.patchPath};
  }
}

- (void)_activatePatchAtPath:(DEPatchIndexPathModel *)patchPath
{
  [self.delegate logTableController:self didTapPatchAtPath:patchPath];
}

- (void)_didClear
{
  _clearedThrough = _modelController.logHistory.lastSequence;
  _renderedThrough = _clearedThrough;
}

@end

NS_ASSUME_NONNULL_END
