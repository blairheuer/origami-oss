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
#import <EditorLib/DEPortValuesManager.h>
#import <EditorMCP/DEMCPContainerReader.h>
#import <EditorMCP/DEMCPEditTool.h>
#import <EditorMCP/DEMCPValueEncoder.h>
#import <EditorTestInfra/DERealBuiltinTestCase.h>
#import <EditorTestInfra/DETestEditor.h>
#import <EditorTestInfra/DTComposition.h>
#import <EditorUtils/DEUndoManager.h>
#import <Model/DECompactIdentifierRegistry.h>
#import <Model/DEComposition.h>
#import <Model/DEPatchModel.h>
#import <Utils/DESafeAccess.h>
#import <Utils/NSArray+DAdditions.h>

NS_ASSUME_NONNULL_BEGIN

@interface DEMCPLayersTests : DERealBuiltinTestCase
@end

@implementation DEMCPLayersTests {
  DETestEditor *_testEditor;
  DEModelController *_modelController;
}

- (void)setUp
{
  [super setUp];
  // Read lists these children front to back in this order: 4100, 4200, 4300.
  DTComposition c = DTComposition(1000)
                      .child(DTRectangle(4100))
                      .child(DTGroup(4200).child(DTRectangle(4210)))
                      .child(DTRectangle(4300).position(DTRelative(10, 20)));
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

/// The layer tree as read shows it.
- (NSArray<NSDictionary<NSString *, id> *> *)_readLayers
{
  DERoot *const root = _modelController.composition.root;
  DECompactIdentifierRegistry *const registry = [_modelController compactIdentifierRegistryForContainer:root];
  DEMCPValueEncoder *const encoder =
    [[DEMCPValueEncoder alloc] initWithIdentifierRegistry:registry
                                         resourceRegistry:[_modelController compactIdentifierRegistryForResources]
                                          resourceManager:_modelController.resourceManager];
  return [[DEMCPContainerReader alloc] initWithContainer:root
                                        staticPortValues:_modelController.portValuesManager.staticPortValues
                                      identifierRegistry:registry
                                            valueEncoder:encoder
                                       commentMembership:[_modelController commentMembershipForContainer:root]
                                    typeVarianceResolver:nil]
    .layers;
}

- (nullable NSDictionary<NSString *, id> *)_layer:(NSString *)shortID
                                               in:(NSArray<NSDictionary<NSString *, id> *> *)layers
{
  for (NSDictionary<NSString *, id> *layer in layers) {
    if ([layer[@"id"] isEqual:shortID]) {
      return layer;
    }
    NSArray *const nested =
      [(DESafeArray(layer[@"children"]) ?: @[]) arrayByAddingObjectsFromArray:DESafeArray(layer[@"masked"]) ?: @[]];
    if (NSDictionary<NSString *, id> *const found = [self _layer:shortID in:nested]) {
      return found;
    }
  }
  return nil;
}

/// Ids front to back: the top level for nil, else a layer's `children` (or `masked`).
- (NSArray<NSString *> *)_ids:(nullable NSString *)parent key:(NSString *)key
{
  NSArray<NSDictionary<NSString *, id> *> *const layers = [self _readLayers];
  NSArray *const list = parent ? DESafeArray([self _layer:parent in:layers][key]) ?: @[] : layers;
  return [list map:^id(NSDictionary<NSString *, id> *layer) {
    return layer[@"id"];
  }];
}

- (NSArray<NSString *> *)_children:(nullable NSString *)parent
{
  return [self _ids:parent key:@"children"];
}

- (void)test_add_putsALayerAtItsPlace_frontToBack
{
  NSString *const group = [self _idOf:4200];
  NSDictionary<NSString *, id> *const result = [self _edit:@[
    @{
      @"op" : @"add",
      @"as" : @"card",
      @"prototype" : @"builtin.layer.rectangle",
      @"name" : @"Card",
      @"parent" : group,
      @"index" : @0
    },
    @{
      @"op" : @"add",
      @"as" : @"back",
      @"prototype" : @"builtin.layer.ellipse",
      @"parent" : [NSNull null],
      @"index" : @3
    },
    @{
      @"op" : @"add",
      @"as" : @"dot",
      @"prototype" : @"builtin.layer.ellipse",
      @"parent" : @"$card.nope",
      @"index" : @0
    },
  ]];
  XCTAssertTrue([DESafeString(result[@"error"]) containsString:@"operations[2]"], @"%@", result);

  NSDictionary<NSString *, id> *const added = [self _edit:@[
    @{
      @"op" : @"add",
      @"as" : @"card",
      @"prototype" : @"builtin.layer.rectangle",
      @"name" : @"Card",
      @"parent" : group,
      @"index" : @0
    },
    @{
      @"op" : @"add",
      @"as" : @"back",
      @"prototype" : @"builtin.layer.ellipse",
      @"parent" : [NSNull null],
      @"index" : @3
    },
  ]];
  XCTAssertNil(added[@"error"], @"%@", added);
  NSString *const card = DESafeString(added[@"created"][@"card"]) ?: @"";
  NSString *const back = DESafeString(added[@"created"][@"back"]) ?: @"";
  XCTAssertEqualObjects([self _children:group], (@[ card, [self _idOf:4210] ]));
  XCTAssertEqualObjects([self _children:nil], (@[ [self _idOf:4100], group, [self _idOf:4300], back ]));
  XCTAssertEqualObjects([self _layer:card in:[self _readLayers]][@"name"], @"Card");

  [_modelController.undoManager undo];
  XCTAssertEqualObjects([self _children:group], (@[ [self _idOf:4210] ]));
}

- (void)test_add_needsAPlaceThatHoldsLayers
{
  NSDictionary<NSString *, NSDictionary<NSString *, id> *> *const cases = @{
    @"needs `parent`" : @ {@"op" : @"add", @"prototype" : @"builtin.layer.rectangle"},
    @"cannot hold layers" :
      @ {@"op" : @"add", @"prototype" : @"builtin.layer.rectangle", @"parent" : [self _idOf:4100], @"index" : @0},
    @"index goes from 0 (frontmost) to 3" :
      @ {@"op" : @"add", @"prototype" : @"builtin.layer.rectangle", @"parent" : [NSNull null], @"index" : @7},
    @"are for layers" : @ {@"op" : @"add", @"prototype" : @"builtin.bouncy", @"parent" : [NSNull null], @"index" : @0},
  };
  [cases enumerateKeysAndObjectsUsingBlock:^(NSString *message, NSDictionary<NSString *, id> *operation, BOOL *stop) {
    NSDictionary<NSString *, id> *const result = [self _edit:@[ operation ]];
    XCTAssertTrue([DESafeString(result[@"error"]) containsString:message], @"%@: %@", message, result);
  }];
}

- (void)test_moveLayers_reordersAndReparents_keepingValues
{
  NSString *const group = [self _idOf:4200];
  NSString *const inner = [self _idOf:4210];
  NSString *const first = [self _idOf:4100];
  NSString *const last = [self _idOf:4300];
  NSDictionary<NSString *, id> *const positionBefore = [self _layer:last in:[self _readLayers]][@"inputs"][@"Position"];

  NSDictionary<NSString *, id> *const result =
    [self _edit:@[ @{@"op" : @"moveLayers", @"ids" : @[ last, first ], @"parent" : group, @"index" : @1} ]];
  XCTAssertNil(result[@"error"], @"%@", result);
  XCTAssertEqualObjects([self _children:group], (@[ inner, last, first ]));
  XCTAssertEqualObjects([self _children:nil], (@[ group ]));
  XCTAssertEqualObjects([self _layer:last in:[self _readLayers]][@"inputs"][@"Position"], positionBefore);

  XCTAssertNil(
    ([self _edit:@[ @{@"op" : @"moveLayers", @"ids" : @[ first ], @"parent" : group, @"index" : @0} ]][@"error"]));
  XCTAssertEqualObjects([self _children:group], (@[ first, inner, last ]), @"reordered within its parent");

  XCTAssertNil(([self
    _edit:@[ @{@"op" : @"moveLayers", @"ids" : @[ inner ], @"parent" : [NSNull null], @"index" : @1} ]][@"error"]));
  XCTAssertEqualObjects([self _children:nil], (@[ group, inner ]));

  NSDictionary<NSString *, id> *const cycle =
    [self _edit:@[ @{@"op" : @"moveLayers", @"ids" : @[ group ], @"parent" : first, @"index" : @0} ]];
  XCTAssertNotNil(cycle[@"error"]);

  [_modelController.undoManager undo];
  [_modelController.undoManager undo];
  [_modelController.undoManager undo];
  XCTAssertEqualObjects(
    [self _children:nil], (@[ first, group, last ]), @"three calls, three undo steps; the failed one left none");
}

- (void)test_mask_andUnmask
{
  NSString *const mask = [self _idOf:4100];
  NSString *const masked = [self _idOf:4300];
  NSDictionary<NSString *, id> *const result =
    [self _edit:@[ @{@"op" : @"mask", @"id" : mask, @"layers" : @[ masked ]} ]];
  XCTAssertNil(result[@"error"], @"%@", result);
  XCTAssertEqualObjects([self _ids:mask key:@"masked"], (@[ masked ]));
  XCTAssertFalse([[self _children:nil] containsObject:masked]);

  XCTAssertNil(([self _edit:@[ @{@"op" : @"unmask", @"id" : masked} ]][@"error"]), @"a masked layer leaves its mask");
  XCTAssertEqualObjects([self _ids:mask key:@"masked"], (@[]));
  XCTAssertTrue([[self _children:nil] containsObject:masked]);

  XCTAssertNil(
    ([self _edit:@[ @{@"op" : @"mask", @"id" : mask, @"layers" : @[ masked ]},
                    @{@"op" : @"unmask", @"id" : mask} ]][@"error"]));
  XCTAssertEqualObjects([self _ids:mask key:@"masked"], (@[]), @"a mask releases its layers");

  NSDictionary<NSString *, id> *const notSibling =
    [self _edit:@[ @{@"op" : @"mask", @"id" : mask, @"layers" : @[ [self _idOf:4210] ]} ]];
  XCTAssertTrue([DESafeString(notSibling[@"error"]) containsString:@"beside their mask"], @"%@", notSibling);
}

@end

NS_ASSUME_NONNULL_END
