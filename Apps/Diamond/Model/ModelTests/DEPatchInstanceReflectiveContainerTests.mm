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

#import <Model/DComponentReference+Utils.h>
#import <Model/DECommonPatches.h>
#import <Model/DEPatchEditorData+Utils.h>
#import <Model/DEPatchModel+Classifications.h>
#import <Model/DEPatchModel+Mutations.h>
#import <diamond/foundation/builtins.h>

NS_ASSUME_NONNULL_BEGIN

@interface DEPatchInstanceReflectiveContainerTests : XCTestCase
@end

@implementation DEPatchInstanceReflectiveContainerTests

#pragma mark - Helper Methods

/// Creates a minimal layer patch instance for the given builtin/prototype. The
/// container classification only depends on the prototype string, so no ports are
/// needed.
- (DEBuiltinInstance *)_layerInstanceWithBuiltin:(diamond::engine::Builtin)builtin prototype:(NSString *)prototype
{
  return [DEBuiltinInstance modelWithIdentifier:DEIdentifierCreate()
                                        builtin:(DEIdentifier)builtin
                                      prototype:prototype
                             componentReference:[DComponentReference emptyBecauseNotAComponent]
                                           type:DEPatchTypeLayer
                                           name:@""
                                         inputs:@[]
                                        outputs:@[]
                                     patchGraph:nil
                                 layerHierarchy:nil
                                     editorData:[DEPatchEditorData emptyRootEditorData]
                            replaceableBuiltins:nil
                               isPatchEphemeral:NO];
}

#pragma mark - Layer Classification Tests

// The Reflective Container hosts Reflective Element children, so it must be a
// container in the Editor (this is what enables nesting / drop-inside).
- (void)testReflectiveContainerCanContainChildLayers
{
  DEBuiltinInstance *patch = [self _layerInstanceWithBuiltin:diamond::engine::Builtin::PRIVATE_REFLECTIVE_CONTAINER
                                                   prototype:DEPatchPrototypeReflectiveContainer];

  XCTAssertTrue([patch canContainChildLayers:(id<DEMainLookup>)[NSObject new]]);
}

// A Reflective Element hosts its own content (e.g. an image), so it must also be a
// container in the Editor.
- (void)testReflectiveElementCanContainChildLayers
{
  DEBuiltinInstance *patch = [self _layerInstanceWithBuiltin:diamond::engine::Builtin::PRIVATE_REFLECTIVE_ELEMENT
                                                   prototype:DEPatchPrototypeReflectiveElement];

  XCTAssertTrue([patch canContainChildLayers:(id<DEMainLookup>)[NSObject new]]);
}

// The container holds real child layers, not a component virtual sublayer
// (mirrors the Shader Layer precedent).
- (void)testReflectiveContainerDoesNotContainVirtualSublayer
{
  DEBuiltinInstance *patch = [self _layerInstanceWithBuiltin:diamond::engine::Builtin::PRIVATE_REFLECTIVE_CONTAINER
                                                   prototype:DEPatchPrototypeReflectiveContainer];

  XCTAssertFalse(patch.shouldContainVirtualSublayer);
}

@end

NS_ASSUME_NONNULL_END
