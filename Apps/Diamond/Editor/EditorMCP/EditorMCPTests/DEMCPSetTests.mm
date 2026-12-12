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
#import <Model/DECommonPatches.h>
#import <Model/DECompactIdentifierRegistry.h>
#import <Model/DEComposition.h>
#import <Model/DEPatchGraph.h>
#import <Model/DEPatchModel.h>
#import <Model/DEPatchModel+Classifications.h>
#import <Utils/DESafeAccess.h>
#import <Utils/NSArray+DAdditions.h>

using namespace diamond::engine;

NS_ASSUME_NONNULL_BEGIN

@interface DEMCPSetTests : DERealBuiltinTestCase
@end

@implementation DEMCPSetTests {
  DETestEditor *_testEditor;
  DEModelController *_modelController;
}

- (void)setUp
{
  [super setUp];
  DTComposition c = DTComposition(1000)
                      .child(DTSplitter(Type::FLOAT, "Speed", 2000))
                      .child(DTSplitter(Type::FLOAT, "Driven", 2100))
                      .child(DTSplitter(Type::VEC2, "Offset", 2200))
                      .child(DTSplitter(Type::STRING, "Title", 2300))
                      .child(DTScreen(4000).child(DTRectangle(4100)));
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

- (NSDictionary<NSString *, id> *)_set:(DEIdentifier)identifier inputs:(NSDictionary<NSString *, id> *)inputs
{
  return [self _edit:@[ @{@"op" : @"set", @"id" : [self _idOf:identifier], @"inputs" : inputs} ]];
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

/// The root as read shows it: patch and layer entries by id.
- (NSDictionary<NSString *, NSDictionary<NSString *, id> *> *)_readRoot
{
  DERoot *const root = _modelController.composition.root;
  DECompactIdentifierRegistry *const registry = [_modelController compactIdentifierRegistryForContainer:root];
  DEMCPValueEncoder *const encoder =
    [[DEMCPValueEncoder alloc] initWithIdentifierRegistry:registry
                                         resourceRegistry:[_modelController compactIdentifierRegistryForResources]
                                          resourceManager:_modelController.resourceManager];
  DEMCPContainerReader *const reader =
    [[DEMCPContainerReader alloc] initWithContainer:root
                                   staticPortValues:_modelController.portValuesManager.staticPortValues
                                 identifierRegistry:registry
                                       valueEncoder:encoder
                                  commentMembership:[_modelController commentMembershipForContainer:root]
                               typeVarianceResolver:nil];
  NSArray<NSDictionary<NSString *, id> *> *const entries =
    [reader.patches arrayByAddingObjectsFromArray:[self _flattenedLayers:reader.layers]];
  return [entries indexBy:^id<NSCopying>(NSDictionary<NSString *, id> *entry) {
    return DESafeString(entry[@"id"]) ?: @"";
  }];
}

- (NSArray<NSDictionary<NSString *, id> *> *)_flattenedLayers:(NSArray<NSDictionary<NSString *, id> *> *)layers
{
  NSArray<NSArray<NSDictionary<NSString *, id> *> *> *const subtrees =
    [layers map:^id(NSDictionary<NSString *, id> *layer) {
      return [@[ layer ] arrayByAddingObjectsFromArray:[self _flattenedLayers:DESafeArray(layer[@"children"]) ?: @[]]];
    }];
  return DESafeArray([subtrees
                reduce:^id _Nullable(id _Nullable flattened, id _Nullable subtree, NSUInteger idx) {
                  return [(DESafeArray(flattened) ?: @[]) arrayByAddingObjectsFromArray:DESafeArray(subtree) ?: @[]];
                }
           withInitial:@[]])
    ?: @[];
}

- (NSDictionary<NSString *, id> *)_inputsOf:(DEIdentifier)identifier
{
  return DESafeDictionary([self _readRoot][[self _idOf:identifier]][@"inputs"]) ?: @{};
}

- (NSArray<DEPatchInstance *> *)_bindings
{
  return [_modelController.composition.root.patchGraph.patches filter:^BOOL(DEPatchInstance *patch) {
    return [patch.prototype hasPrefix:@"builtin.layer.binding"] || patch.isHiddenVecBindingPatch;
  }];
}

- (void)test_values_readBackAsWritten_andPartialValuesKeepTheOtherComponents
{
  NSDictionary<NSString *, id> *const rectangle = @{
    @"Position" : @ {@"X" : @10, @"Y" : @20},
    @"Position Type" : @"Absolute",
    @"Size" : @ {@"W" : @"50%"},
    @"Color" : @"#FF0000",
    @"Radius" : @ {@"TL" : @8},
    @"Opacity" : @0.5,
    @"Line Cap" : @"Round",
  };
  NSDictionary<NSString *, id> *const result = [self _edit:@[
    @{@"op" : @"set", @"id" : [self _idOf:2000], @"inputs" : @ {@"In[0]" : @5}},
    @{@"op" : @"set", @"id" : [self _idOf:2200], @"inputs" : @ {@"In[0]" : @ {@"Y" : @40}}},
    @{@"op" : @"set", @"id" : [self _idOf:2300], @"inputs" : @ {@"In[0]" : @"Hello"}},
    @{@"op" : @"set", @"id" : [self _idOf:4100], @"inputs" : rectangle},
  ]];
  XCTAssertNil(result[@"error"], @"%@", result);
  XCTAssertEqualObjects([self _inputsOf:2000][@"In[0]"], @5);
  XCTAssertEqualObjects([self _inputsOf:2200][@"In[0]"], (@{@"X" : @0, @"Y" : @40}));
  XCTAssertEqualObjects([self _inputsOf:2300][@"In[0]"], @"Hello");

  NSDictionary<NSString *, id> *const read = [self _inputsOf:4100];
  XCTAssertEqualObjects(read[@"Position"], (@{@"X" : @10, @"Y" : @20, @"Z" : @0}));
  XCTAssertEqualObjects(read[@"Position Type"], @"Absolute");
  XCTAssertEqualObjects(read[@"Size"], (@{@"W" : @"50%", @"H" : @300}));
  XCTAssertEqualObjects(read[@"Color"], (@{@"R" : @1, @"G" : @0, @"B" : @0, @"A" : @1}));
  XCTAssertEqualObjects(read[@"Radius"][@"TL"], @8);
  XCTAssertEqualObjects(read[@"Radius"][@"TR"], @(-10000), @"%@", read[@"Radius"]);
  XCTAssertEqualObjects(read[@"Opacity"], @0.5);
  XCTAssertEqualObjects(read[@"Line Cap"], @"Round");

  // What read shows writes back unchanged.
  XCTAssertNil([self _set:4100 inputs:read][@"error"]);
  XCTAssertEqualObjects([self _inputsOf:4100], read);
}

- (void)test_connections_replaceAndDisconnect
{
  NSString *const speed = [self _idOf:2000];
  NSDictionary<NSString *, id> *const connected =
    [self _set:2100 inputs:@{@"In[0]" : @ {@"from" : [speed stringByAppendingString:@".Out[0]"]}}];
  XCTAssertNil(connected[@"error"], @"%@", connected);
  XCTAssertEqualObjects([self _inputsOf:2100][@"In[0]"], (@{@"from" : [speed stringByAppendingString:@".Out[0]"]}));

  XCTAssertNil([self _set:2100 inputs:@{@"In[0]" : @3}][@"error"], @"a value disconnects");
  XCTAssertEqualObjects([self _inputsOf:2100][@"In[0]"], @3);
  XCTAssertNil([_modelController.composition.root.patchGraph
    findConnectionToInputPort:[_modelController.composition.root findPatchWithIdentifier:2100]
                                .inputs.firstObject.identifier]);

  [self _set:2100 inputs:@{@"In[0]" : @ {@"from" : [speed stringByAppendingString:@".Out[0]"]}}];
  XCTAssertNil([self _set:2100 inputs:@{@"In[0]" : [NSNull null]}][@"error"]);
  XCTAssertNil([self _inputsOf:2100][@"In[0]"], @"null disconnects and goes back to the default");
}

- (void)test_aLayerInput_connectsThroughOneBinding
{
  NSString *const from = [[self _idOf:2200] stringByAppendingString:@".Out[0]"];
  NSDictionary<NSString *, id> *const result = [self _set:4100 inputs:@{@"Position" : @ {@"from" : from}}];
  XCTAssertNil(result[@"error"], @"%@", result);
  NSArray<DEPatchInstance *> *const bindings = [self _bindings];
  XCTAssertEqual(bindings.count, 1u);
  DEPatchInstance *const binding = bindings.firstObject;
  XCTAssertTrue(binding.editorData.needsAutoLayout);
  NSString *const bindingID = [self _idOf:binding.identifier];
  XCTAssertTrue(
    [DESafeString([self _inputsOf:4100][@"Position"][@"from"]) hasPrefix:[bindingID stringByAppendingString:@"."]],
    @"%@",
    [self _inputsOf:4100]);
  XCTAssertEqualObjects([[[self _readRoot][bindingID][@"inputs"] allValues] firstObject], (@{@"from" : from}));

  // Connecting again reuses the binding.
  XCTAssertNil([self
      _set:4100
    inputs:@{@"Position" : @ {@"from" : [[self _idOf:2000] stringByAppendingString:@".Out[0]"]}}][@"error"]);
  XCTAssertEqual([self _bindings].count, 1u);

  // A value removes it.
  NSDictionary<NSString *, id> *const valued = [self _set:4100
                                                   inputs:@{@"Position" : @ {@"X" : @1, @"Y" : @2, @"Z" : @3}}];
  XCTAssertNil(valued[@"error"], @"%@", valued);
  XCTAssertEqual([self _bindings].count, 0u);
  XCTAssertEqualObjects([self _inputsOf:4100][@"Position"], (@{@"X" : @1, @"Y" : @2, @"Z" : @3}));

  [_modelController.undoManager undo];
  XCTAssertEqual([self _bindings].count, 1u);
}

- (void)test_aLayerInputsComponents_areValuesOrConnections
{
  NSString *const from = [[self _idOf:2000] stringByAppendingString:@".Out[0]"];
  NSDictionary<NSString *, id> *const result = [self _set:4100
                                                   inputs:@{@"Position" : @ {@"X" : @120, @"Y" : @ {@"from" : from}}}];
  XCTAssertNil(result[@"error"], @"%@", result);
  NSDictionary<NSString *, id> *const position = DESafeDictionary([self _inputsOf:4100][@"Position"]);
  XCTAssertEqualObjects(position[@"X"], @120, @"%@", position);
  NSString *const yFrom = DESafeString(position[@"Y"][@"from"]);
  XCTAssertNotNil(yFrom, @"%@", position);

  // Writing what read shows changes nothing; a value for Y removes its binding and keeps X.
  XCTAssertNil([self _set:4100 inputs:@{@"Position" : position}][@"error"]);
  XCTAssertEqualObjects([self _inputsOf:4100][@"Position"], position);
  XCTAssertNil([self _set:4100 inputs:@{@"Position" : @ {@"Y" : @5}}][@"error"]);
  NSDictionary<NSString *, id> *const unbound = DESafeDictionary([self _inputsOf:4100][@"Position"]);
  XCTAssertEqualObjects(unbound[@"X"], @120, @"%@", unbound);
  XCTAssertEqualObjects(unbound[@"Y"], @5, @"%@", unbound);
  XCTAssertNil([[self _bindings] de_firstObjectPassingTest:^BOOL(DEPatchInstance *patch, NSUInteger idx, BOOL *stop) {
    return !patch.isHiddenVecBindingPatch;
  }]);
}

- (void)test_mistakes_areExplained_andChangeNothing
{
  const uint64_t revision = _modelController.revision;
  NSDictionary<NSString *, NSString *> *const expectations = @{
    @"no such input" : @"Nope",
    @"is not one of the options" : @"Position Type",
    @"takes a number" : @"Opacity",
    @"has no output" : @"Size",
  };
  NSDictionary<NSString *, id> *const writes = @{
    @"Nope" : @1,
    @"Position Type" : @"Sideways",
    @"Opacity" : @"half",
    @"Size" : @ {@"from" : [[self _idOf:2000] stringByAppendingString:@".Nope"]},
  };
  [expectations enumerateKeysAndObjectsUsingBlock:^(NSString *message, NSString *input, BOOL *stop) {
    NSDictionary<NSString *, id> *const result = [self _edit:@[
      @{@"op" : @"set",
        @"id" : [self _idOf:2000],
        @"inputs" : @ {@"In[0]" : @7}},
      @{@"op" : @"set",
        @"id" : [self _idOf:4100],
        @"inputs" : @ {input : writes[input] ?: [NSNull null]}},
    ]];
    XCTAssertTrue([DESafeString(result[@"error"]) containsString:message], @"%@: %@", input, result);
  }];
  XCTAssertNil([self _inputsOf:2000][@"In[0]"], @"the first operation was rolled back");
  XCTAssertTrue([DESafeString([self _set:2000 inputs:@{@"In[0]" : @ {@"X" : @ {@"from" : @"x.Out"}}}][@"error"])
    containsString:@"only a layer"]);
  XCTAssertGreaterThanOrEqual(_modelController.revision, revision);
}

@end

NS_ASSUME_NONNULL_END
