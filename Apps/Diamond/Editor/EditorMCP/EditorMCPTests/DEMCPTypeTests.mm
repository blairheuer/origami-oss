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
#import <EditorLib/DEModelController.h>
#import <EditorMCP/DEMCPEditTool.h>
#import <EditorTestInfra/DERealBuiltinTestCase.h>
#import <EditorTestInfra/DETestEditor.h>
#import <EditorTestInfra/DTComposition.h>
#import <EditorUtils/DEUndoManager.h>
#import <Model/DECommonPorts.h>
#import <Model/DECompactIdentifierRegistry.h>
#import <Model/DEComposition.h>
#import <Model/DEConnectionModel.h>
#import <Model/DEPatchGraph.h>
#import <Model/DEPatchInstance+TypeVariance.h>
#import <Model/DEPatchModel.h>
#import <Model/DEPatchModel+Classifications.h>
#import <Model/DEPatchModel+Search.h>
#import <Model/DEPortModel.h>
#import <Model/DETypeInfo.h>
#import <Utils/DESafeAccess.h>
#import <Utils/NSArray+DAdditions.h>

using namespace diamond::engine;

NS_ASSUME_NONNULL_BEGIN

@interface DEMCPTypeTests : DERealBuiltinTestCase
@end

@implementation DEMCPTypeTests {
  DETestEditor *_testEditor;
  DEModelController *_modelController;
}

- (void)setUp
{
  [super setUp];
  DTComposition c = DTComposition(1000)
                      .child(DTSplitter(Type::FLOAT, "Speed", 2000))
                      .child(DTSplitter(Type::FLOAT, "Copy", 2100))
                      .child(DTRectangle(4100))
                      .connect({
                        .from = {.patch = 2000, .tag = DESplitterPortTagResult},
                        .to = {.patch = 2100, .tag = DESplitterPortTagInput},
                      });
  NSError *error = nil;
  _testEditor = [DETestEditor editorFromTestComposition:c test:self error:&error];
  XCTAssertNil(error, @"%@", error);
  _modelController = _testEditor.editor.modelController;
}

- (NSString *)_idOf:(DEIdentifier)identifier
{
  return [[_modelController compactIdentifierRegistryForContainer:_modelController.composition.root]
           compactStringForIdentifier:identifier]
    ?: @"";
}

- (nullable DEPatchInstance *)_patchWithShortID:(NSString *)shortID
{
  return [_modelController.composition.root.patchGraph.patches
    de_firstObjectPassingTest:^BOOL(DEPatchInstance *patch, NSUInteger idx, BOOL *stop) {
      return [[self _idOf:patch.identifier] isEqualToString:shortID];
    }];
}

- (NSDictionary<NSString *, id> *)_edit:(NSArray<NSDictionary<NSString *, id> *> *)operations
{
  NSMutableDictionary<NSString *, id> *const answer = [NSMutableDictionary dictionary];
  XCTestExpectation *const answered = [self expectationWithDescription:@"edit answered"];
  [DEMCPEditTool editWithArguments:@{@"revision" : @(_modelController.revision), @"operations" : operations}
                   modelController:_modelController
                        completion:^(NSDictionary<NSString *, id> *result) {
                          [answer addEntriesFromDictionary:result];
                          [answered fulfill];
                        }];
  [self waitForExpectations:@[ answered ] timeout:5];
  return answer;
}

- (void)test_add_createsTheVariantThePickerInserts
{
  NSDictionary<NSString *, id> *const result = [self _edit:@[
    @{@"op" : @"add", @"as" : @"plus", @"prototype" : @"builtin.math.add"},
    @{@"op" : @"add", @"as" : @"divide", @"prototype" : @"builtin.math.div"},
    @{@"op" : @"set", @"id" : @"$plus", @"inputs" : @ {@"In[0]" : @2, @"In[1]" : @4}},
  ]];
  XCTAssertNil(result[@"error"], @"a new + takes numbers, as one from the picker does: %@", result);
  for (NSString *name in @[ @"plus", @"divide" ]) {
    DEPatchInstance *const patch = [self _patchWithShortID:DESafeString(result[@"created"][name]) ?: @""];
    XCTAssertEqual(patch.typeVariant, DEValueType::FLOAT, @"%@", name);
    XCTAssertTrue(
      DEValueSubtypesAreEqual(patch.subtypeVariant, (DEValueSubtype) {}), @"%@ is the generic Number", name);
  }
}

- (void)test_add_takesTheTypeToCreate
{
  NSDictionary<NSString *, id> *const result = [self _edit:@[
    @{@"op" : @"add", @"as" : @"picker", @"prototype" : @"builtin.multiplexer", @"type" : @"Color"},
    @{@"op" : @"set", @"id" : @"$picker", @"inputs" : @ {@"In[1]" : @"#FF0000"}},
  ]];
  XCTAssertNil(result[@"error"], @"%@", result);
  DEPatchInstance *const picker = [self _patchWithShortID:DESafeString(result[@"created"][@"picker"]) ?: @""];
  XCTAssertEqual(picker.typeVariant, DEValueType::COLOR);
  NSArray<NSDictionary<NSString *, id> *> *const added =
    DESafeArray(result[@"changes"][@"containers"][@"root"][@"patches"][@"added"]) ?: @[];
  XCTAssertEqualObjects(added.firstObject[@"type"], @"Color", @"the answer shows the type it got");

  NSString *const unknown = DESafeString(
    [self _edit:@[ @{@"op" : @"add", @"prototype" : @"builtin.math.add", @"type" : @"Purple"} ]][@"error"]);
  XCTAssertTrue([unknown containsString:@"is one of"] && [unknown containsString:@"Number"], @"%@", unknown);
  NSString *const fixed = DESafeString(
    [self _edit:@[ @{@"op" : @"add", @"prototype" : @"builtin.math.sin", @"type" : @"Number"} ]][@"error"]);
  XCTAssertTrue([fixed containsString:@"has one type"], @"%@", fixed);
}

- (void)test_set_linksAReceiverToALocalBroadcaster_andReadShowsTheLink
{
  NSDictionary<NSString *, id> *const result = [self _edit:@[
    @{
      @"op" : @"add",
      @"as" : @"tint",
      @"prototype" : @"builtin.wirelessBroadcaster",
      @"type" : @"Color",
      @"name" : @"Tint"
    },
    @{@"op" : @"add", @"as" : @"receiver", @"prototype" : @"builtin.wirelessReceiver"},
    @{@"op" : @"set", @"id" : @"$receiver", @"inputs" : @ {@"In[0]" : @ {@"from" : @"$tint.Out[0]"}}},
  ]];
  XCTAssertNil(result[@"error"], @"%@", result);
  NSString *const tint = DESafeString(result[@"created"][@"tint"]) ?: @"";
  NSString *const receiverID = DESafeString(result[@"created"][@"receiver"]) ?: @"";
  DEPatchInstance *const receiver = [self _patchWithShortID:receiverID];
  XCTAssertTrue(receiver.isLocalWirelessReceiver);
  XCTAssertEqual(
    receiver.typeVariant, DEValueType::COLOR, @"it takes the broadcaster's type, as picking it in its menu does");
  NSArray<NSDictionary<NSString *, id> *> *const added =
    DESafeArray(result[@"changes"][@"containers"][@"root"][@"patches"][@"added"]) ?: @[];
  NSDictionary<NSString *, id> *const entry =
    [added de_firstObjectPassingTest:^BOOL(NSDictionary<NSString *, id> *candidate, NSUInteger idx, BOOL *stop) {
      return [candidate[@"id"] isEqual:receiverID];
    }];
  XCTAssertEqualObjects(entry[@"name"], @"Tint", @"%@", entry);
  XCTAssertEqualObjects(
    entry[@"inputs"][@"In[0]"], (@{@"from" : [tint stringByAppendingString:@".Out[0]"]}), @"%@", entry);

  NSString *const notBroadcaster =
    DESafeString([self _edit:@[ @{
                         @"op" : @"set",
                         @"id" : receiverID,
                         @"inputs" : @ {@"In[0]" : @ {@"from" : [[self _idOf:2000] stringByAppendingString:@".Out[0]"]}}
                       } ]][@"error"]);
  XCTAssertTrue([notBroadcaster containsString:@"is not a local Broadcaster"], @"%@", notBroadcaster);
  XCTAssertTrue(
    [DESafeString([self _edit:@[ @{@"op" : @"set", @"id" : receiverID, @"inputs" : @ {@"In[0]" : @3}} ]][@"error"])
      containsString:@"is what it receives"]);
  NSDictionary<NSString *, id> *const unlinked =
    [self _edit:@[ @{@"op" : @"set", @"id" : receiverID, @"inputs" : @ {@"In[0]" : [NSNull null]}} ]];
  XCTAssertNil(unlinked[@"error"], @"%@", unlinked);
  XCTAssertNil([_modelController.composition.root.patchGraph
    findConnectionToInputPort:[self _patchWithShortID:receiverID].inputs.firstObject.identifier]);
}

- (void)test_setScope_andAGlobalLink
{
  NSDictionary<NSString *, id> *const result = [self _edit:@[
    @{
      @"op" : @"add",
      @"as" : @"accent",
      @"prototype" : @"builtin.wirelessBroadcaster",
      @"type" : @"Color",
      @"name" : @"Accent"
    },
    @{@"op" : @"setScope", @"id" : @"$accent", @"scope" : @"Global"},
    @{@"op" : @"add", @"as" : @"receiver", @"prototype" : @"builtin.wirelessReceiver"},
    @{@"op" : @"set", @"id" : @"$receiver", @"inputs" : @ {@"In[0]" : @ {@"global" : @"Accent"}}},
  ]];
  XCTAssertNil(result[@"error"], @"%@", result);
  DEPatchInstance *const accent = [self _patchWithShortID:DESafeString(result[@"created"][@"accent"]) ?: @""];
  XCTAssertTrue(accent.isGlobalWirelessBroadcaster);
  NSString *const receiverID = DESafeString(result[@"created"][@"receiver"]) ?: @"";
  DEPatchInstance *const receiver = [self _patchWithShortID:receiverID];
  XCTAssertTrue(receiver.isGlobalWirelessReceiver);
  XCTAssertEqualObjects(receiver.name, @"Accent");
  XCTAssertEqual(
    receiver.typeVariant, DEValueType::COLOR, @"it takes the broadcaster's type, as picking it in its menu does");

  NSString *const unknown = DESafeString([self
    _edit:@[ @{@"op" : @"set", @"id" : receiverID, @"inputs" : @ {@"In[0]" : @ {@"global" : @"Tint"}}} ]][@"error"]);
  XCTAssertTrue([unknown containsString:@"Accent"], @"it lists the global broadcasters that reach here: %@", unknown);
  XCTAssertTrue(
    [DESafeString([self _edit:@[ @{@"op" : @"setScope", @"id" : receiverID, @"scope" : @"Local"} ]][@"error"])
      containsString:@"follows its link"]);

  NSDictionary<NSString *, id> *const unlinked =
    [self _edit:@[ @{@"op" : @"set", @"id" : receiverID, @"inputs" : @ {@"In[0]" : [NSNull null]}} ]];
  XCTAssertNil(unlinked[@"error"], @"%@", unlinked);
  XCTAssertTrue([self _patchWithShortID:receiverID].isLocalWirelessReceiver, @"None in the menu makes it local again");
}

- (void)test_setType_changesTheTypeByItsName_andUndoes
{
  NSDictionary<NSString *, id> *const result =
    [self _edit:@[ @{@"op" : @"setType", @"id" : [self _idOf:2100], @"type" : @"Position"} ]];
  XCTAssertNil(result[@"error"], @"%@", result);
  DEPatchInstance *const copy = [_modelController.composition.root findPatchWithIdentifier:2100];
  XCTAssertEqual(copy.typeVariant, DEValueType::VEC2);
  XCTAssertEqual(copy.inputs.firstObject.typeInfo.type, DEValueType::VEC2);
  NSArray<NSDictionary<NSString *, id> *> *const changed =
    DESafeArray(result[@"changes"][@"containers"][@"root"][@"patches"][@"changed"]) ?: @[];
  NSDictionary<NSString *, id> *const change =
    [changed de_firstObjectPassingTest:^BOOL(NSDictionary<NSString *, id> *entry, NSUInteger idx, BOOL *stop) {
      return [entry[@"id"] isEqual:[self _idOf:2100]];
    }];
  XCTAssertEqualObjects(
    change[@"type"], @"Position", @"read shows the type, so the answer's changes do: %@", result[@"changes"]);

  XCTAssertNil(([self _edit:@[ @{@"op" : @"setType", @"id" : [self _idOf:2100], @"type" : @"Position"} ]][@"error"]),
               @"the same type is no change");
  [_modelController.undoManager undo];
  XCTAssertEqual([_modelController.composition.root findPatchWithIdentifier:2100].typeVariant, DEValueType::FLOAT);
  XCTAssertNotNil([_modelController.composition.root.patchGraph
                    findConnectionToInputPort:[_modelController.composition.root findPatchWithIdentifier:2100]
                                                .inputs.firstObject.identifier],
                  @"Undo brings the connection back");
}

- (void)test_setPortCount_addsAndRemovesRepeatingPorts
{
  NSDictionary<NSString *, id> *const result = [self _edit:@[
    @{@"op" : @"add", @"as" : @"plus", @"prototype" : @"builtin.math.add"},
    @{@"op" : @"setPortCount", @"id" : @"$plus", @"inputs" : @4},
  ]];
  XCTAssertNil(result[@"error"], @"%@", result);
  NSString *const plus = DESafeString(result[@"created"][@"plus"]) ?: @"";
  XCTAssertEqual([self _patchWithShortID:plus].inputs.count, 4u);
  NSArray<NSDictionary<NSString *, id> *> *const added =
    DESafeArray(result[@"changes"][@"containers"][@"root"][@"patches"][@"added"]) ?: @[];
  XCTAssertEqualObjects(added.firstObject[@"inputCount"], @4, @"read shows the count: %@", result[@"changes"]);

  XCTAssertNil(([self _edit:@[ @{@"op" : @"setPortCount", @"id" : plus, @"inputs" : @3} ]][@"error"]));
  XCTAssertEqual([self _patchWithShortID:plus].inputs.count, 3u);
}

- (void)test_mistakes_nameWhatIsAllowed
{
  NSDictionary<NSString *, NSDictionary<NSString *, id> *> *const cases = @{
    @"`type` is one of" : @ {@"op" : @"setType", @"id" : [self _idOf:2000], @"type" : @"Vector Space"},
    @"type cannot change" : @ {@"op" : @"setType", @"id" : [self _idOf:4100], @"type" : @"Number"},
    @"cannot be added or removed" : @ {@"op" : @"setPortCount", @"id" : [self _idOf:2000], @"inputs" : @3},
    @"takes `inputs` or `outputs`" : @ {@"op" : @"setPortCount", @"id" : [self _idOf:2000]},
  };
  [cases enumerateKeysAndObjectsUsingBlock:^(NSString *message, NSDictionary<NSString *, id> *operation, BOOL *stop) {
    NSDictionary<NSString *, id> *const result = [self _edit:@[ operation ]];
    XCTAssertTrue([DESafeString(result[@"error"]) containsString:message], @"%@: %@", message, result);
  }];
  NSDictionary<NSString *, id> *const outOfRange = [self _edit:@[
    @{@"op" : @"add", @"as" : @"plus", @"prototype" : @"builtin.math.add"},
    @{@"op" : @"setPortCount", @"id" : @"$plus", @"inputs" : @1000},
  ]];
  XCTAssertTrue([DESafeString(outOfRange[@"error"]) containsString:@"goes from"], @"%@", outOfRange);
}

@end

NS_ASSUME_NONNULL_END
