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
#import <EditorMCP/DEMCPAgentDocs.h>
#import <EditorMCP/DEMCPDescribeTool.h>
#import <EditorTestInfra/DETestEditor.h>
#import <EditorTestInfra/DTComposition.h>
#import <Utils/DESafeAccess.h>
#import <Utils/NSArray+DAdditions.h>

using namespace diamond::engine;

NS_ASSUME_NONNULL_BEGIN

@interface DEMCPDescribeTests : XCTestCase
@end

@implementation DEMCPDescribeTests {
  DETestEditor *_testEditor;
  DEModelController *_modelController;
  DEMCPAgentDocs *_docs;
}

- (void)setUp
{
  [super setUp];
  DTComposition c = DTComposition(1000)
                      .mainComponent(DTMainComponent("Card", 5000).child(DTSplitter(Type::FLOAT, "Inner", 5100)))
                      .child(DTPatchComponentInstance("Card", 6000));

  NSError *error = nil;
  _testEditor = [DETestEditor editorFromTestComposition:c test:self error:&error];
  XCTAssertNil(error, @"%@", error);
  _modelController = _testEditor.editor.modelController;
  _docs = [[DEMCPAgentDocs alloc] initWithEntries:@{
    @"builtin.bouncy" : @ {
      @"shortDescription" : @"Spring a value to its target.",
      @"description" : @"Springs.",
      @"pseudocode" : @"Animate toward target.",
      @"keywords" : @[ @"elastic", @"sound" ],
      @"notes" : @"Keep one spring per value.",
      @"portsNotes" : @"Speed controls the response.",
      @"examples" : @[ @{@"name" : @"Spring card"} ],
      @"javascript" : @ {@"code" : @"spring(target)"},
      @"swift" : @ {@"code" : @"spring(target: target)"},
      @"howItWorks" : @"First frame jumps.\n\n<!-- schema-trait: is_float -->\n\nLater changes animate.",
      @"ports" : @[ @{
        @"direction" : @"input",
        @"tag" : @"10",
        @"name" : @"Bounciness",
        @"description" : @"How much it wobbles",
        @"loops" : @YES
      } ],
    },
    @"builtin.textSplitByToken" : @ {
      @"shortDescription" : @"Divide text using a separator.",
      @"keywords" : @[ @"tokenize", @"separator" ],
      @"pseudocode" : @"Split the text at each token.",
    },
  }];
}

- (NSDictionary<NSString *, id> *)_describe:(NSDictionary<NSString *, id> *)arguments
{
  return [DEMCPDescribeTool describeWithArguments:arguments
                                     patchLibrary:_modelController.patchLibrary
                                  modelController:nil
                                             docs:_docs];
}

- (NSArray<NSDictionary<NSString *, id> *> *)_items:(NSDictionary<NSString *, id> *)arguments
                                    modelController:(nullable DEModelController *)modelController
{
  return DESafeArray([DEMCPDescribeTool describeWithArguments:arguments
                                                 patchLibrary:_modelController.patchLibrary
                                              modelController:modelController
                                                         docs:_docs][@"items"])
    ?: @[];
}

- (void)test_withoutPrototypes_listsEveryItemsPrototypeNameAndAbout
{
  NSArray<NSDictionary<NSString *, id> *> *const items = [self _items:@{} modelController:nil];
  XCTAssertTrue([items containsObject:(@{
                         @"prototype" : @"builtin.bouncy",
                         @"name" : @"Pop Animation",
                         @"about" : @"Spring a value to its target."
                       })]);
  XCTAssertTrue([[items valueForKey:@"prototype"] containsObject:@"builtin.layer.layer"]);
  XCTAssertFalse([[items valueForKey:@"name"] containsObject:@"Card"],
                 @"a document's components only with the document");

  NSArray<NSDictionary<NSString *, id> *> *const animations =
    [self _items:@{@"source" : @"Origami", @"category" : @"Animation"} modelController:nil];
  XCTAssertTrue([[animations valueForKey:@"prototype"] containsObject:@"builtin.bouncy"]);
  XCTAssertFalse([[animations valueForKey:@"prototype"] containsObject:@"builtin.layer.layer"]);
}

- (void)test_withTheDocument_itsComponentsAreListedAndDescribed
{
  NSArray<NSDictionary<NSString *, id> *> *const cards = [self _items:@{@"search" : @"Card"}
                                                      modelController:_modelController];
  NSDictionary<NSString *, id> *const card =
    [cards de_firstObjectPassingTest:^BOOL(NSDictionary<NSString *, id> *item, NSUInteger idx, BOOL *stop) {
      return [item[@"name"] isEqualToString:@"Card"];
    }];
  XCTAssertNotNil(card, @"%@", cards);
  NSArray<NSDictionary<NSString *, id> *> *const described =
    [self _items:@{@"prototypes" : @[ card[@"prototype"] ?: @"" ]} modelController:_modelController];
  XCTAssertEqualObjects(described.firstObject[@"source"], @"Document Components");
}

- (void)test_prototypes_takePortsFromTheDefinition_andProseFromTheDocs
{
  NSDictionary<NSString *, id> *const pop =
    DESafeArray([self _describe:@{@"prototypes" : @[ @"builtin.bouncy" ]}][@"items"]).firstObject;
  XCTAssertEqualObjects(pop[@"description"], @"Springs.");
  XCTAssertNil(pop[@"howItWorks"], @"long-form docs only when requested in fields");
  XCTAssertTrue([DESafeArray(pop[@"variableTypes"]) containsObject:@"Color"]);
  NSDictionary<NSString *, id> *const plus =
    DESafeArray([self _describe:@{@"prototypes" : @[ @"builtin.math.add" ]}][@"items"]).firstObject;
  XCTAssertEqualObjects(plus[@"defaultType"], @"Number", @"the type add creates without `type`, as the picker does");
  XCTAssertNil(
    DESafeArray([self _describe:@{@"prototypes" : @[ @"builtin.math.sin" ]}][@"items"]).firstObject[@"defaultType"],
    @"Sine has one type");
  NSDictionary<NSString *, id> *const bounciness = [DESafeArray(pop[@"inputs"])
    de_firstObjectPassingTest:^BOOL(NSDictionary<NSString *, id> *port, NSUInteger idx, BOOL *stop) {
      return [port[@"name"] isEqualToString:@"Bounciness"];
    }];
  XCTAssertEqualObjects(bounciness, (@{
                          @"name" : @"Bounciness",
                          @"type" : @"Number",
                          @"default" : @5,
                          @"loops" : @YES,
                          @"description" : @"How much it wobbles"
                        }));

  NSDictionary<NSString *, id> *const full =
    DESafeArray([self _describe:@{@"prototypes" : @[ @"builtin.bouncy" ], @"fields" : @[ @"howItWorks" ]}][@"items"])
      .firstObject;
  XCTAssertEqualObjects(
    full[@"howItWorks"], @"First frame jumps.\n\nLater changes animate.", @"authoring comments are removed");
}

- (void)test_aBuiltinLayersPorts_carryTheirTags
{
  NSDictionary<NSString *, id> *const group =
    DESafeArray([self _describe:@{@"prototypes" : @[ @"builtin.layer.layer" ]}][@"items"]).firstObject;
  NSDictionary<NSString *, id> *const opacity = [DESafeArray(group[@"inputs"])
    de_firstObjectPassingTest:^BOOL(NSDictionary<NSString *, id> *port, NSUInteger idx, BOOL *stop) {
      return [port[@"name"] isEqualToString:@"Opacity"];
    }];
  XCTAssertEqualObjects(opacity[@"tag"], @"Opacity");
  XCTAssertEqualObjects(opacity[@"type"], @"Progress");
}

- (nullable NSDictionary<NSString *, id> *)_port:(NSString *)name
                                         inPorts:(nullable NSArray<NSDictionary<NSString *, id> *> *)ports
{
  return [ports de_firstObjectPassingTest:^BOOL(NSDictionary<NSString *, id> *port, NSUInteger idx, BOOL *stop) {
    return [port[@"name"] isEqualToString:name];
  }];
}

- (void)test_theStructureAgentsNeedToBuild_comesFromTheDefinitions
{
  NSArray<NSDictionary<NSString *, id> *> *const items = [self _items:@{
    @"prototypes" : @[ @"builtin.bouncy", @"builtin.loop.builder", @"builtin.layer.layer", @"builtin.layer.rectangle" ]
  }
                                                      modelController:nil];

  // Pop Animation's Number and Progress follow its type; Bounciness and Speed stay numbers.
  NSDictionary<NSString *, id> *const pop = items[0];
  XCTAssertEqualObjects([self _port:@"Number" inPorts:pop[@"inputs"]][@"variable"], @YES);
  XCTAssertEqualObjects([self _port:@"Progress" inPorts:pop[@"outputs"]][@"variable"], @YES);
  XCTAssertNil([self _port:@"Bounciness" inPorts:pop[@"inputs"]][@"variable"]);

  // Loop Builder can grow its inputs.
  NSDictionary<NSString *, id> *const loopBuilder = items[1];
  XCTAssertEqualObjects(loopBuilder[@"inputCount"], (@{@"min" : @1, @"max" : @100}));
  XCTAssertEqualObjects([self _port:@"In[0]" inPorts:loopBuilder[@"inputs"]][@"expandable"], @YES);
  XCTAssertNil([self _port:@"Numbers" inPorts:loopBuilder[@"outputs"]][@"expandable"]);

  // A Group holds layers; a Rectangle does not.
  XCTAssertEqualObjects(items[2][@"canHaveChildren"], @YES);
  XCTAssertNil(items[3][@"canHaveChildren"]);
}

- (void)test_unknownPrototypes_areAnError
{
  NSDictionary<NSString *, id> *const result =
    [self _describe:@{@"prototypes" : @[ @"builtin.bouncy", @"builtin.nope" ]}];
  XCTAssertNotNil(result[@"error"]);
}

- (void)test_types_listEachValueTypesForm
{
  NSArray<NSDictionary<NSString *, id> *> *const types = DESafeArray([self _describe:@{@"types" : @YES}][@"types"]);
  NSDictionary<NSString *, id> *const edges =
    [types de_firstObjectPassingTest:^BOOL(NSDictionary<NSString *, id> *type, NSUInteger idx, BOOL *stop) {
      return [type[@"type"] isEqualToString:@"Edges"];
    }];
  XCTAssertEqualObjects(edges[@"form"], @"{ T, R, B, L }");
}

- (void)test_sparkEffects_areNotOffered
{
  NSArray<NSString *> *const types =
    [DESafeArray([self _describe:@{@"types" : @YES}][@"types"]) map:^id _Nullable(NSDictionary<NSString *, id> *type) {
      return DESafeString(type[@"type"]);
    }];
  XCTAssertTrue([types containsObject:@"Keyframes"]);
  XCTAssertFalse([types containsObject:@"Spark Effect"], @"%@", types);
  NSArray *const splitterTypes = DESafeArray(
    DESafeArray([self _describe:@{@"prototypes" : @[ @"builtin.splitter" ]}][@"items"]).firstObject[@"variableTypes"]);
  XCTAssertTrue([splitterTypes containsObject:@"Video"]);
  XCTAssertFalse([splitterTypes containsObject:@"Spark Effect"], @"%@", splitterTypes);
  NSDictionary<NSString *, id> *const sparkEffect = [self _describe:@{@"prototypes" : @[ @"builtin.sparkEffect" ]}];
  XCTAssertNotNil(sparkEffect[@"error"]);
}

- (void)test_searchMatchesEveryWordInAnyOrder
{
  NSArray *const forward = [self _items:@{@"search" : @"  PLAY\t sound\n"} modelController:nil];
  NSArray *const reversed = [self _items:@{@"search" : @"sound play"} modelController:nil];
  XCTAssertTrue([[forward valueForKey:@"name"] containsObject:@"Sound Player"]);
  XCTAssertEqualObjects(forward, reversed);
  XCTAssertEqual([self _items:@{@"search" : @"play sound no-such-word"} modelController:nil].count, 0u);
}

- (void)test_searchMatchesKeywords
{
  NSArray *const items = [self _items:@{@"search" : @"tokenize"} modelController:nil];
  XCTAssertEqualObjects([items valueForKey:@"name"], (@[ @"Split Text" ]));
  XCTAssertEqualObjects([self _items:@{@"search" : @"tokenize separator"} modelController:nil], items);
}

- (void)test_searchMatchesOnlyShortDescriptionNotLongProse
{
  NSArray *const items = [self _items:@{@"search" : @"target"} modelController:nil];
  XCTAssertEqualObjects([items valueForKey:@"prototype"], (@[ @"builtin.bouncy" ]));
  XCTAssertEqual([self _items:@{@"search" : @"jumps"} modelController:nil].count, 0u);
  XCTAssertEqual([self _items:@{@"search" : @"springs"} modelController:nil].count, 0u);
}

- (void)test_searchRanksNameBeforeKeywordsAndKeepsFilters
{
  NSArray *const items = [self _items:@{@"search" : @"sound"} modelController:nil];
  NSArray *const names = [items valueForKey:@"name"];
  XCTAssertTrue([names indexOfObject:@"Sound Player"] < [names indexOfObject:@"Pop Animation"]);
  XCTAssertTrue([names containsObject:@"Pop Animation"]);
  NSArray *const filtered = [self _items:@{@"search" : @"sound", @"source" : @"Origami", @"category" : @"Animation"}
                         modelController:nil];
  XCTAssertEqualObjects([filtered valueForKey:@"name"], (@[ @"Pop Animation" ]));
  NSArray *const exact = [self _items:@{@"search" : @"split text"} modelController:nil];
  XCTAssertEqualObjects(exact.firstObject[@"name"], @"Split Text");
}

- (void)test_searchWithoutAgentDocsMatchesNamesAndAliases
{
  _docs = [[DEMCPAgentDocs alloc] initWithEntries:@{}];
  NSArray *const cards = [self _items:@{@"search" : @"card"} modelController:_modelController];
  XCTAssertTrue([[cards valueForKey:@"name"] containsObject:@"Card"]);
  NSArray *const aliases = [self _items:@{@"search" : @"bouncy"} modelController:nil];
  XCTAssertTrue([[aliases valueForKey:@"prototype"] containsObject:@"builtin.bouncy"]);
}

- (void)test_defaultPrototypeFieldsAreDescriptionAndPortsNotPseudocode
{
  NSDictionary *const pop = [self _items:@{@"prototypes" : @[ @"builtin.bouncy" ]} modelController:nil].firstObject;
  XCTAssertEqualObjects(pop[@"description"], @"Springs.");
  XCTAssertNotNil(pop[@"inputs"]);
  XCTAssertNotNil(pop[@"outputs"]);
  XCTAssertNil(pop[@"pseudocode"]);
  XCTAssertNil(pop[@"howItWorks"]);
}

- (void)test_fieldsReturnOnlyRequestedHowItWorks
{
  NSDictionary *const pop = [self _items:@{@"prototypes" : @[ @"builtin.bouncy" ], @"fields" : @[ @"howItWorks" ]}
                              modelController:nil]
                              .firstObject;
  XCTAssertEqualObjects(pop, (@{
                          @"prototype" : @"builtin.bouncy",
                          @"name" : @"Pop Animation",
                          @"howItWorks" : @"First frame jumps.\n\nLater changes animate."
                        }));
  NSDictionary *const ports =
    [self _items:@{@"prototypes" : @[ @"builtin.bouncy" ], @"fields" : @[ @"inputs" ]} modelController:nil].firstObject;
  XCTAssertEqualObjects([NSSet setWithArray:ports.allKeys],
                        ([NSSet setWithArray:@[ @"prototype", @"name", @"inputs" ]]));
  NSDictionary *const empty =
    [self _items:@{@"prototypes" : @[ @"builtin.bouncy" ], @"fields" : @[]} modelController:nil].firstObject;
  XCTAssertEqualObjects(empty, (@{@"prototype" : @"builtin.bouncy", @"name" : @"Pop Animation"}));
}

- (void)test_searchFieldsAddAboutAndPseudocodeOnly
{
  NSArray *const items = [self _items:@{@"search" : @"tokenize", @"fields" : @[ @"about", @"pseudocode" ]}
                      modelController:nil];
  XCTAssertEqualObjects(items, (@[ @{
                          @"prototype" : @"builtin.textSplitByToken",
                          @"name" : @"Split Text",
                          @"about" : @"Divide text using a separator.",
                          @"pseudocode" : @"Split the text at each token."
                        } ]));
}

- (void)test_codeAndOtherOptionalFieldsAreExplicit
{
  NSDictionary *const code =
    [self _items:@{@"prototypes" : @[ @"builtin.bouncy" ], @"fields" : @[ @"code" ]} modelController:nil].firstObject;
  XCTAssertEqualObjects(code, (@{
                          @"prototype" : @"builtin.bouncy",
                          @"name" : @"Pop Animation",
                          @"javascript" : @"spring(target)",
                          @"swift" : @"spring(target: target)"
                        }));
  NSDictionary *const extra =
    [self _items:@{@"prototypes" : @[ @"builtin.bouncy" ], @"fields" : @[ @"keywords", @"notes", @"examples" ]}
      modelController:nil]
      .firstObject;
  XCTAssertEqualObjects(extra[@"keywords"], (@[ @"elastic", @"sound" ]));
  XCTAssertEqualObjects(extra[@"notes"], @"Keep one spring per value.");
  XCTAssertEqualObjects(extra[@"portNotes"], @"Speed controls the response.");
  XCTAssertEqualObjects(extra[@"examples"], (@[ @{@"name" : @"Spring card"} ]));
  XCTAssertEqual(extra.count, 6u);
}

- (void)test_unknownFieldReturnsTheFieldList
{
  XCTAssertEqualObjects(
    [self _describe:@{@"fields" : @[ @"missing" ]}][@"error"],
    @"Unknown field: missing. Fields: about, keywords, pseudocode, description, inputs, outputs, howItWorks, notes, examples, code.");
  XCTAssertNotNil([self _describe:@{@"fields" : @"inputs"}][@"error"]);
  XCTAssertNotNil([self _describe:@{@"fields" : @[ @1 ]}][@"error"]);
}

- (void)test_detailReturnsTheReplacementError
{
  XCTAssertEqualObjects(
    [self _describe:@{@"detail" : @"full"}][@"error"],
    @"`detail` was replaced by `fields`: about, keywords, pseudocode, description, inputs, outputs, howItWorks, notes, examples, code.");
  XCTAssertNotNil(([self _describe:@{@"detail" : @"standard", @"types" : @YES}][@"error"]));
}

@end

NS_ASSUME_NONNULL_END
