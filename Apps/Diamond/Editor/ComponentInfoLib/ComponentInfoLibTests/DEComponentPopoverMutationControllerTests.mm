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

#import <OCMock/OCMock.h>
#import <XCTest/XCTest.h>

#import <ComponentInfoLib/DEComponentPopoverMutationController.h>
#import <ComponentInfoLib/DEEditableComponentWrapper.h>
#import <EditorLib/DEEditor.h>
#import <EditorLib/DEModelController.h>
#import <EditorUtils/DEPatchLayoutCoordinator.h>
#import <Model/DEComposition.h>
#import <Model/DEPatchEditorData+Mutations.h>
#import <Model/DEPatchEditorDataBuilder.h>
#import <Model/DEPatchEditorDataLibraryInfo.h>
#import <Model/DEPatchEditorDataLibraryInfoBuilder.h>
#import <Model/DEPatchEditorDataLibraryInfoExample.h>
#import <Model/DEPortEditorData.h>
#import <Model/DEPortModel.h>
#import <Model/DETypeInfo+Factories.h>
#import <Model/DEValue.h>

@interface _DEMutObserver : NSObject <DEComponentPopoverMutationObserver>
@property (nonatomic) NSUInteger mutCount;
@property (nonatomic) NSUInteger reloadCount;
@property (nonatomic) NSUInteger catCount;
@property (nonatomic) NSUInteger exCount;
@property (nonatomic, strong) NSString *lastCat;
@end

@implementation _DEMutObserver
- (void)componentPopoverDidMutateComponent:(DEEditableComponentWrapper *)c insertionModel:(DEInsertionModel *)m
{
  _mutCount++;
}

- (void)componentPopoverReloadData
{
  _reloadCount++;
}

- (void)componentPopoverDidAddInputPorts:(NSArray<DEPortModel *> *)p
{
}

- (void)componentPopoverDidAddOutputPorts:(NSArray<DEPortModel *> *)p
{
}

- (void)componentPopoverDidUpdatePortAfterMutations:(DEPortModel *)p
{
}

- (void)componentPopoverDidChangeCategory:(NSString *)c
{
  _catCount++;
  _lastCat = c;
}

- (void)componentPopoverDidAddExample:(DEPatchEditorDataLibraryInfoExample *)e
{
  _exCount++;
}

@end

@interface DEComponentPopoverMutationControllerTests : XCTestCase
@end

@implementation DEComponentPopoverMutationControllerTests {
  id _mockEditor;
  id _mockComp;
  id _mockMC;
  id _mockLC;
  _DEMutObserver *_obs;
  DEComponentPopoverMutationController *_ctrl;
}

- (void)setUp
{
  [super setUp];
  _mockEditor = OCMClassMock([DEEditor class]);
  _mockMC = OCMClassMock([DEModelController class]);
  _mockLC = OCMProtocolMock(@protocol(DEPatchLayoutCoordinator));
  OCMStub([_mockEditor modelController]).andReturn(_mockMC);
  OCMStub([_mockEditor patchLayoutCoordinator]).andReturn(_mockLC);
  OCMStub([_mockLC centerInsertionPoint]).andReturn(CGPointMake(50, 50));
  OCMStub([_mockLC suggestPatchPosition:CGPointMake(50, 50)]).andReturn(CGPointMake(50, 50));
  _obs = [_DEMutObserver new];
}

- (void)tearDown
{
  [_mockEditor stopMocking];
  [_mockComp stopMocking];
  [_mockMC stopMocking];
  [_mockLC stopMocking];
  [super tearDown];
}

- (void)_setup:(DEPatchEditorData *)ed ins:(NSArray *)ins outs:(NSArray *)outs
{
  _mockComp = OCMClassMock([DEEditableComponentWrapper class]);
  OCMStub([_mockComp editorData]).andReturn(ed);
  OCMStub([_mockComp visibleInputs]).andReturn(ins);
  OCMStub([_mockComp visibleOutputs]).andReturn(outs);
  OCMStub([_mockComp name]).andReturn(@"Comp");
  OCMStub([_mockComp insertionModelFromCurrentComponent]).andReturn(nil);
  OCMStub([_mockComp modelByApplyingEditorData:[OCMArg any]]).andReturn(_mockComp);
  OCMStub([_mockComp modelWithVisibleInputs:[OCMArg any]]).andReturn(_mockComp);
  OCMStub([_mockComp modelWithVisibleOutputs:[OCMArg any]]).andReturn(_mockComp);
  OCMStub([_mockComp modelByChangingName:[OCMArg any] composition:[OCMArg any]]).andReturn(_mockComp);
  OCMStub([_mockComp modelByDeletingPortAndPublishedPatch:[OCMArg any]]).andReturn(_mockComp);
  OCMStub([_mockComp syncBindingPatch:[OCMArg any]]).andReturn(_mockComp);
  _ctrl = [[DEComponentPopoverMutationController alloc] initWithEditableComponent:_mockComp editor:_mockEditor];
  [_ctrl addObserver:_obs];
}

- (DEPortModel *)_port:(NSString *)n id:(DEIdentifier)i
{
  return [[DEPortModel alloc] initWithName:n
                                identifier:i
                                       tag:1
                                  typeInfo:[DETypeInfo typeInfoWithType:DEValueType::FLOAT]
                              defaultValue:[DEValue valueWithFloat:0]
                                editorData:[DEPortEditorData defaultEditorData]
                              loopBehavior:DEPortLoopBehavior::Default
                             virtualPortID:DEIdentifierInvalid];
}

- (DEPortModel *)_port:(NSString *)n id:(DEIdentifier)i cat:(NSString *)c
{
  DEPortEditorData *ed = [[DEPortEditorData defaultEditorData] withCategory:c];
  return [[DEPortModel alloc] initWithName:n
                                identifier:i
                                       tag:1
                                  typeInfo:[DETypeInfo typeInfoWithType:DEValueType::FLOAT]
                              defaultValue:[DEValue valueWithFloat:0]
                                editorData:ed
                              loopBehavior:DEPortLoopBehavior::Default
                             virtualPortID:DEIdentifierInvalid];
}

- (DEPatchEditorData *)_ed:(DEPatchEditorDataLibraryInfo *)info
{
  return [[[DEPatchEditorDataBuilder new] withLibraryInfo:info] build];
}

- (void)testObserver_ReceivesNotifications
{
  DEPatchEditorDataLibraryInfo *i = [[[DEPatchEditorDataLibraryInfoBuilder new] withAbout:@"a"] build];
  [self _setup:[self _ed:i] ins:@[] outs:@[]];
  [_ctrl mutateByUpdatingDocumentation:@"b"];
  XCTAssertGreaterThan(_obs.mutCount, 0u);
}

- (void)testRemoveObserver_NoNotifications
{
  DEPatchEditorDataLibraryInfo *i = [[[DEPatchEditorDataLibraryInfoBuilder new] withAbout:@"a"] build];
  [self _setup:[self _ed:i] ins:@[] outs:@[]];
  [_ctrl removeObserver:_obs];
  [_ctrl mutateByUpdatingDocumentation:@"b"];
  XCTAssertEqual(_obs.mutCount, 0u);
}

- (void)testDocumentation_WhenSame_NoNotify
{
  DEPatchEditorDataLibraryInfo *i =
    [[[[DEPatchEditorDataLibraryInfoBuilder new] withAbout:@"x"] withUseNewDocumentation:NO] build];
  [self _setup:[self _ed:i] ins:@[] outs:@[]];
  [_ctrl mutateByUpdatingDocumentation:@"x"];
  XCTAssertEqual(_obs.mutCount, 0u);
}

- (void)testName_WhenSame_Bails
{
  [self _setup:[self _ed:[[DEPatchEditorDataLibraryInfoBuilder new] build]] ins:@[] outs:@[]];
  [_ctrl mutateByUpdatingName:@"Comp"];
  XCTAssertEqual(_obs.mutCount, 0u);
}

- (void)testName_WhenDifferent_Notifies
{
  [self _setup:[self _ed:[[DEPatchEditorDataLibraryInfoBuilder new] build]] ins:@[] outs:@[]];
  OCMStub([_mockMC composition]).andReturn(nil);
  [_ctrl mutateByUpdatingName:@"New"];
  XCTAssertGreaterThan(_obs.mutCount, 0u);
}

- (void)testLongFormDocumentation_Notifies
{
  DEPatchEditorDataLibraryInfo *i = [[[DEPatchEditorDataLibraryInfoBuilder new] withAbout:@"a"] build];
  [self _setup:[self _ed:i] ins:@[] outs:@[]];
  [_ctrl mutateByUpdatingLongFormDocumentation:@"d"];
  XCTAssertGreaterThan(_obs.mutCount, 0u);
  XCTAssertGreaterThan(_obs.reloadCount, 0u);
}

- (void)testPlatform_Notifies
{
  DEPatchEditorDataLibraryInfo *i = [[[DEPatchEditorDataLibraryInfoBuilder new] withAbout:@"a"] build];
  [self _setup:[self _ed:i] ins:@[] outs:@[]];
  [_ctrl mutateByUpdatingPlatform:@"iOS"];
  XCTAssertGreaterThan(_obs.mutCount, 0u);
}

- (void)testCategory_Notifies
{
  DEPatchEditorDataLibraryInfo *i = [[[DEPatchEditorDataLibraryInfoBuilder new] withAbout:@"a"] build];
  [self _setup:[self _ed:i] ins:@[] outs:@[]];
  [_ctrl mutateByUpdatingLibraryCategory:@"Anim"];
  XCTAssertGreaterThan(_obs.mutCount, 0u);
}

- (void)testUseNewDocumentation_Notifies
{
  DEPatchEditorDataLibraryInfo *i = [[[DEPatchEditorDataLibraryInfoBuilder new] withAbout:@"a"] build];
  [self _setup:[self _ed:i] ins:@[] outs:@[]];
  [_ctrl mutateByUsingNewDocumentation];
  XCTAssertGreaterThan(_obs.mutCount, 0u);
}

- (void)testDisablePreviewImages_Notifies
{
  DEPatchEditorDataLibraryInfo *i = [[[DEPatchEditorDataLibraryInfoBuilder new] withAbout:@"a"] build];
  [self _setup:[self _ed:i] ins:@[] outs:@[]];
  [_ctrl mutateByUpdatingDisableGeneratedPreviewImages:YES];
  XCTAssertGreaterThan(_obs.mutCount, 0u);
}

- (void)testDarkWash_Notifies
{
  DEPatchEditorDataLibraryInfo *i = [[[DEPatchEditorDataLibraryInfoBuilder new] withAbout:@"a"] build];
  [self _setup:[self _ed:i] ins:@[] outs:@[]];
  [_ctrl mutateByUpdatingPreviewImagesDarkWash:YES];
  XCTAssertGreaterThan(_obs.mutCount, 0u);
}

- (void)testDeletePort_NotifiesAndReloads
{
  DEPortModel *p = [self _port:@"In" id:100];
  DEPatchEditorDataLibraryInfo *i = [[[DEPatchEditorDataLibraryInfoBuilder new] withAbout:@"a"] build];
  [self _setup:[self _ed:i] ins:@[ p ] outs:@[]];
  [_ctrl mutateByDeletingPort:p];
  XCTAssertGreaterThan(_obs.mutCount, 0u);
  XCTAssertGreaterThan(_obs.reloadCount, 0u);
}

- (void)testPortName_NotifiesAndReloads
{
  DEPortModel *p = [self _port:@"Old" id:200];
  DEPatchEditorDataLibraryInfo *i = [[[DEPatchEditorDataLibraryInfoBuilder new] withAbout:@"a"] build];
  [self _setup:[self _ed:i] ins:@[ p ] outs:@[]];
  [_ctrl mutatePort:p byUpdatingName:@"New"];
  XCTAssertGreaterThan(_obs.mutCount, 0u);
  XCTAssertGreaterThan(_obs.reloadCount, 0u);
}

- (void)testPortDocumentation_Notifies
{
  DEPortModel *p = [self _port:@"P" id:300];
  DEPatchEditorDataLibraryInfo *i = [[[DEPatchEditorDataLibraryInfoBuilder new] withAbout:@"a"] build];
  [self _setup:[self _ed:i] ins:@[ p ] outs:@[]];
  [_ctrl mutatePort:p byUpdatingDocumentation:@"doc"];
  XCTAssertGreaterThan(_obs.mutCount, 0u);
}

- (void)testPortCategory_WithNotify
{
  DEPortModel *p = [self _port:@"P" id:400];
  DEPatchEditorDataLibraryInfo *i = [[[DEPatchEditorDataLibraryInfoBuilder new] withAbout:@"a"] build];
  [self _setup:[self _ed:i] ins:@[ p ] outs:@[]];
  [_ctrl mutatePorts:@[ p ] byUpdatingCategory:@"Lay" notify:YES];
  XCTAssertGreaterThan(_obs.catCount, 0u);
  XCTAssertEqualObjects(_obs.lastCat, @"Lay");
}

- (void)testPortCategory_WithoutNotify
{
  DEPortModel *p = [self _port:@"P" id:401];
  DEPatchEditorDataLibraryInfo *i = [[[DEPatchEditorDataLibraryInfoBuilder new] withAbout:@"a"] build];
  [self _setup:[self _ed:i] ins:@[ p ] outs:@[]];
  [_ctrl mutatePorts:@[ p ] byUpdatingCategory:@"Lay" notify:NO];
  XCTAssertEqual(_obs.catCount, 0u);
  XCTAssertEqual(_obs.reloadCount, 0u);
}

- (void)testAliases_Notifies
{
  DEPatchEditorDataLibraryInfo *i = [[[DEPatchEditorDataLibraryInfoBuilder new] withAbout:@"a"] build];
  [self _setup:[self _ed:i] ins:@[] outs:@[]];
  [_ctrl mutateByUpdatingAliases:@[ @"A" ]];
  XCTAssertGreaterThan(_obs.mutCount, 0u);
}

- (void)testAddExample_Notifies
{
  DEPatchEditorDataLibraryInfo *i = [[[DEPatchEditorDataLibraryInfoBuilder new] withAbout:@"a"] build];
  [self _setup:[self _ed:i] ins:@[] outs:@[]];
  [_ctrl mutateByAddingExample];
  XCTAssertGreaterThan(_obs.exCount, 0u);
}

- (void)testDeleteExample_NotifiesAndReloads
{
  DEPatchEditorDataLibraryInfoExample *ex = [[DEPatchEditorDataLibraryInfoExample alloc] initWithIdentifier:42
                                                                                                       name:@"E"
                                                                                                    heading:@""
                                                                                                      image:nil
                                                                                                       file:@""
                                                                                                      video:nil
                                                                                                     poster:nil
                                                                                                   cssCover:NO];
  DEPatchEditorDataLibraryInfo *i =
    [[[[DEPatchEditorDataLibraryInfoBuilder new] withAbout:@"a"] withEmbeddedExamples:@[ ex ]] build];
  [self _setup:[self _ed:i] ins:@[] outs:@[]];
  [_ctrl mutateByDeletingExample:ex];
  XCTAssertGreaterThan(_obs.mutCount, 0u);
  XCTAssertGreaterThan(_obs.reloadCount, 0u);
}

- (void)testSetExampleForEditing_EnablesExampleMutation
{
  DEPatchEditorDataLibraryInfoExample *ex = [[DEPatchEditorDataLibraryInfoExample alloc] initWithIdentifier:99
                                                                                                       name:@"X"
                                                                                                    heading:@""
                                                                                                      image:nil
                                                                                                       file:@""
                                                                                                      video:nil
                                                                                                     poster:nil
                                                                                                   cssCover:NO];
  DEPatchEditorDataLibraryInfo *i =
    [[[[DEPatchEditorDataLibraryInfoBuilder new] withAbout:@"a"] withEmbeddedExamples:@[ ex ]] build];
  [self _setup:[self _ed:i] ins:@[] outs:@[]];
  [_ctrl setExampleForEditing:ex];
  [_ctrl mutateExampleByUpdatingHeading:@"H"];
  XCTAssertGreaterThan(_obs.mutCount, 0u, @"Should be able to mutate after setting example context");
}

- (void)testMutateExampleName_Notifies
{
  DEPatchEditorDataLibraryInfoExample *ex = [[DEPatchEditorDataLibraryInfoExample alloc] initWithIdentifier:50
                                                                                                       name:@"O"
                                                                                                    heading:@"h"
                                                                                                      image:nil
                                                                                                       file:@""
                                                                                                      video:nil
                                                                                                     poster:nil
                                                                                                   cssCover:NO];
  DEPatchEditorDataLibraryInfo *i =
    [[[[DEPatchEditorDataLibraryInfoBuilder new] withAbout:@"a"] withEmbeddedExamples:@[ ex ]] build];
  [self _setup:[self _ed:i] ins:@[] outs:@[]];
  [_ctrl setExampleForEditing:ex];
  [_ctrl mutateExampleByUpdatingName:@"R"];
  XCTAssertGreaterThan(_obs.mutCount, 0u);
}

- (void)testMoveExample_Notifies
{
  DEPatchEditorDataLibraryInfoExample *e1 = [[DEPatchEditorDataLibraryInfoExample alloc] initWithIdentifier:60
                                                                                                       name:@"A"
                                                                                                    heading:@""
                                                                                                      image:nil
                                                                                                       file:@""
                                                                                                      video:nil
                                                                                                     poster:nil
                                                                                                   cssCover:NO];
  DEPatchEditorDataLibraryInfoExample *e2 = [[DEPatchEditorDataLibraryInfoExample alloc] initWithIdentifier:61
                                                                                                       name:@"B"
                                                                                                    heading:@""
                                                                                                      image:nil
                                                                                                       file:@""
                                                                                                      video:nil
                                                                                                     poster:nil
                                                                                                   cssCover:NO];
  DEPatchEditorDataLibraryInfo *i =
    [[[[DEPatchEditorDataLibraryInfoBuilder new] withAbout:@"a"] withEmbeddedExamples:@[ e1, e2 ]] build];
  [self _setup:[self _ed:i] ins:@[] outs:@[]];
  [_ctrl mutateByMovingExampleFrom:0 to:1];
  XCTAssertGreaterThan(_obs.mutCount, 0u);
}

- (void)testMoveInputs_Notifies
{
  DEPortModel *p1 = [self _port:@"A" id:500];
  DEPortModel *p2 = [self _port:@"B" id:501];
  [self _setup:[self _ed:[[DEPatchEditorDataLibraryInfoBuilder new] build]] ins:@[ p1, p2 ] outs:@[]];
  [_ctrl mutateByMovingInputsFrom:[NSIndexSet indexSetWithIndex:0] to:1];
  XCTAssertGreaterThan(_obs.mutCount, 0u);
}

- (void)testOrderByCategories_AlreadyOrdered_ReturnsFalse
{
  DEPortModel *pA = [self _port:@"A" id:700 cat:@"Alpha"];
  DEPortModel *pB = [self _port:@"B" id:701 cat:@"Beta"];
  [self _setup:[self _ed:[[DEPatchEditorDataLibraryInfoBuilder new] build]] ins:@[ pA, pB ] outs:@[]];
  BOOL r = [_ctrl mutatePortsByOrderingPortsByCategories:@[ @"Alpha", @"Beta" ] isInput:YES];
  XCTAssertFalse(r);
}

- (void)testOrderByCategories_OutOfOrder_ReturnsTrue
{
  DEPortModel *pB = [self _port:@"B" id:711 cat:@"Beta"];
  DEPortModel *pA = [self _port:@"A" id:710 cat:@"Alpha"];
  [self _setup:[self _ed:[[DEPatchEditorDataLibraryInfoBuilder new] build]] ins:@[ pB, pA ] outs:@[]];
  BOOL r = [_ctrl mutatePortsByOrderingPortsByCategories:@[ @"Alpha", @"Beta" ] isInput:YES];
  XCTAssertTrue(r);
  XCTAssertGreaterThan(_obs.mutCount, 0u);
}

- (void)testSemaphore_Notifies
{
  DEPatchEditorDataLibraryInfo *i = [[[DEPatchEditorDataLibraryInfoBuilder new] withAbout:@"a"] build];
  [self _setup:[self _ed:i] ins:@[] outs:@[]];
  [_ctrl mutateByUpdatingExampleImagesSemaphore:@"k"];
  XCTAssertGreaterThan(_obs.mutCount, 0u);
}

@end
