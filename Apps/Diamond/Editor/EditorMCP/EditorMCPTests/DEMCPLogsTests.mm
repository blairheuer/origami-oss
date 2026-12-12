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

#import <XCTest/XCTest.h>

#import <EditorLib/DEEditor.h>
#import <EditorLib/DELogHistory.h>
#import <EditorLib/DEModelController.h>
#import <EditorMCP/DEMCPLogsTool.h>
#import <EditorTestInfra/DETestEditor.h>
#import <EditorTestInfra/DTComposition.h>
#import <Model/DECompactIdentifierRegistry.h>
#import <Model/DEComposition.h>
#import <Model/DELogMessage.h>
#import <Model/DEPatchIndexPathModel.h>
#import <Model/DEPatchModel.h>
#import <Utils/NSArray+DAdditions.h>
#import <diamond/foundation/PatchIndexPath.h>

using namespace diamond::engine;

NS_ASSUME_NONNULL_BEGIN

static DELogMessage *_message(const diamond::engine::PatchIndexPath &path, NSString *text, DELogType logType)
{
  return [[DELogMessage alloc] initWithPatchPath:[DEPatchIndexPathModel modelWithEnginePatchIndexPath:path]
                                         message:text
                                           value:nil
                                         logType:logType];
}

@interface DEMCPLogsTests : XCTestCase
@end

@implementation DEMCPLogsTests {
  DETestEditor *_testEditor;
  DEModelController *_modelController;
  DEComponent *_component;
}

- (void)setUp
{
  [super setUp];
  DTComposition c = DTComposition(1000)
                      .mainComponent(DTMainComponent("Card", 5000).child(DTSplitter(Type::FLOAT, "Inner", 5100)))
                      .child(DTPatchComponentInstance("Card", 6000))
                      .child(DTSplitter(Type::FLOAT, "Speed", 2000))
                      .child(DTScreen(4000).child(DTRectangle(4100)));

  NSError *error = nil;
  _testEditor = [DETestEditor editorFromTestComposition:c test:self error:&error];
  XCTAssertNil(error, @"%@", error);
  _modelController = _testEditor.editor.modelController;
  _component = _modelController.composition.documentComponents.anyObject;
}

- (NSString *)_idOf:(DEIdentifier)identifier inContainer:(DEPatchContainer *)container
{
  return [[_modelController compactIdentifierRegistryForContainer:container] compactStringForIdentifier:identifier];
}

- (NSArray<NSNumber *> *)_sequencesOf:(NSDictionary<NSString *, id> *)logs
{
  return [logs[@"entries"] map:^id(NSDictionary<NSString *, id> *entry) {
    return entry[@"seq"];
  }];
}

- (void)test_patchLogs_comeInOrder_withWhereTheyHappened_throughComponentInstances
{
  const auto &root = diamond::engine::emptyPatchIndexPath();
  [_modelController.logHistory recordMessages:@[
    _message(root.child(2000, 0), @"hello", DELogType::INFO),
    _message(root.child(6000, 0).child(5100, 0), @"boom", DELogType::ERROR),
  ]
                                         kind:DELogHistoryEntryKindPatch];

  NSDictionary<NSString *, id> *const logs = [DEMCPLogsTool logsAfterSequence:0
                                                                        limit:200
                                                              modelController:_modelController];
  DEPatchContainer *const rootContainer = _modelController.composition.root;
  XCTAssertEqualObjects(logs[@"cursor"], @2);
  XCTAssertNil(logs[@"dropped"]);
  XCTAssertNil(logs[@"more"]);
  NSArray<NSDictionary<NSString *, id> *> *const entries = logs[@"entries"];
  XCTAssertEqual(entries.count, 2u);
  XCTAssertEqualObjects(entries[0][@"kind"], @"log");
  XCTAssertEqualObjects(entries[0][@"level"], @"info");
  XCTAssertEqualObjects(entries[0][@"message"], @"hello");
  XCTAssertEqualObjects(entries[0][@"revision"], @(_modelController.revision));
  XCTAssertEqualObjects(logs[@"revision"], @(_modelController.revision));
  XCTAssertEqualObjects(
    entries[0][@"at"],
    (@{@"container" : @"root", @"patch" : [self _idOf:2000 inContainer:rootContainer], @"name" : @"Speed"}));
  XCTAssertEqualObjects(entries[1][@"level"], @"error");
  XCTAssertEqualObjects(
    entries[1][@"at"], (@{
      @"container" : _component.prototype,
      @"path" :
        @[ @{@"container" : @"root", @"instance" : [self _idOf:6000 inContainer:rootContainer], @"loopIndex" : @0} ],
      @"patch" : [self _idOf:5100 inContainer:_component],
      @"name" : @"Inner",
    }));
}

- (void)test_clicksAndSystemMessages_haveTheirKind_andSystemMessagesNoPlace
{
  [_modelController.logHistory recordMessages:@[
    _message(diamond::engine::emptyPatchIndexPath().child(4000, 0).child(4100, 0), @"Viewer click", DELogType::INFO)
  ]
                                         kind:DELogHistoryEntryKindViewerClick];
  [_modelController.logHistory
    recordMessages:@[ _message(diamond::engine::emptyPatchIndexPath(), @"Prototype restarted", DELogType::INFO) ]
              kind:DELogHistoryEntryKindSystem];

  NSArray<NSDictionary<NSString *, id> *> *const entries =
    [DEMCPLogsTool logsAfterSequence:0 limit:200 modelController:_modelController][@"entries"];
  XCTAssertEqualObjects(entries[0][@"kind"], @"click");
  XCTAssertNil(entries[0][@"level"]);
  XCTAssertNotNil(entries[0][@"at"]);
  XCTAssertEqualObjects(entries[1][@"kind"], @"system");
  XCTAssertNil(entries[1][@"at"]);
}

- (void)test_aCursor_returnsOnlyNewerEntries_andALimitSaysMoreAreWaiting
{
  const auto path = diamond::engine::emptyPatchIndexPath().child(2000, 0);
  for (NSString *text in @[ @"1", @"2", @"3", @"4", @"5" ]) {
    [_modelController.logHistory recordMessages:@[ _message(path, text, DELogType::INFO) ]
                                           kind:DELogHistoryEntryKindPatch];
  }

  NSDictionary<NSString *, id> *const first = [DEMCPLogsTool logsAfterSequence:2
                                                                         limit:2
                                                               modelController:_modelController];
  XCTAssertEqualObjects([self _sequencesOf:first], (@[ @3, @4 ]));
  XCTAssertEqualObjects(first[@"cursor"], @4);
  XCTAssertEqualObjects(first[@"more"], @YES);

  NSDictionary<NSString *, id> *const second = [DEMCPLogsTool logsAfterSequence:4
                                                                          limit:2
                                                                modelController:_modelController];
  XCTAssertEqualObjects([self _sequencesOf:second], (@[ @5 ]));
  XCTAssertNil(second[@"more"]);

  NSDictionary<NSString *, id> *const nothingNew = [DEMCPLogsTool logsAfterSequence:5
                                                                              limit:2
                                                                    modelController:_modelController];
  XCTAssertEqualObjects(nothingNew[@"entries"], @[]);
  XCTAssertEqualObjects(nothingNew[@"cursor"], @5);
  XCTAssertNil(nothingNew[@"reset"]);

  // A cursor from before the document was reopened starts from the beginning.
  NSDictionary<NSString *, id> *const reopened = [DEMCPLogsTool logsAfterSequence:500
                                                                            limit:2
                                                                  modelController:_modelController];
  XCTAssertEqualObjects(reopened[@"reset"], @YES);
  XCTAssertEqualObjects([self _sequencesOf:reopened], (@[ @1, @2 ]));
  XCTAssertEqualObjects(reopened[@"cursor"], @2);
}

- (void)test_entriesOlderThanTheHistory_areCountedAsDropped
{
  const auto path = diamond::engine::emptyPatchIndexPath().child(2000, 0);
  const NSUInteger capacity = _modelController.logHistory.capacity;
  for (NSUInteger index = 0; index < capacity + 5; index++) {
    [_modelController.logHistory recordMessages:@[ _message(path, @"tick", DELogType::INFO) ]
                                           kind:DELogHistoryEntryKindPatch];
  }

  NSDictionary<NSString *, id> *const logs = [DEMCPLogsTool logsAfterSequence:0
                                                                        limit:1
                                                              modelController:_modelController];
  XCTAssertEqualObjects(logs[@"dropped"], @5);
  XCTAssertEqualObjects([self _sequencesOf:logs], (@[ @6 ]));
}

- (void)test_watch_keepsTheLatestValueOfEachLabel_untilARestart
{
  const auto path = diamond::engine::emptyPatchIndexPath().child(2000, 0);
  DELogHistory *const history = _modelController.logHistory;
  [history recordWatchMessages:@[ [[DELogMessage alloc]
                                 initWithPatchPath:[DEPatchIndexPathModel modelWithEnginePatchIndexPath:path]
                                           message:@"1"
                                             value:@"Scale"
                                           logType:DELogType::WATCH] ]];
  [history recordWatchMessages:@[
    [[DELogMessage alloc] initWithPatchPath:[DEPatchIndexPathModel modelWithEnginePatchIndexPath:path]
                                    message:@"1.5"
                                      value:@"Scale"
                                    logType:DELogType::WATCH],
    [[DELogMessage alloc] initWithPatchPath:[DEPatchIndexPathModel modelWithEnginePatchIndexPath:path]
                                    message:@"0.2"
                                      value:@"Opacity"
                                    logType:DELogType::WATCH],
  ]];

  NSArray<NSDictionary<NSString *, id> *> *const watch = [DEMCPLogsTool logsAfterSequence:0
                                                                                    limit:200
                                                                          modelController:_modelController][@"watch"];
  XCTAssertEqual(watch.count, 2u);
  XCTAssertEqualObjects(watch[0][@"label"], @"Scale");
  XCTAssertEqualObjects(watch[0][@"value"], @"1.5");
  XCTAssertEqualObjects(watch[0][@"at"][@"name"], @"Speed");
  XCTAssertEqualObjects(watch[1][@"label"], @"Opacity");

  [history prototypeDidRestartWithMessage:_message(diamond::engine::emptyPatchIndexPath(),
                                                   @"Prototype restarted",
                                                   DELogType::INFO)];
  XCTAssertEqualObjects([DEMCPLogsTool logsAfterSequence:0 limit:200 modelController:_modelController][@"watch"], @[]);
}

- (void)test_aRestart_clearsTheHistory_butKeepsCounting
{
  const auto path = diamond::engine::emptyPatchIndexPath().child(2000, 0);
  for (NSString *text in @[ @"1", @"2", @"3" ]) {
    [_modelController.logHistory recordMessages:@[ _message(path, text, DELogType::INFO) ]
                                           kind:DELogHistoryEntryKindPatch];
  }
  [_modelController.logHistory prototypeDidRestartWithMessage:_message(diamond::engine::emptyPatchIndexPath(),
                                                                       @"Prototype restarted",
                                                                       DELogType::INFO)];

  NSDictionary<NSString *, id> *const fromBefore = [DEMCPLogsTool logsAfterSequence:1
                                                                              limit:200
                                                                    modelController:_modelController];
  XCTAssertEqualObjects(fromBefore[@"restarted"], @YES);
  XCTAssertNil(fromBefore[@"dropped"]);
  XCTAssertEqualObjects([self _sequencesOf:fromBefore], (@[ @4 ]));
  XCTAssertEqualObjects(fromBefore[@"entries"][0][@"kind"], @"system");

  NSDictionary<NSString *, id> *const upToDate = [DEMCPLogsTool logsAfterSequence:3
                                                                            limit:200
                                                                  modelController:_modelController];
  XCTAssertNil(upToDate[@"restarted"]);
  XCTAssertEqualObjects([self _sequencesOf:upToDate], (@[ @4 ]));
}

- (void)test_aPatchThatIsNoLongerThere_isMarkedGone
{
  [_modelController.logHistory
    recordMessages:@[ _message(diamond::engine::emptyPatchIndexPath().child(9999, 0), @"old", DELogType::INFO) ]
              kind:DELogHistoryEntryKindPatch];
  NSDictionary<NSString *, id> *const at = [DEMCPLogsTool logsAfterSequence:0
                                                                      limit:200
                                                            modelController:_modelController][@"entries"][0][@"at"];
  XCTAssertEqualObjects(at[@"gone"], @YES);
  XCTAssertNil(at[@"name"]);
}

@end

NS_ASSUME_NONNULL_END
