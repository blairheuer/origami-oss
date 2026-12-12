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

#import <DEReportObjC/DEReportObjC.h>
#import <EditorLib/DEPatchLibrary.h>
#import <EditorLib/DEPatchLibraryInfo.h>
#import <EditorLib/DEPatchLibraryMain.h>
#import <EditorLib/DEPatchModel+MutationsWithLibrary.h>
#import <EditorLib/DEPatchSuggestionsBuilder.h>
#import <EditorLib/DEPatchSuggestionsBuilder+Private.h>
#import <EditorLib/DEPatchSuggestionsDataProvider+Tests.h>
#import <EditorTestInfra/DEPatchLibrary+TestUtils.h>
#import <EditorTestInfra/DTUtils.h>
#import <EngineTypeAdapter/objc_interop.h>
#import <Model/DECommonPatches.h>
#import <Model/DETypeInfo.h>
#import <PatchPickerCore/DEPatchSuggestionModel.h>
#import <DiamondPreferences/DEPreferences.h>
#import <Utils/NSArray+DAdditions.h>
#import <diamond/foundation/builtin_to_prototype.h>

using namespace diamond::engine;

@interface DEPatchSuggestionsBuilderTests : XCTestCase

@end

@implementation DEPatchSuggestionsBuilderTests {
  DEPatchSuggestionsBuilder *_suggestionsBuilder;
  DEPatchLibrary *_library;
}

- (void)setUp
{
  [super setUp];

  _suggestionsBuilder = [self initializeSuggestionsBuilder];
  _library = [DEPatchLibrary loadTestPatchLibrary];
}

- (void)testSuggestionsBuilder_ReturnsNonDefaultPatches
{
  DEPatchInstance *instance = [self _getPatchInstanceFromBuiltin:Builtin::RANDOM];

  NSArray<DEPatchSuggestionModel *> *suggestedPatches = [_suggestionsBuilder suggestionsFromSelectedPatch:instance
                                                                                        selectedInputPort:nil
                                                                                       selectedOutputPort:nil
                                                                                         withSearchFilter:@""
                                                                                             usingLibrary:_library];

  XCTAssert(suggestedPatches.count > 0);

  BOOL arraysAreEqual =
    [self _arraysAreEqualWithLeftSide:suggestedPatches
                         andRightSide:[_suggestionsBuilder loadDefaultPatchSuggestionsUsingLibrary:_library]];
  XCTAssertFalse(arraysAreEqual);
}

- (void)testSuggestionsBuilder_ReturnsNonDefaultPatches_ForSelectedPatchWithVariantType
{
  DEPatchInstance *instance = [self _getPatchInstanceFromBuiltin:Builtin::LOOP_BUILDER];
  instance = [instance modelByChangingVariantType:DEValueType::IMAGE
                                          subtype:DEValueSubtype { } // generic
                                usingPatchLibrary:_library];
  XCTAssertNotNil(instance);

  NSArray<DEPatchSuggestionModel *> *suggestedPatches = [_suggestionsBuilder suggestionsFromSelectedPatch:instance
                                                                                        selectedInputPort:nil
                                                                                       selectedOutputPort:nil
                                                                                         withSearchFilter:@""
                                                                                             usingLibrary:_library];

  XCTAssertTrue(suggestedPatches.count > 0);
  BOOL arraysAreEqual =
    [self _arraysAreEqualWithLeftSide:suggestedPatches
                         andRightSide:[_suggestionsBuilder loadDefaultPatchSuggestionsUsingLibrary:_library]];
  XCTAssertFalse(arraysAreEqual);
}

- (void)testSuggestionsBuilder_ReturnsNonDefaultPatches_WithSelectedInputPort
{
  DEPatchInstance *instance = [self _getPatchInstanceFromBuiltin:Builtin::NETWORK_REQUEST];

  DEIdentifier networkRequestURLPortIdentifier = 1001;
  DEPortModel *urlInputPort = [instance findInputPortWithTag:networkRequestURLPortIdentifier];
  XCTAssertNotNil(urlInputPort);

  NSArray<DEPatchSuggestionModel *> *suggestedPatches = [_suggestionsBuilder suggestionsFromSelectedPatch:instance
                                                                                        selectedInputPort:urlInputPort
                                                                                       selectedOutputPort:nil
                                                                                         withSearchFilter:@""
                                                                                             usingLibrary:_library];

  XCTAssertTrue(suggestedPatches.count > 0);
  BOOL arraysAreEqual =
    [self _arraysAreEqualWithLeftSide:suggestedPatches
                         andRightSide:[_suggestionsBuilder loadDefaultPatchSuggestionsUsingLibrary:_library]];
  XCTAssertFalse(arraysAreEqual);
}

- (void)testSuggestionsBuilder_ReturnsNonDefaultPatches_WithSelectedOutputPort
{
  DEPatchInstance *instance = [self _getPatchInstanceFromBuiltin:Builtin::INTERACTION];

  DEPortModel *downOutputPort = [instance findOutputPortWithTag:DEInteractionPortTagDown];

  NSArray<DEPatchSuggestionModel *> *suggestedPatches = [_suggestionsBuilder suggestionsFromSelectedPatch:instance
                                                                                        selectedInputPort:nil
                                                                                       selectedOutputPort:downOutputPort
                                                                                         withSearchFilter:@""
                                                                                             usingLibrary:_library];

  XCTAssertTrue(suggestedPatches.count > 0);
  BOOL arraysAreEqual =
    [self _arraysAreEqualWithLeftSide:suggestedPatches
                         andRightSide:[_suggestionsBuilder loadDefaultPatchSuggestionsUsingLibrary:_library]];
  XCTAssertFalse(arraysAreEqual);
}

- (void)testSuggestionsBuilder_ReturnsNonDefaultPatches_WithSearchFilter
{
  DEPatchInstance *instance = [self _getPatchInstanceFromBuiltin:Builtin::OPTION_PICKER];
  instance = [instance modelByChangingVariantType:DEValueType::FLOAT
                                          subtype:DEValueSubtype { } // generic
                                usingPatchLibrary:_library];

  // Should return part of the prototype "option picker" and "loop builder"
  // This is because the search considers the prototype and name.
  // The expected results both pass this criteria
  NSString *searchFilter = @"op p";
  NSArray<DEPatchSuggestionModel *> *suggestedPatches = [_suggestionsBuilder suggestionsFromSelectedPatch:instance
                                                                                        selectedInputPort:nil
                                                                                       selectedOutputPort:nil
                                                                                         withSearchFilter:searchFilter
                                                                                             usingLibrary:_library];

  XCTAssertTrue(suggestedPatches.count > 0);

  NSArray<DEPatchSuggestionModel *> *expectedPatches =
    [self _mapPatchMainsToSuggestions:[@[ DEPatchPrototypeOptionPicker, DEPatchPrototypeSpringAnimation ]
                                        map:^DEPatchLibraryMain *_Nullable(NSString *_Nonnull obj) {
                                          return [_library defaultMainForPrototype:obj];
                                        }]];

  BOOL arraysAreEqual = [self _arraysAreEqualWithLeftSide:suggestedPatches andRightSide:expectedPatches];
  XCTAssertTrue(arraysAreEqual);
}

- (void)testSuggestionsBuilder_ReturnsDefaultPatches
{
  NSArray<DEPatchSuggestionModel *> *suggestedPatches = [_suggestionsBuilder suggestionsFromSelectedPatch:nil
                                                                                        selectedInputPort:nil
                                                                                       selectedOutputPort:nil
                                                                                         withSearchFilter:@""
                                                                                             usingLibrary:_library];

  BOOL arraysAreEqual =
    [self _arraysAreEqualWithLeftSide:suggestedPatches
                         andRightSide:[_suggestionsBuilder loadDefaultPatchSuggestionsUsingLibrary:_library]];
  XCTAssertTrue(arraysAreEqual);
}

- (void)testSuggestionsBuilder_ReturnsDefaultPatches_WithUnknownSelectedPrototype
{
  NSString *prototype = @"some prototype that is not real, which will return a nil DEPatchInstance";

  DEPatchInstance *instance = [_library defaultNewInstanceForPrototype:prototype].instance;

  NSArray<DEPatchSuggestionModel *> *suggestedPatches = [_suggestionsBuilder suggestionsFromSelectedPatch:instance
                                                                                        selectedInputPort:nil
                                                                                       selectedOutputPort:nil
                                                                                         withSearchFilter:@""
                                                                                             usingLibrary:_library];

  BOOL arraysAreEqual =
    [self _arraysAreEqualWithLeftSide:suggestedPatches
                         andRightSide:[_suggestionsBuilder loadDefaultPatchSuggestionsUsingLibrary:_library]];
  XCTAssertTrue(arraysAreEqual);
}

- (void)testSuggestionsBuilder_ReturnsBestSuggestedOutputPortOnPatch
{
  DEPatchInstance *currentlySelectedInstance = [self _getPatchInstanceFromBuiltin:Builtin::INDEX_OF];
  using diamond::engine::Builtin;
  NSString *inputPatchPrototype = diamond::toNSString(builtinToPrototype(Builtin::NOT));

  // Now, do the reverse: select the Contains output port on the Index_Of patch,
  // and see if the suggested patch is Logic.Not
  DEPatchLibraryMain *logicNotPatch = [_library defaultMainForPrototype:inputPatchPrototype];

  // We need a test/fake suggestion here as the input is expecting an instance
  DEPatchSuggestionModel *const suggestion = [[DEPatchSuggestionModel alloc] initWithIdentifier:DEIdentifierCreate()
                                                                                 suggestedPatch:logicNotPatch
                                                                                suggestionTitle:@"Test"
                                                                             suggestionSubtitle:@"Test"
                                                                                        context:nil];
  auto *tagsOfBestConnectionPorts = [_suggestionsBuilder suggestPortTagsForOutputPatch:currentlySelectedInstance
                                                                 connectedToInputPatch:logicNotPatch
                                                                            suggestion:suggestion];
  XCTAssertNotNil(tagsOfBestConnectionPorts);

  DEIdentifier tagOfOutputPort = [tagsOfBestConnectionPorts.first longLongValue];
  DEPortModel *outputPortToConnectTo = [currentlySelectedInstance findOutputPortWithTag:tagOfOutputPort];
  XCTAssertNotNil(outputPortToConnectTo);

  const NSUInteger tagForTheContainsOutputPort = 10;
  XCTAssertTrue(outputPortToConnectTo.tag == tagForTheContainsOutputPort);
  XCTAssertTrue(outputPortToConnectTo.typeInfo.type == DEValueType::BOOLEAN);

  NSArray<DEPatchSuggestionModel *> *suggestedPatches =
    [_suggestionsBuilder suggestionsFromSelectedPatch:currentlySelectedInstance
                                    selectedInputPort:nil
                                   selectedOutputPort:outputPortToConnectTo
                                     withSearchFilter:@""
                                         usingLibrary:_library];
  BOOL arraysAreEqual = [self _arraysAreEqualWithLeftSide:suggestedPatches
                                             andRightSide:[self _mapPatchMainsToSuggestions:@[ logicNotPatch ]]];
  XCTAssertTrue(arraysAreEqual);
}

- (void)testSuggestionsBuilder_ReturnsNoSuggestions_WhenPortSelected
{
  DEPatchInstance *instance = [self _getPatchInstanceFromBuiltin:Builtin::INTERACTION];

  DEPortModel *layerPort = [instance findInputPortWithTag:DEInteractionPortTagLayerId];
  XCTAssertNotNil(layerPort);

  NSArray<DEPatchSuggestionModel *> *suggestedPatches = [_suggestionsBuilder suggestionsFromSelectedPatch:instance
                                                                                        selectedInputPort:layerPort
                                                                                       selectedOutputPort:nil
                                                                                         withSearchFilter:@""
                                                                                             usingLibrary:_library];

  XCTAssertTrue(suggestedPatches.count == 0);
}

- (void)testSuggestionsBuilder_ReturnsInBetweenSuggestions_WhenTwoPatchesAreConnected
{
  DEPatchInstance *outputPatchInstance = [self _getPatchInstanceFromBuiltin:Builtin::INTERACTION];
  DEPatchInstance *inputPatchInstance = [self _getPatchInstanceFromBuiltin:Builtin::OPTION_PICKER];

  DEPortModel *outputPort = [outputPatchInstance findOutputPortWithTag:DEInteractionPortTagDown];
  const NSUInteger tagForOptionNumberOne = 0;
  DEPortModel *inputPort = [inputPatchInstance findInputPortWithTag:tagForOptionNumberOne];

  XCTAssertNotNil(outputPort);
  XCTAssertNotNil(inputPort);

  auto *pairOfConnectedPatches = [DPair newWithFirst:outputPatchInstance second:inputPatchInstance];
  auto *pairOfConnectedPorts = [DPair newWithFirst:outputPort second:inputPort];

  NSArray<DEPatchSuggestionModel *> *suggestedPatches =
    [_suggestionsBuilder suggestionsBetweenConnectedPatches:pairOfConnectedPatches
                                          andConnectedPorts:pairOfConnectedPorts
                                           withSearchFilter:@""
                                               usingLibrary:_library];

  XCTAssertTrue(suggestedPatches.count > 0);
  BOOL arraysAreEqual =
    [self _arraysAreEqualWithLeftSide:suggestedPatches
                         andRightSide:[_suggestionsBuilder loadDefaultPatchSuggestionsUsingLibrary:_library]];
  XCTAssertFalse(arraysAreEqual);
}

#pragma mark Utility

- (BOOL)_arraysAreEqualWithLeftSide:(NSArray<DEPatchSuggestionModel *> *)leftSide
                       andRightSide:(NSArray<DEPatchSuggestionModel *> *)rightSide
{
  NSArray<NSString *> *leftSidePrototypes = [leftSide map:^id _Nullable(DEPatchSuggestionModel *_Nonnull obj) {
    return obj.suggestedPatch.main.prototype;
  }];

  NSArray<NSString *> *rightSidePrototypes = [rightSide map:^id _Nullable(DEPatchSuggestionModel *_Nonnull obj) {
    return obj.suggestedPatch.main.prototype;
  }];

  // Comparing the DEPatchLibraryMain object itself can return false negatives
  // because the various float values within the object can be imprecise
  // when making comparisons
  // For example: a float value of 12.6 might be interpreted as 12.6000001
  // on left side of the comparison, and 12.60000002 on the right side
  // So, just testing the prototype should be enough since they're guaranteed to be unique

  return [leftSidePrototypes isEqualToArray:rightSidePrototypes];
}

- (nullable DEPatchInstance *)_getPatchInstanceFromBuiltin:(diamond::engine::Builtin)builtin
{
  using diamond::engine::Builtin;
  NSString *prototype = diamond::toNSString(builtinToPrototype(builtin));

  DEPatchInstance *instance = [_library defaultNewInstanceForPrototype:prototype].instance;
  XCTAssertNotNil(instance);

  return instance;
}

// We switched from our suggestion providers returning mains to a new model, but a lot of our tests
// build up mains to validate. This helps us map them to test models so we can compare
- (NSArray<DEPatchSuggestionModel *> *)_mapPatchMainsToSuggestions:(NSArray<DEPatchLibraryMain *> *)mains
{
  return [mains map:^id _Nullable(DEPatchLibraryMain *_Nonnull obj) {
    return [[DEPatchSuggestionModel alloc] initWithIdentifier:DEIdentifierCreate()
                                               suggestedPatch:obj
                                              suggestionTitle:obj.main.name
                                           suggestionSubtitle:@"testing"
                                                      context:nil];
  }];
}

#pragma mark Database setup

- (DEPatchSuggestionsBuilder *)initializeSuggestionsBuilder
{
  NSArray<NSString *> *fromPatchPrototypes = @[
    @"builtin.multiplexer",
    @"builtin.multiplexer",
    @"builtin.multiplexer",
    @"builtin.multiplexer",
    @"builtin.multiplexer",
    @"builtin.bouncy",
    @"builtin.classicAnimation",
    @"builtin.bouncy",
    @"builtin.sample",
    @"builtin.sample",
    @"builtin.delay",
    @"builtin.delay",
    @"builtin.sample",
    @"builtin.delay",
    @"builtin.classicAnimation",
    @"builtin.delay",
    @"builtin.delay",
    @"builtin.loop.selectReorder",
    @"builtin.pulseOnChange",
    @"builtin.delay",
    @"builtin.pulseOnChange",
    @"builtin.delay",
    @"builtin.delay",
    @"builtin.loop.select",
    @"builtin.pulseOnChange",
    @"builtin.random",
    @"builtin.random",
    @"builtin.random",
    @"builtin.random",
    @"builtin.random",
    @"builtin.random",
    @"builtin.random",
    @"builtin.random",
    @"builtin.random",
    @"builtin.loop.builder",
    @"builtin.loop.builder",
    @"builtin.loop.builder",
    @"builtin.loop.builder",
    @"builtin.loop.builder",
    @"builtin.loop.builder",
    @"builtin.loop.builder",
    @"builtin.loop.builder",
    @"builtin.loop.builder",
    @"builtin.loop.builder",
    @"builtin.loop.builder",
    @"builtin.network.request",
    @"builtin.network.request",
    @"builtin.network.request",
    @"builtin.loop.select",
    @"builtin.math.add",
    @"builtin.multiplexer",
    @"builtin.pulseOnChange",
    @"builtin.pulseOnStart",
    @"builtin.pulse",
    @"builtin.sample",
    @"builtin.structure.array.builder",
    @"builtin.structure.object",
    @"builtin.structure.path",
    @"builtin.layer.interaction",
    @"builtin.layer.interaction",
    @"builtin.layer.interaction",
    @"builtin.layer.interaction",
    @"builtin.layer.interaction",
    @"builtin.layer.interaction",
    @"builtin.multiplexer",
    @"builtin.multiplexer",
    @"builtin.loop.builder",
    @"builtin.loop.builder",
    @"builtin.loop.builder",
    @"builtin.structure.array.indexof",
    @"builtin.structure.array.indexof",
    @"builtin.structure.array.indexof",
    @"builtin.layer.interaction",
    @"builtin.layer.interaction",
    @"builtin.transition"
  ];
  NSArray<NSNumber *> *fromPatchBuiltins = @[
    @4000,  @4000,  @4000,  @4000,  @4000,  @4004,  @4014,  @4004,  @4006,  @4006,  @4009,  @4009,  @4006,
    @4009,  @4014,  @4009,  @4009,  @10010, @4023,  @4009,  @4023,  @4009,  @4009,  @10005, @4023,  @4017,
    @4017,  @4017,  @4017,  @4017,  @4017,  @4017,  @4017,  @4017,  @10008, @10008, @10008, @10008, @10008,
    @10008, @10008, @10008, @10008, @10008, @10008, @11000, @11000, @11000, @10005, @1000,  @4000,  @4023,
    @4021,  @4005,  @4006,  @9007,  @9010,  @9012,  @7500,  @7500,  @7500,  @7500,  @7500,  @7500,  @4000,
    @4000,  @10008, @10008, @10008, @9013,  @9013,  @9013,  @7500,  @7500,  @1007
  ];
  NSArray<NSNumber *> *fromPatchTypes = @[
    @0, @0,  @0, @0, @0,  @0, @0, @0, @0, @0, @5, @6, @0, @0, @3, @0, @0, @5, @0, @0, @13, @0,  @5, @0,  @0,
    @0, @0,  @0, @0, @0,  @0, @0, @0, @0, @0, @0, @0, @0, @0, @0, @7, @7, @7, @7, @0, @13, @13, @7, @13, @0,
    @0, @11, @0, @0, @11, @0, @0, @0, @0, @0, @0, @0, @0, @0, @0, @0, @7, @7, @7, @0, @0,  @0,  @0, @0,  @0,
  ];
  NSArray<NSNumber *> *fromPatchSubtypes = @[
    @0, @0, @0, @0, @0, @0, @4, @6, @0, @4, @0, @1, @0, @0, @0, @0, @0, @0, @0, @0, @0, @0, @0, @0, @0,
    @0, @0, @0, @0, @0, @0, @0, @0, @0, @0, @0, @0, @0, @0, @0, @0, @0, @0, @0, @0, @0, @0, @0, @0, @0,
    @0, @0, @0, @0, @0, @0, @0, @0, @0, @0, @0, @0, @0, @0, @0, @0, @0, @0, @0, @0, @0, @0, @0, @0, @0
  ];
  NSArray<NSNumber *> *outputPortTypes = @[
    @0,  @3, @0, @1, @0,  @0,  @0,  @0,  @0, @0, @5, @6, @0, @0, @3, @0, @0, @5, @5,  @0, @5,  @0, @5, @0,  @5,
    @0,  @0, @0, @0, @0,  @0,  @0,  @0,  @0, @7, @0, @1, @7, @0, @5, @5, @5, @6, @11, @5, @13, @5, @5, @13, @11,
    @11, @5, @5, @5, @11, @13, @13, @13, @5, @5, @5, @5, @5, @5, @0, @1, @1, @7, @21, @5, @6,  @5, @5, @5,  @0
  ];
  NSArray<NSNumber *> *outputPortSubTypes = @[
    @0, @6, @0, @0, @0, @0, @6, @0, @0, @4, @6, @0, @0, @0, @1, @0, @0, @0, @1, @0, @0, @0, @0, @0, @0,
    @0, @0, @0, @0, @0, @6, @1, @0, @0, @0, @0, @0, @0, @0, @0, @0, @0, @0, @0, @0, @0, @0, @0, @1, @1,
    @0, @1, @0, @0, @0, @0, @0, @0, @0, @0, @0, @6, @0, @1, @0, @0, @0, @0, @0, @0, @0, @0, @1, @0, @6
  ];

  NSArray<NSNumber *> *outputPortTags = @[
    @2,    @2,    @2,    @2,    @2,   @100, @10,  @100, @100,  @100, @100, @100, @100,  @100,  @10,
    @100,  @100,  @1000, @100,  @100, @100, @100, @100, @1000, @100, @10,  @10,  @10,   @10,   @10,
    @10,   @10,   @10,   @10,   @101, @101, @101, @101, @101,  @101, @101, @101, @100,  @101,  @101,
    @1012, @1011, @1011, @1000, @1,   @2,   @100, @100, @201,  @100, @10,  @100, @10,   @1000, @1001,
    @1001, @1000, @1001, @1000, @2,   @2,   @101, @101, @101,  @10,  @11,  @10,  @1001, @1001, @1
  ];

  NSArray<NSString *> *toPatchPrototypes = @[
    @"builtin.multiplexer",
    @"builtin.layer.binding",
    @"builtin.wirelessBroadcaster",
    @"builtin.transition",
    @"builtin.math.add",
    @"builtin.transition",
    @"builtin.transition",
    @"builtin.layer.binding",
    @"builtin.math.add",
    @"builtin.math.sub",
    @"builtin.layer.binding",
    @"builtin.logic.or",
    @"builtin.math.div",
    @"builtin.switch",
    @"builtin.layer.binding",
    @"builtin.wirelessBroadcaster",
    @"builtin.delay",
    @"builtin.layer.binding",
    @"builtin.logic.or",
    @"builtin.transition",
    @"builtin.logic.and",
    @"builtin.multiplexer",
    @"builtin.indexSwitch",
    @"builtin.math.add",
    @"builtin.switch",
    @"builtin.classicAnimation",
    @"builtin.color.hsl",
    @"builtin.delay",
    @"builtin.layer.binding",
    @"builtin.loop.builder",
    @"builtin.loop.mutations.append",
    @"builtin.loop.selectReorder",
    @"builtin.math.add",
    @"builtin.math.mul",
    @"builtin.data.base64.encode",
    @"builtin.delay",
    @"builtin.layer.binding",
    @"builtin.layer.imageInfo",
    @"builtin.logic.and",
    @"builtin.logic.not",
    @"builtin.logic.or",
    @"builtin.loop.any",
    @"builtin.loop.count",
    @"builtin.loop.join",
    @"origami.LoopOptionSwitch",
    @"builtin.structure.path",
    @"builtin.pulse",
    @"builtin.layer.binding",
    @"builtin.network.request",
    @"builtin.network.request",
    @"builtin.network.request",
    @"builtin.network.request",
    @"builtin.network.request",
    @"builtin.network.request",
    @"builtin.network.request",
    @"builtin.network.request",
    @"builtin.network.request",
    @"builtin.network.request",
    @"builtin.progress",
    @"builtin.pulse",
    @"builtin.stopwatch",
    @"builtin.transition",
    @"origami.Drag",
    @"origami.LongPress",
    @"builtin.bouncy",
    @"builtin.multiplexer",
    @"builtin.layer.binding",
    @"builtin.wirelessBroadcaster",
    @"builtin.loop.selectReorder",
    @"builtin.logic.not",
    @"builtin.structure.array.index",
    @"builtin.logic.not",
    @"builtin.multiplexer",
    @"builtin.transition",
    @"builtin.multiplexer"
  ];

  NSArray<NSNumber *> *toPatchBuiltins = @[
    @4000,  @4001,  @4001,  @1007,  @1000,  @1007,  @1007, @4001, @1000,  @1001,  @4001,  @2000,  @1003,
    @4003,  @4001,  @4001,  @4009,  @4001,  @2000,  @1007, @2001, @4000,  @4012,  @1000,  @4003,  @4014,
    @8007,  @4009,  @4001,  @10008, @10100, @10010, @1000, @1002, @11004, @4009,  @4001,  @7105,  @2001,
    @2002,  @2000,  @10006, @10009, @10011, @0,     @9012, @4005, @4001,  @11000, @11000, @11000, @11000,
    @11000, @11000, @11000, @11000, @11000, @11000, @1008, @4005, @5014,  @1007,  @0,     @0,     @3000,
    @4000,  @4001,  @4001,  @10010, @2002,  @9002,  @2002, @4000, @1007,  @4000
  ];
  NSArray<NSNumber *> *toPatchTypes = @[
    @0,  @0, @0,  @0, @0, @0,  @0,  @0, @0, @0, @0, @0, @0, @0, @0, @0, @0, @0, @0,   @0, @0, @0, @0, @0, @0,
    @0,  @0, @0,  @0, @0, @0,  @7,  @0, @0, @7, @5, @0, @0, @0, @0, @0, @0, @0, @0,   @0, @0, @0, @0, @7, @13,
    @13, @7, @13, @7, @7, @13, @13, @7, @0, @0, @0, @0, @0, @0, @0, @0, @0, @0, @-21, @0, @0, @0, @0, @0, @0
  ];
  NSArray<NSNumber *> *toPatchSubtypes = @[
    @0, @0, @0, @0, @0, @0, @0, @0, @0, @0, @0, @0, @0, @0, @0, @0, @0, @0, @0, @0, @0, @0, @0, @0, @0,
    @0, @0, @0, @0, @0, @0, @0, @0, @0, @0, @0, @0, @0, @0, @0, @0, @0, @0, @0, @0, @0, @0, @0, @0, @0,
    @0, @0, @0, @0, @0, @0, @0, @0, @0, @0, @0, @0, @0, @0, @0, @0, @0, @0, @0, @0, @0, @0, @0, @0, @0
  ];
  NSArray<NSNumber *> *inputPortTypes = @[
    @0,  @3, @0, @1, @11, @0,  @0,  @0,  @0, @1, @5, @5, @0, @5, @3, @0, @0, @5, @5,  @0, @5,  @6, @5, @0,  @5,
    @0,  @0, @0, @0, @0,  @0,  @6,  @0,  @0, @7, @5, @2, @7, @5, @5, @5, @5, @6, @11, @5, @13, @5, @5, @11, @11,
    @11, @5, @5, @5, @11, @13, @13, @11, @0, @5, @5, @0, @5, @5, @0, @1, @2, @7, @21, @5, @6,  @5, @5, @0,  @5
  ];
  NSArray<NSNumber *> *inputPortSubtypes = @[
    @0, @6, @0, @0, @0, @6, @6, @0, @0, @4, @6, @0, @0, @1, @1, @0, @0, @0, @0, @6, @0, @0, @1, @0, @0,
    @0, @1, @0, @1, @0, @0, @0, @0, @0, @0, @0, @1, @0, @0, @0, @6, @0, @0, @0, @0, @1, @7, @0, @0, @0,
    @0, @1, @0, @0, @0, @0, @0, @0, @0, @0, @0, @0, @0, @1, @0, @0, @1, @0, @0, @0, @0, @0, @0, @6, @0
  ];
  NSArray<NSNumber *> *inputPortTags = @[
    @0,    @1, @1,   @2,   @0,   @1,  @1,   @1, @0,   @0, @1,    @0,    @0,    @10,   @1,    @1,    @1,    @1,    @0,
    @1,    @0, @1,   @0,   @0,   @10, @1,   @1, @1,   @1, @0,    @200,  @200,  @0,    @0,    @1001, @1,    @1,    @100,
    @0,    @0, @0,   @100, @100, @0,  @101, @1, @100, @1, @1001, @1001, @1001, @1002, @1002, @1002, @1001, @1003, @1004,
    @1001, @3, @100, @1,   @1,   @2,  @101, @0, @2,   @1, @1,    @100,  @0,    @2,    @0,    @0,    @1,    @0
  ];

  NSArray<NSNumber *> *counts = @[
    @34012, @24614, @9557, @2436, @1529, @3361, @2309, @1959, @1179, @1120, @1105, @1016, @998,  @907,  @810,
    @632,   @618,   @590,  @492,  @372,  @351,  @278,  @228,  @228,  @220,  @80,   @15,   @1,    @10,   @4,
    @2,     @2,     @15,   @47,   @1,    @1,    @936,  @9,    @4,    @4,    @12,   @3,    @48,   @8,    @3,
    @208,   @78,    @56,   @1,    @108,  @74,   @25,   @1,    @107,  @1,    @55,   @1,    @68,   @1,    @224,
    @13,    @835,   @3,    @212,  @1022, @2436, @936,  @285,  @223,  @243,  @2,    @243,  @8275, @3736, @16789
  ];

  auto *connections = [self _createConnectionshWithFromPatchPrototypes:fromPatchPrototypes
                                                     fromPatchBuiltins:fromPatchBuiltins
                                                        fromPatchTypes:fromPatchTypes
                                                     fromPatchSubtypes:fromPatchSubtypes
                                                       outputPortTypes:outputPortTypes
                                                    outputPortSubtypes:outputPortSubTypes
                                                        outputPortTags:outputPortTags
                                                     toPatchPrototypes:toPatchPrototypes
                                                       toPatchBuiltins:toPatchBuiltins
                                                          toPatchTypes:toPatchTypes
                                                       toPatchSubtypes:toPatchSubtypes
                                                        inputPortTypes:inputPortTypes
                                                     inputPortSubtypes:inputPortSubtypes
                                                         inputPortTags:inputPortTags
                                                                counts:counts];

  // If the there were errors while initializing, this will return nil

  auto *sqlDatabase = [self _loadInMemorySQLDatabase];
  NSString *databaseTableName = @"PatchConnectionStatsTests";
  BOOL didCreateMemoryTableSuccessfully = [self _createDatabaseTableWithName:databaseTableName
                                                               inSQLDatabase:sqlDatabase];
  XCTAssertTrue(didCreateMemoryTableSuccessfully);

  BOOL insertOperationSuccessful = [self _populateDatabaseWithConnectionRows:connections
                                                                 SQLDatabase:sqlDatabase
                                                           databaseTableName:databaseTableName];
  XCTAssertTrue(insertOperationSuccessful);

  DEPatchSuggestionsDataProvider *dataProvider =
    [[DEPatchSuggestionsDataProvider alloc] initWithSQLDatabase:sqlDatabase tableName:databaseTableName];
  XCTAssertNotNil(dataProvider);

  DEPatchSuggestionsBuilder *suggestionsBuilder = [[DEPatchSuggestionsBuilder alloc] initWithDataProvider:dataProvider];

  return suggestionsBuilder;
}

- (nullable sqlite3 *)_loadInMemorySQLDatabase
{
  sqlite3 *database = nil;

  const char *inMemoryDatabasePath = ":memory:";
  sqlite3_open(inMemoryDatabasePath, &database);
  int returnCode = sqlite3_open_v2(inMemoryDatabasePath, &database, SQLITE_OPEN_READWRITE, nullptr);

  if (returnCode != SQLITE_OK) {
    DEReportMustFix(@"Error initializing the SQL database: %s", sqlite3_errmsg(database));
    // According to docs, if sqlite3_open returns a non-OK code, the sqlite database can still be non-nil
    return nil;
  }

  return database;
}

- (BOOL)_createDatabaseTableWithName:(NSString *)tableName inSQLDatabase:(sqlite3 *)sqlDatabase
{
  NSString *createTableStatement = createDatabaseTableWithName(tableName);
  return ([self _executeSQLStatement:createTableStatement withSQLDatabase:sqlDatabase] == SQLITE_OK);
}

- (BOOL)_populateDatabaseWithConnectionRows:(NSArray<DEAnalyzedPatchSuggestionConnection *> *)connections
                                SQLDatabase:(sqlite3 *)sqlDatabase
                          databaseTableName:(NSString *)databaseTableName
{
  NSMutableString *batchInsertStatement = [NSMutableString stringWithFormat:@"BEGIN;\n"];

  for (DEAnalyzedPatchSuggestionConnection *connection in connections) {
    auto *const fromPatchPrototype = connection.fromPatchPrototype;
    const int fromPatchBuiltin = connection.fromPatchBuiltin;
    const int fromPatchType = connection.fromPatchType;
    const int fromPatchSubtype = connection.fromPatchSubtype;
    const int outputPortType = connection.outputPortType;
    const uint64_t outputPortTag = connection.outputPortTag;

    auto *const toPatchPrototype = connection.toPatchPrototype;
    const int toPatchBuiltin = connection.toPatchBuiltin;
    const int toPatchType = connection.toPatchType;
    const int toPatchSubtype = connection.toPatchSubtype;
    const int inputPortType = connection.inputPortType;
    const uint64_t inputPortTag = connection.inputPortTag;

    const int patchConnectionsCount = connection.countOfIdenticalConnections;

    [batchInsertStatement
      appendString:
        [NSString
          stringWithFormat:
            @"insert into %@ (fromPatchPrototype, fromPatchBuiltin, fromPatchType, fromPatchSubtype, outputPortType, outputPortTag, toPatchPrototype, toPatchBuiltin, toPatchType, toPatchSubtype, inputPortType, inputPortTag, count) values (\"%@\", %d, %d, %d, %d, %llu, \"%@\", %d, %d, %d, %d, %llu, %d);\n",
            databaseTableName,
            fromPatchPrototype,
            fromPatchBuiltin,
            fromPatchType,
            fromPatchSubtype,
            outputPortType,
            outputPortTag,
            toPatchPrototype,
            toPatchBuiltin,
            toPatchType,
            toPatchSubtype,
            inputPortType,
            inputPortTag,
            patchConnectionsCount]];
  }

  [batchInsertStatement appendString:@"END;"];

  return ([self _executeSQLStatement:batchInsertStatement withSQLDatabase:sqlDatabase] == SQLITE_OK);
}

- (int)_executeSQLStatement:(NSString *)sqlStatement withSQLDatabase:(sqlite3 *)sqlDatabase
{
  if (!sqlDatabase) {
    // This should be treated as a fatal error. Failing early
    DEReportMustFix(@"The SQL database has not been initialized");
    return NO;
  }

  const char *sqlStatementAsUTF8String = [sqlStatement UTF8String];

  char *errorMessage;
  int returnCode = sqlite3_exec(sqlDatabase, sqlStatementAsUTF8String, nullptr, nullptr, &errorMessage);

  if (returnCode != SQLITE_OK) {
    DEReportMustFix(@"Error executing statement with in-memory SQL database: %s", errorMessage);
  }

  return returnCode;
}

- (NSArray<DEAnalyzedPatchSuggestionConnection *> *)
  _createConnectionshWithFromPatchPrototypes:(NSArray<NSString *> *)fromPatchPrototypes
                           fromPatchBuiltins:(NSArray<NSNumber *> *)fromPatchBuiltins
                              fromPatchTypes:(NSArray<NSNumber *> *)fromPatchTypes
                           fromPatchSubtypes:(NSArray<NSNumber *> *)fromPatchSubtypes
                             outputPortTypes:(NSArray<NSNumber *> *)outputPortTypes
                          outputPortSubtypes:(NSArray<NSNumber *> *)outputPortSubtypes
                              outputPortTags:(NSArray<NSNumber *> *)outputPortTags
                           toPatchPrototypes:(NSArray<NSString *> *)toPatchPrototypes
                             toPatchBuiltins:(NSArray<NSNumber *> *)toPatchBuiltins
                                toPatchTypes:(NSArray<NSNumber *> *)toPatchTypes
                             toPatchSubtypes:(NSArray<NSNumber *> *)toPatchSubtypes
                              inputPortTypes:(NSArray<NSNumber *> *)inputPortTypes
                           inputPortSubtypes:(NSArray<NSNumber *> *)inputPortSubtypes
                               inputPortTags:(NSArray<NSNumber *> *)inputPortTags
                                      counts:(NSArray<NSNumber *> *)counts
{
  NSArray *arraySizes = [NSArray arrayWithObjects:[NSNumber numberWithInt:fromPatchPrototypes.count],
                                                  [NSNumber numberWithInt:fromPatchBuiltins.count],
                                                  [NSNumber numberWithInt:fromPatchTypes.count],
                                                  [NSNumber numberWithInt:fromPatchSubtypes.count],
                                                  [NSNumber numberWithInt:outputPortTypes.count],
                                                  [NSNumber numberWithInt:outputPortSubtypes.count],
                                                  [NSNumber numberWithInt:outputPortTags.count],
                                                  [NSNumber numberWithInt:toPatchPrototypes.count],
                                                  [NSNumber numberWithInt:toPatchBuiltins.count],
                                                  [NSNumber numberWithInt:toPatchTypes.count],
                                                  [NSNumber numberWithInt:toPatchSubtypes.count],
                                                  [NSNumber numberWithInt:inputPortTypes.count],
                                                  [NSNumber numberWithInt:inputPortSubtypes.count],
                                                  [NSNumber numberWithInt:inputPortTags.count],
                                                  [NSNumber numberWithInt:counts.count],
                                                  nil];

  // Each array must have an identical number of items in order to create each row in the mock-database
  // Otherwise, there will be an out of bounds error
  NSInteger expectedArraySize = [arraySizes[0] integerValue];

  for (NSInteger index = 0; index < arraySizes.count; index++) {
    NSInteger arraySize = [arraySizes[index] integerValue];
    if (arraySize != expectedArraySize) {
      DEReportMustFix(
        @"Array at index: %ld, has an unexpected count. This is a developer error %ld", (long)index, (long)arraySize);
    }
    XCTAssertEqual(expectedArraySize, arraySize);
  }

  NSMutableArray<DEAnalyzedPatchSuggestionConnection *> *connections = [NSMutableArray new];
  for (NSInteger index = 0; index < expectedArraySize; index++) {
    auto *fromPatchPrototype = fromPatchPrototypes[index];
    auto fromPatchBuiltin = [fromPatchBuiltins[index] integerValue];
    auto fromPatchType = [fromPatchTypes[index] integerValue];
    auto fromPatchSubtype = [fromPatchSubtypes[index] integerValue];
    auto outputPortType = [outputPortTypes[index] integerValue];
    auto outputPortSubtype = [outputPortSubtypes[index] integerValue];
    auto outputPortTag = [outputPortTags[index] integerValue];

    auto *toPatchPrototype = toPatchPrototypes[index];
    auto toPatchBuiltin = [toPatchBuiltins[index] integerValue];
    auto toPatchType = [toPatchTypes[index] integerValue];
    auto toPatchSubtype = [toPatchSubtypes[index] integerValue];
    auto inputPortType = [inputPortTypes[index] integerValue];
    auto inputPortSubtype = [inputPortSubtypes[index] integerValue];
    auto inputPortTag = [inputPortTags[index] integerValue];

    auto patchConnectionsCount = [counts[index] integerValue];

    DEAnalyzedPatchSuggestionConnection *connection =
      [[DEAnalyzedPatchSuggestionConnection alloc] initWithFromPatchPrototype:fromPatchPrototype
                                                             fromPatchBuiltin:fromPatchBuiltin
                                                                fromPatchType:fromPatchType
                                                             fromPatchSubtype:fromPatchSubtype
                                                               outputPortType:outputPortType
                                                            outputPortSubtype:outputPortSubtype
                                                                outputPortTag:outputPortTag
                                                             toPatchPrototype:toPatchPrototype
                                                               toPatchBuiltin:toPatchBuiltin
                                                                  toPatchType:toPatchType
                                                               toPatchSubtype:toPatchSubtype
                                                                inputPortType:inputPortType
                                                             inputPortSubtype:inputPortSubtype
                                                                 inputPortTag:inputPortTag
                                                  countOfIdenticalConnections:patchConnectionsCount];
    [connections addObject:connection];
  }

  return [connections copy];
}

@end
