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

#import <EditorLib/DEInsertionModel+PortMoving.h>
#import <EditorModel/DEModel.h>
#import <EditorTestInfra/DEInsertionModel+TestUtils.h>
#import <EditorTestInfra/DEPatchLibrary+TestUtils.h>
#import <EditorTestInfra/DEPatchModel+TestUtils.h>
#import <EditorTestInfra/DETestEditor.h>
#import <EditorTestInfra/DTUtils.h>
#import <Model/DComponentReference+Utils.h>
#import <Model/DEIdentifier.h>
#import <Model/DEPatchEditorData+Mutations.h>
#import <Model/DEPatchEditorData+Utils.h>
#import <Model/DEPatchModel.h>
#import <Model/DEPatchModel+Search.h>
#import <Model/DETypeInfo+Factories.h>
#import <Utils/NSArray+DAdditions.h>

@interface DEInsertionModel_PortMovingTests : XCTestCase
@end

@implementation DEInsertionModel_PortMovingTests {
  DEPatchLibrary *_patchLibrary;
}
const DEIdentifier patchID = 100001;

- (void)setUp
{
  [super setUp];
  _patchLibrary = [DEPatchLibrary readOnlyTestPatchLibrary];
}

static DEPortModel *portTagged(DEIdentifier identifier, DEIdentifier tag)
{
  return [[DEPortModel alloc] initWithName:[NSString stringWithFormat:@"Input %llu", tag]
                                identifier:identifier
                                       tag:tag
                                  typeInfo:[DETypeInfo typeInfoWithType:DEValueType::FLOAT]
                              defaultValue:[DEValue valueWithFloat:0.]
                                editorData:[DEPortEditorData defaultEditorData]
                              loopBehavior:DEPortLoopBehavior::Default
                             virtualPortID:DEIdentifierInvalid];
}

static DEInsertionModel *insertionModelWithPatchWithInputs(NSArray *inputs, BOOL hasInputCountVariance = YES)
{
  DEPatchEditorData *editorData = [DEPatchEditorData emptyRootEditorData];
  if (hasInputCountVariance) {
    editorData = [editorData withInputCountMax:100];
  }
  DEPatchInstance *patch = [DEPatchInstance modelWithIdentifier:patchID
                                                        builtin:0
                                                      prototype:@"test.patch"
                                             componentReference:[DComponentReference emptyButShouldBeComponentInstance]
                                                           type:DEPatchTypeNormal
                                                           name:@"My Patch"
                                                         inputs:inputs
                                                        outputs:@[ portTagged(201, 10) ]
                                                     patchGraph:[DEPatchGraph empty]
                                                 layerHierarchy:nil
                                                     editorData:editorData
                                            replaceableBuiltins:nil
                                               isPatchEphemeral:NO];
  return [DEInsertionModel modelWithPatch:[DERoot rootWithIdentifier:DEIdentifierInvalid
                                                          patchGraph:[DEPatchGraph patchGraphWithPatches:(id) @[ patch ]
                                                                                             connections:@[]]
                                                      layerHierarchy:nil]];
}

#pragma mark - -[DEInsertionModel (PortMoving) modelByMovingPort:forPatch:direction:]

- (void)test_portMoving
{
  const DEIdentifier taggedPort1 = 101;
  const DEIdentifier taggedPort2 = 102;
  const DEIdentifier taggedPort3 = 103;
  const DEIdentifier taggedPort4 = 104;

  // 1. A patch with no input port variance
  {
    DEInsertionModel *im = insertionModelWithPatchWithInputs(
      @[
        portTagged(taggedPort1, 1),
        portTagged(taggedPort2, 2),
        portTagged(taggedPort3, 3),
        portTagged(taggedPort4, 4)
      ],
      NO);

    // Attempt to move 2nd port up.
    DEPatchInstance *patch = [im.patch findPatchWithIdentifier:patchID];
    im = [im modelByMovingPort:taggedPort2 forPatch:patch direction:DEPortMoveDirectionUp];
    patch = [im.patch findPatchWithIdentifier:patchID];

    // It shouldn't move.
    NSArray *expectedInputs = @[ @(taggedPort1), @(taggedPort2), @(taggedPort3), @(taggedPort4) ];
    NSArray *inputsIds = [patch.inputs map:^id _Nullable(DEPortModel *_Nonnull portModel) {
      return @(portModel.identifier);
    }];
    XCTAssertTrue([expectedInputs isEqualToArray:inputsIds], @"Port shouldn't move");
  }

  // 2. Move a port up while in the middle
  {
    DEInsertionModel *im = insertionModelWithPatchWithInputs(@[
      portTagged(taggedPort1, DEIdentifierInvalid),
      portTagged(taggedPort2, DEIdentifierInvalid),
      portTagged(taggedPort3, DEIdentifierInvalid),
      portTagged(taggedPort4, DEIdentifierInvalid)
    ]);

    // Move 2nd port up.
    DEPatchInstance *patch = [im.patch findPatchWithIdentifier:patchID];
    im = [im modelByMovingPort:taggedPort2 forPatch:patch direction:DEPortMoveDirectionUp];
    patch = [im.patch findPatchWithIdentifier:patchID];

    // Port should be at the first position.
    NSArray *expectedInputs = @[ @(taggedPort2), @(taggedPort1), @(taggedPort3), @(taggedPort4) ];
    NSArray *inputsIds = [patch.inputs map:^id _Nullable(DEPortModel *_Nonnull portModel) {
      return @(portModel.identifier);
    }];
    XCTAssertTrue([expectedInputs isEqualToArray:inputsIds], @"Port should have moved up");
  }

  // 3. Move the first port up
  {
    DEInsertionModel *im = insertionModelWithPatchWithInputs(@[
      portTagged(taggedPort1, DEIdentifierInvalid),
      portTagged(taggedPort2, DEIdentifierInvalid),
      portTagged(taggedPort3, DEIdentifierInvalid),
      portTagged(taggedPort4, DEIdentifierInvalid)
    ]);

    // Move 1st port up.
    DEPatchInstance *patch = [im.patch findPatchWithIdentifier:patchID];
    im = [im modelByMovingPort:taggedPort1 forPatch:patch direction:DEPortMoveDirectionUp];
    patch = [im.patch findPatchWithIdentifier:patchID];

    // Port should be at the last position.
    NSArray *expectedInputs = @[ @(taggedPort2), @(taggedPort3), @(taggedPort4), @(taggedPort1) ];
    NSArray *inputsIds = [patch.inputs map:^id _Nullable(DEPortModel *_Nonnull portModel) {
      return @(portModel.identifier);
    }];
    XCTAssertTrue([expectedInputs isEqualToArray:inputsIds], @"Port should have moved to the last position");
  }

  // 4. Move a port down while in the middle
  {
    DEInsertionModel *im = insertionModelWithPatchWithInputs(@[
      portTagged(taggedPort1, DEIdentifierInvalid),
      portTagged(taggedPort2, DEIdentifierInvalid),
      portTagged(taggedPort3, DEIdentifierInvalid),
      portTagged(taggedPort4, DEIdentifierInvalid)
    ]);

    // Mmove 2nd port down.
    DEPatchInstance *patch = [im.patch findPatchWithIdentifier:patchID];
    im = [im modelByMovingPort:taggedPort2 forPatch:patch direction:DEPortMoveDirectionDown];
    patch = [im.patch findPatchWithIdentifier:patchID];

    // Port should be at the first position.
    NSArray *expectedInputs = @[ @(taggedPort1), @(taggedPort3), @(taggedPort2), @(taggedPort4) ];
    NSArray *inputsIds = [patch.inputs map:^id _Nullable(DEPortModel *_Nonnull portModel) {
      return @(portModel.identifier);
    }];
    XCTAssertTrue([expectedInputs isEqualToArray:inputsIds], @"Port should have moved down");
  }

  // 5. Move the last port down
  {
    DEInsertionModel *im = insertionModelWithPatchWithInputs(@[
      portTagged(taggedPort1, DEIdentifierInvalid),
      portTagged(taggedPort2, DEIdentifierInvalid),
      portTagged(taggedPort3, DEIdentifierInvalid),
      portTagged(taggedPort4, DEIdentifierInvalid)
    ]);

    // Move last port down.
    DEPatchInstance *patch = [im.patch findPatchWithIdentifier:patchID];
    im = [im modelByMovingPort:taggedPort4 forPatch:patch direction:DEPortMoveDirectionDown];
    patch = [im.patch findPatchWithIdentifier:patchID];

    // Port should be at the first position.
    NSArray *expectedInputs = @[ @(taggedPort4), @(taggedPort1), @(taggedPort2), @(taggedPort3) ];
    NSArray *inputsIds = [patch.inputs map:^id _Nullable(DEPortModel *_Nonnull portModel) {
      return @(portModel.identifier);
    }];
    XCTAssertTrue([expectedInputs isEqualToArray:inputsIds], @"Port should have moved to the first position");
  }

  // 6. Move a port to the bottom
  {
    DEInsertionModel *im = insertionModelWithPatchWithInputs(@[
      portTagged(taggedPort1, DEIdentifierInvalid),
      portTagged(taggedPort2, DEIdentifierInvalid),
      portTagged(taggedPort3, DEIdentifierInvalid),
      portTagged(taggedPort4, DEIdentifierInvalid)
    ]);

    // Move 1st port to the bottom.
    DEPatchInstance *patch = [im.patch findPatchWithIdentifier:patchID];
    im = [im modelByMovingPort:taggedPort1 forPatch:patch direction:DEPortMoveDirectionBottom];
    patch = [im.patch findPatchWithIdentifier:patchID];

    // Port should be at the last position.
    NSArray *expectedInputs = @[ @(taggedPort2), @(taggedPort3), @(taggedPort4), @(taggedPort1) ];
    NSArray *inputsIds = [patch.inputs map:^id _Nullable(DEPortModel *_Nonnull portModel) {
      return @(portModel.identifier);
    }];
    XCTAssertTrue([expectedInputs isEqualToArray:inputsIds], @"Port should have moved to the last position");
  }

  // 7. Move a port to the top
  {
    DEInsertionModel *im = insertionModelWithPatchWithInputs(@[
      portTagged(taggedPort1, DEIdentifierInvalid),
      portTagged(taggedPort2, DEIdentifierInvalid),
      portTagged(taggedPort3, DEIdentifierInvalid),
      portTagged(taggedPort4, DEIdentifierInvalid)
    ]);

    // Move 3rd port to the top.
    DEPatchInstance *patch = [im.patch findPatchWithIdentifier:patchID];
    im = [im modelByMovingPort:taggedPort3 forPatch:patch direction:DEPortMoveDirectionTop];
    patch = [im.patch findPatchWithIdentifier:patchID];

    // Port should be at the first position.
    NSArray *expectedInputs = @[ @(taggedPort3), @(taggedPort1), @(taggedPort2), @(taggedPort4) ];
    NSArray *inputsIds = [patch.inputs map:^id _Nullable(DEPortModel *_Nonnull portModel) {
      return @(portModel.identifier);
    }];
    XCTAssertTrue([expectedInputs isEqualToArray:inputsIds], @"Port should have moved to the first position");
  }

  // 8. Moving first port to the top
  {
    DEInsertionModel *im = insertionModelWithPatchWithInputs(@[
      portTagged(taggedPort1, DEIdentifierInvalid),
      portTagged(taggedPort2, DEIdentifierInvalid),
      portTagged(taggedPort3, DEIdentifierInvalid),
      portTagged(taggedPort4, DEIdentifierInvalid)
    ]);

    // Move 1st port to the top.
    DEPatchInstance *patch = [im.patch findPatchWithIdentifier:patchID];
    im = [im modelByMovingPort:taggedPort1 forPatch:patch direction:DEPortMoveDirectionTop];
    patch = [im.patch findPatchWithIdentifier:patchID];

    // Port should remain in place.
    NSArray *expectedInputs = @[ @(taggedPort1), @(taggedPort2), @(taggedPort3), @(taggedPort4) ];
    NSArray *inputsIds = [patch.inputs map:^id _Nullable(DEPortModel *_Nonnull portModel) {
      return @(portModel.identifier);
    }];
    XCTAssertTrue([expectedInputs isEqualToArray:inputsIds], @"There should be no changes");
  }

  // 9. Moving last port to the bottom
  {
    DEInsertionModel *im = insertionModelWithPatchWithInputs(@[
      portTagged(taggedPort1, DEIdentifierInvalid),
      portTagged(taggedPort2, DEIdentifierInvalid),
      portTagged(taggedPort3, DEIdentifierInvalid),
      portTagged(taggedPort4, DEIdentifierInvalid)
    ]);

    // Move the last port to the Bottom.
    DEPatchInstance *patch = [im.patch findPatchWithIdentifier:patchID];
    im = [im modelByMovingPort:taggedPort4 forPatch:patch direction:DEPortMoveDirectionBottom];
    patch = [im.patch findPatchWithIdentifier:patchID];

    // Port should remain in place.
    NSArray *expectedInputs = @[ @(taggedPort1), @(taggedPort2), @(taggedPort3), @(taggedPort4) ];
    NSArray *inputsIds = [patch.inputs map:^id _Nullable(DEPortModel *_Nonnull portModel) {
      return @(portModel.identifier);
    }];
    XCTAssertTrue([expectedInputs isEqualToArray:inputsIds], @"There should be no changes");
  }
}

@end
