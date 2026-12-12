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

#import <EditorLib/DEComposition+NewDocumentCreator.h>
#import <EditorLib/DEEditorFocus+Constructors.h>
#import <EditorLib/DEInsertionModel+ConnectionMutations.h>
#import <EditorLib/DEInsertionModel+Mutations.h>
#import <EditorLib/DEInsertionModel+WirelessMutations.h>
#import <EditorLib/DEPatchLibrary.h>
// TODO: Remove this private header
#import <EditorLib/DEPatchLibrary+Private.h>
#import <EditorLib/DEPatchLibraryMain.h>
#import <EditorLib/DEPatchViewLayout+Utils.h>
#import <EditorLib/DEStyle.h>
#import <EditorModel/DEInsertionModel.h>
#import <EditorModel/DEModel.h>
#import <EditorRemodel/DEEditorFocus.h>
#import <EditorTestInfra/DERealBuiltinTestCase.h>
#import <EditorTestInfra/DETestEditor.h>
#import <Model/DECommonPatches.h>
#import <Model/DEConnectionModel+Utils.h>
#import <Model/DEPatchAndValuesModel+Mutations.h>
#import <Model/DEPatchEditorData.h>
#import <Model/DEPatchModel+Classifications.h>
#import <Model/DEPatchModel+Mutations.h>
#import <Model/DEPatchModel+Search.h>
#import <Model/DEPatchPrototypeNameLookup.h>
#import <Model/DEPortModel.h>
#import <Model/DEPortModel+Mutations.h>
#import <Model/DETypeInfo.h>
#import <Model/DEValue.h>
#import <Model/DEWirelessBroadcastState.h>
#import <Model/DEWirelessReceiverOrigin.h>

@interface DEInsertionModelWirelessMutationsTests : DERealBuiltinTestCase
@end

@implementation DEInsertionModelWirelessMutationsTests

// Just an empty document with a switch in it called "ABCD"
- (DEInsertionModel *)modelWithSwitch
{
  DEComponentNewDocumentCreator emptyDocument = [DEComposition newDefaultDocumentUsingPatchLibrary:self.patchLibrary];
  DEInsertionModel *current = [DEInsertionModel modelWithPatch:emptyDocument.composition.root
                                                        values:emptyDocument.values
                                           focusAfterInsertion:[DEEditorFocus graph]];

  // Insert the switch patch
  DELibraryInstance switchPatch = [self.patchLibrary defaultNewInstanceForPrototype:DEPatchPrototypeSwitch];
  switchPatch.instance = [switchPatch.instance modelByChangingName:@"ABCD"];
  current = [current insertInstanceFromLibrary:switchPatch mainLookup:nil];
  return current;
}

- (DEInsertionModel *)replaceOutput:(DEIdentifier)portID inModel:(DEInsertionModel *)model
{
  return [model replaceOutputPortWithBroadcaster:portID
                                    patchLibrary:self.patchLibrary
                                      nameLookup:self.patchLibrary.prototypeNameLookup
                             broadcasterPosition:CGPointMake(10, 5)
                                receiverPosition:^CGPoint(DEPatchInstance *receiver, DEIdentifier inputPortID) {
                                  return CGPointMake(30, 10);
                                }
                                      mainLookup:nil];
}

- (void)assertReplacementWithDestinationCount:(NSUInteger)count inModel:(DEInsertionModel *)before
{
  DEPatchInstance *source = before.patch.patchGraph.patches.lastObject;
  DEPortModel *output = source.outputs.firstObject;
  DEPatchLibraryMain *splitter = [self.patchLibrary variantPatchForPrototype:DEPatchPrototypeSplitter
                                                                withPortType:output.typeInfo.type
                                                           preferPortSubtype:output.typeInfo.subtype];
  NSMutableArray<DEPatchInstance *> *destinations = [NSMutableArray new];
  for (NSUInteger i = 0; i < count; i++) {
    DELibraryInstance destination = [splitter newUniqueInstance];
    [destinations addObject:destination.instance];
    before = [before insertInstanceFromLibrary:destination mainLookup:nil];
    before = [before addConnectionToPort:destination.instance.inputs.firstObject.identifier fromPort:output.identifier];
  }

  DELibraryInstance unrelatedSource = [splitter newUniqueInstance];
  DELibraryInstance unrelatedDestination = [splitter newUniqueInstance];
  before = [before insertInstanceFromLibrary:unrelatedSource mainLookup:nil];
  before = [before insertInstanceFromLibrary:unrelatedDestination mainLookup:nil];
  before = [before addConnectionToPort:unrelatedDestination.instance.inputs.firstObject.identifier
                              fromPort:unrelatedSource.instance.outputs.firstObject.identifier];
  DEConnectionModel *unrelatedConnection =
    [before.patch findConnectionToInputPort:unrelatedDestination.instance.inputs.firstObject.identifier];

  DEInsertionModel *after = [self replaceOutput:output.identifier inModel:before];
  DEPatchInstance *broadcaster =
    [after.patch findPatchWithIdentifier:after.focus.selectedPatches.firstObject.unsignedLongLongValue];
  XCTAssertTrue(broadcaster.isLocalWirelessBroadcaster);
  XCTAssertEqual(after.focus.target, DEEditorFocusTargetPatchTitle);
  XCTAssertEqualObjects(broadcaster.name, source.name);
  XCTAssertEqual(broadcaster.inputs.firstObject.typeInfo.type, output.typeInfo.type);
  XCTAssertTrue(DEValueSubtypesAreEqual(broadcaster.inputs.firstObject.typeInfo.subtype, output.typeInfo.subtype));
  XCTAssertEqualObjects(
    [[after.patch findPatchWithIdentifier:source.identifier] findOutputPort:output.identifier].typeInfo,
    output.typeInfo);
  XCTAssertTrue(CGPointEqualToPoint(broadcaster.editorData.position, CGPointMake(10, 5)));
  XCTAssertEqual(after.patch.patchGraph.patches.count, before.patch.patchGraph.patches.count + count + 1);
  XCTAssertEqual([before.patch findConnectionsFromOutputPort:output.identifier].count, count);
  NSArray<DEConnectionModel *> *sourceConnections = [after.patch findConnectionsFromOutputPort:output.identifier];
  XCTAssertEqual(sourceConnections.count, 1);
  XCTAssertEqual(sourceConnections.firstObject.toPatch, broadcaster.identifier);
  XCTAssertEqualObjects([after.patch findConnectionToInputPort:unrelatedConnection.toPort], unrelatedConnection);

  NSMutableSet<NSNumber *> *receiverIDs = [NSMutableSet new];
  for (DEPatchInstance *destination in destinations) {
    DEConnectionModel *connection = [after.patch findConnectionToInputPort:destination.inputs.firstObject.identifier];
    DEPatchInstance *receiver = [after.patch findPatchWithIdentifier:connection.fromPatch];
    XCTAssertTrue(receiver.isLocalWirelessReceiver);
    XCTAssertEqual(receiver.outputs.firstObject.typeInfo.type, output.typeInfo.type);
    XCTAssertTrue(DEValueSubtypesAreEqual(receiver.outputs.firstObject.typeInfo.subtype, output.typeInfo.subtype));
    XCTAssertTrue(CGPointEqualToPoint(receiver.editorData.position, CGPointMake(30, 10)));
    [receiverIDs addObject:@(receiver.identifier)];
    DEConnectionModel *wireless =
      [after.patch findConnectionToInputPort:[DEWirelessBroadcastState receiverPort:receiver].identifier];
    XCTAssertEqual(wireless.fromPatch, broadcaster.identifier);
    XCTAssertEqual(wireless.fromPort, [DEWirelessBroadcastState broadcasterPort:broadcaster].identifier);
  }
  XCTAssertEqual(receiverIDs.count, count);

  DEInsertionModel *renamed = [after setName:@"Signal" forPatch:broadcaster.identifier];
  XCTAssertEqualObjects([NSSet setWithArray:renamed.patch.patchGraph.connections],
                        [NSSet setWithArray:after.patch.patchGraph.connections]);
}

- (void)testReplaceUnconnectedOutputWithBroadcaster
{
  [self assertReplacementWithDestinationCount:0 inModel:[self modelWithSwitch]];
}

- (void)testReplaceSingleConnectionWithBroadcaster
{
  [self assertReplacementWithDestinationCount:1 inModel:[self modelWithSwitch]];
}

- (void)testReplaceBranchedConnectionsWithBroadcaster
{
  [self assertReplacementWithDestinationCount:3 inModel:[self modelWithSwitch]];
}

- (void)testReplacementUsesOutputTypeForBroadcasterAndReceivers
{
  for (DEValueType type : {DEValueType::FLOAT, DEValueType::STRING, DEValueType::BOOLEAN, DEValueType::IMAGE}) {
    DEInsertionModel *before = [self modelWithSwitch];
    DELibraryInstance source = [[self.patchLibrary variantPatchForPrototype:DEPatchPrototypeSplitter
                                                               withPortType:type] newUniqueInstance];
    source.instance = [source.instance modelByChangingName:@"Typed Signal"];
    XCTAssertEqual(source.instance.outputs.firstObject.typeInfo.type, type);
    before = [before insertInstanceFromLibrary:source mainLookup:nil];
    [self assertReplacementWithDestinationCount:3 inModel:before];
  }
}

- (void)testReplaceConstrainedOutputWithBroadcaster
{
  DEInsertionModel *before = [self modelWithSwitch];
  DELibraryInstance source = [[self.patchLibrary variantPatchForPrototype:DEPatchPrototypeSplitter
                                                             withPortType:DEValueType::FLOAT] newUniqueInstance];
  source.instance = [source.instance modelByChangingName:@"Constrained Signal"];
  before = [before insertInstanceFromLibrary:source mainLookup:nil];
  DEPortModel *output = source.instance.outputs.firstObject;
  DETypeInfo *constrainedType = [[DETypeInfo alloc] initWithType:output.typeInfo.type
                                                         subtype:output.typeInfo.subtype
                                                    maximumValue:[DEValue valueWithFloat:100]
                                                    minimumValue:[DEValue valueWithFloat:0]
                                               autoSentinelValue:[DEValue valueWithFloat:-1]
                                                dependencyVector:std::vector<uint8_t> {0}];
  before =
    [before insertionModelWithPatch:[before.patch modelByUpdatingPort:[output modelWithTypeInfo:constrainedType]]];
  [self assertReplacementWithDestinationCount:3 inModel:before];
}

- (void)testLongNamedReceiversAtAdjacentInputsDoNotOverlap
{
  DELibraryInstance receiver = [[self.patchLibrary variantPatchForPrototype:DEPatchPrototypeWirelessReceiver
                                                               withPortType:DEValueType::FLOAT] newUniqueInstance];
  Class layoutClass = [DEPatchViewLayout layoutForPatch:receiver.instance];
  DEPatchViewLayout *layout = [[layoutClass alloc] initWithPatch:receiver.instance
                                                          origin:CGPointZero
                                                            size:CGSizeZero
                                                           title:@"A long broadcaster name shared by every receiver"
                                                        subtitle:nil
                                                        typeName:nil
                                                   prototypeName:receiver.instance.prototype
                                                  layoutDelegate:nil];
  CGRect first = [layout frameInGridToLeftOfPoint:CGPointMake(100, 20) avoidingFrames:@[]];
  CGRect second = [layout frameInGridToLeftOfPoint:CGPointMake(100, 22)
                                    avoidingFrames:@[ [NSValue valueWithRect:first] ]];
  CGRect destination = CGRectMake(100, 0, 20, 100);
  XCTAssertFalse(CGRectIntersectsRect(first, destination));
  XCTAssertFalse(CGRectIntersectsRect(second, destination));
  XCTAssertFalse(CGRectIntersectsRect(first, second));
  XCTAssertLessThan(CGRectGetMaxX(second), CGRectGetMinX(first));
  XCTAssertEqual(CGRectGetWidth(first), CGRectGetWidth(layout.frame) / deGrid);
  XCTAssertEqual(CGRectGetHeight(first), CGRectGetHeight(layout.frame) / deGrid);
  XCTAssertEqualWithAccuracy(100 - CGRectGetMaxX(first), [DEStyle patchEditorXGridOffset] + 5, 0.001);
  XCTAssertGreaterThanOrEqual(CGRectGetMinX(first) - CGRectGetMaxX(second), [DEStyle patchEditorXGridOffset] + 5);
}

- (void)testInitialReceiverGapAllowsShortBroadcasterRename
{
  DELibraryInstance receiver = [[self.patchLibrary variantPatchForPrototype:DEPatchPrototypeWirelessReceiver
                                                               withPortType:DEValueType::FLOAT] newUniqueInstance];
  Class layoutClass = [DEPatchViewLayout layoutForPatch:receiver.instance];
  DEPatchViewLayout *initial = [[layoutClass alloc] initWithPatch:receiver.instance
                                                           origin:CGPointZero
                                                             size:CGSizeZero
                                                            title:@""
                                                         subtitle:nil
                                                         typeName:nil
                                                    prototypeName:receiver.instance.prototype
                                                   layoutDelegate:nil];
  CGRect placed = [initial frameInGridToLeftOfPoint:CGPointMake(100, 20) avoidingFrames:@[]];
  DEPatchViewLayout *renamed = [initial layoutWithTitle:@"Signal"];
  CGRect expanded = CGRectMake(
    placed.origin.x, placed.origin.y, CGRectGetWidth(renamed.frame) / deGrid, CGRectGetHeight(renamed.frame) / deGrid);
  XCTAssertLessThan(CGRectGetMaxX(expanded), 100);
}

- (void)testReplaceInputWithBroadcasterIsNoOp
{
  DEInsertionModel *before = [self modelWithSwitch];
  DEPortModel *input = before.patch.patchGraph.patches.lastObject.inputs.firstObject;
  XCTAssertEqual([self replaceOutput:input.identifier inModel:before], before);
}

- (void)testRenamedWirelessBroadcasterHasSwitchName
{
  DEInsertionModel *current = [self modelWithSwitch];

  // Create an insertion model with the wireless broadcaster
  DELibraryInstance wirelessBroadcasterPatch =
    [[self.patchLibrary variantPatchForPrototype:DEPatchPrototypeWirelessBroadcaster
                                    withPortType:DEValueType::FLOAT] newUniqueInstance];

  DEPortModel *switchOutput = [[[current.patch.patchGraph.patches lastObject] outputs] firstObject];
  DEInsertionModel *wirelessInsertionModel =
    [current insertionModelWithPatch:[current.patch modelByAddingPatch:wirelessBroadcasterPatch.instance]];
  wirelessInsertionModel = [wirelessInsertionModel addValues:wirelessBroadcasterPatch.values];

  // TODO: Replace DEInsertionModel+WirelessMutationsTests with new test infra
  // So we can remove self.patchLibrary.prototypeNameLookup
  // Method under test
  DEInsertionModel *renamed =
    [wirelessInsertionModel customNamedBroadcasterForPatch:wirelessBroadcasterPatch.instance
                                                nameLookup:self.patchLibrary.prototypeNameLookup
                                                      port:switchOutput];

  XCTAssertEqualObjects(@"ABCD", [renamed.patch.patchGraph.patches.lastObject name], @"Name should have propagated");
}

@end
