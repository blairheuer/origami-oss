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

#import <cmath>

#import <XCTest/XCTest.h>

#import <EditorLib/DELayout.h>
#import <EditorLib/DEPatchLayoutInformation.h>
#import <EditorLib/DEPatchLayoutManager.h>
#import <GraphLib/DEPatchEditorView+AutoLayout.h>
#import <Model/DEConnectionModel.h>
#import <Model/DEPortEditorData.h>
#import <Model/DEPortModel.h>

#import "DELayoutTestUtils.h"

@interface DEPatchAutoLayoutTests : XCTestCase
@end

@implementation DEPatchAutoLayoutTests

- (void)assertValidLayout:(NSDictionary<NSNumber *, DEPatchLayoutInformation *> *)result
                selection:(NSDictionary<NSNumber *, DEPatchLayoutInformation *> *)selection
              connections:(NSArray<DEConnectionModel *> *)connections
                 comments:(NSMutableDictionary<NSNumber *, NSMutableSet<NSNumber *> *> *)comments
                   owners:(NSDictionary<NSNumber *, NSNumber *> *)owners
{
  XCTAssertNotNil(result);
  if (result == nil) {
    return;
  }
  XCTAssertEqualObjects([NSSet setWithArray:result.allKeys], [NSSet setWithArray:selection.allKeys]);
  NSDictionary<NSNumber *, DEPatchLayoutInformation *> *repeated =
    [[DEPatchLayoutManager new] autoLayoutPatches:selection
                                      connections:connections
                                  portOffsetsByID:@{}
            commentsToContainedPatchesAndComments:comments
                 patchToSmallestContainingComment:owners];
  XCTAssertNotNil(repeated);
  for (NSNumber *identifier in selection) {
    DEPatchLayoutInformation *information = result[identifier];
    XCTAssertTrue(std::isfinite(information.position.x));
    XCTAssertTrue(std::isfinite(information.position.y));
    XCTAssertTrue(std::isfinite(information.size.width));
    XCTAssertTrue(std::isfinite(information.size.height));
    DEAssertEqualPoints(information.position, repeated[identifier].position);
    if (comments[identifier] == nil) {
      XCTAssertTrue(CGSizeEqualToSize(information.size, selection[identifier].size));
      const CGRect frame =
        CGRectMake(information.position.x, information.position.y, information.size.width, information.size.height);
      for (NSNumber *other in selection) {
        if ([identifier compare:other] != NSOrderedAscending || comments[other] != nil) {
          continue;
        }
        DEPatchLayoutInformation *otherInformation = result[other];
        const CGRect otherFrame = CGRectMake(otherInformation.position.x,
                                             otherInformation.position.y,
                                             otherInformation.size.width,
                                             otherInformation.size.height);
        XCTAssertFalse(CGRectIntersectsRect(frame, otherFrame));
      }
    }
  }
  for (NSNumber *comment in comments) {
    DEPatchLayoutInformation *information = result[comment];
    const CGRect frame =
      CGRectMake(information.position.x, information.position.y, information.size.width, information.size.height);
    for (NSNumber *child in comments[comment]) {
      DEPatchLayoutInformation *childInformation = result[child];
      const CGRect childFrame = CGRectMake(childInformation.position.x,
                                           childInformation.position.y,
                                           childInformation.size.width,
                                           childInformation.size.height);
      XCTAssertTrue(CGRectContainsRect(frame, childFrame));
    }
  }
}

- (void)test_empty_selection
{
  NSDictionary *result = [[DEPatchLayoutManager new] autoLayoutPatches:@{}
                                                           connections:@[]
                                                       portOffsetsByID:@{}
                                 commentsToContainedPatchesAndComments:[NSMutableDictionary new]
                                      patchToSmallestContainingComment:@{}];
  XCTAssertNotNil(result);
  XCTAssertEqual(result.count, 0);
}

- (void)test_invalid_geometry
{
  DEPatchLayoutInformation *patch = [[DEPatchLayoutInformation alloc] initWithPosition:CGPointMake(NAN, 0)
                                                                                  size:CGSizeMake(20, 10)
                                                                                inputs:@[]
                                                                               outputs:@[]];
  NSDictionary *result = [[DEPatchLayoutManager new] autoLayoutPatches:@{@1 : patch}
                                                           connections:@[]
                                                       portOffsetsByID:@{}
                                 commentsToContainedPatchesAndComments:[NSMutableDictionary new]
                                      patchToSmallestContainingComment:@{}];
  XCTAssertNil(result);
}

// explanation of patch and port identifiers for readability
// patch identifier: numbered sequentially from 1 per test case
// port identifier: first digit correlates with patch identifier, second is 0 if input, 1 if output, third is index of input/output

#pragma mark - General tests

// A -> B -> C
- (void)test_basic_chain
{
  // things to reuse
  DETypeInfo *typeInfo = [[DETypeInfo alloc] initWithType:DEValueType::FLOAT
                                                  subtype:{.floatSubtype = DEValueSubtypeFloat::Generic}
                                             maximumValue:[DEValue valueWithFloat:1]
                                             minimumValue:[DEValue valueWithFloat:0]
                                        autoSentinelValue:nil
                                         dependencyVector:{}];
  DEPortEditorData *portEditorData = [DEPortEditorData defaultEditorData];
  DEValue *valueZero = [DEValue valueWithFloat:0];

  // PATCHES
  // patch A
  CGPoint patchAPosition = CGPointZero;
  CGSize patchASize = CGSizeMake(20, 10);
  NSMutableArray<DEPortModel *> *patchAInputs = [NSMutableArray new];
  NSMutableArray<DEPortModel *> *patchAOutputs = [NSMutableArray new];
  DEPortModel *patchAOutput = [[DEPortModel alloc] initWithName:nil
                                                     identifier:110
                                                            tag:110
                                                       typeInfo:typeInfo
                                                   defaultValue:valueZero
                                                     editorData:portEditorData
                                                   loopBehavior:DEPortLoopBehavior::InputLoop
                                                  virtualPortID:DEIdentifierInvalid];
  [patchAOutputs addObject:patchAOutput];
  DEPatchLayoutInformation *patchAInfo = [[DEPatchLayoutInformation alloc] initWithPosition:patchAPosition
                                                                                       size:patchASize
                                                                                     inputs:patchAInputs
                                                                                    outputs:patchAOutputs];
  DEIdentifier patchAIdentifier = 1;

  // patch B
  CGPoint patchBPosition = CGPointZero;
  CGSize patchBSize = CGSizeMake(20, 10);
  NSMutableArray<DEPortModel *> *patchBInputs = [NSMutableArray new];
  DEPortModel *patchBInput = [[DEPortModel alloc] initWithName:nil
                                                    identifier:200
                                                           tag:200
                                                      typeInfo:typeInfo
                                                  defaultValue:valueZero
                                                    editorData:portEditorData
                                                  loopBehavior:DEPortLoopBehavior::InputLoop
                                                 virtualPortID:DEIdentifierInvalid];
  [patchBInputs addObject:patchBInput];
  NSMutableArray<DEPortModel *> *patchBOutputs = [NSMutableArray new];
  DEPortModel *patchBOutput = [[DEPortModel alloc] initWithName:nil
                                                     identifier:210
                                                            tag:210
                                                       typeInfo:typeInfo
                                                   defaultValue:valueZero
                                                     editorData:portEditorData
                                                   loopBehavior:DEPortLoopBehavior::InputLoop
                                                  virtualPortID:DEIdentifierInvalid];
  [patchBOutputs addObject:patchBOutput];
  DEPatchLayoutInformation *patchBInfo = [[DEPatchLayoutInformation alloc] initWithPosition:patchBPosition
                                                                                       size:patchBSize
                                                                                     inputs:patchBInputs
                                                                                    outputs:patchBOutputs];
  DEIdentifier patchBIdentifier = 2;

  // patch C
  CGPoint patchCPosition = CGPointZero;
  CGSize patchCSize = CGSizeMake(20, 10);
  NSMutableArray<DEPortModel *> *patchCInputs = [NSMutableArray new];
  DEPortModel *patchCInput = [[DEPortModel alloc] initWithName:nil
                                                    identifier:300
                                                           tag:300
                                                      typeInfo:typeInfo
                                                  defaultValue:[DEValue valueWithFloat:0]
                                                    editorData:portEditorData
                                                  loopBehavior:DEPortLoopBehavior::InputLoop
                                                 virtualPortID:DEIdentifierInvalid];
  [patchCInputs addObject:patchCInput];
  NSMutableArray<DEPortModel *> *patchCOutputs = [NSMutableArray new];
  DEPatchLayoutInformation *patchCInfo = [[DEPatchLayoutInformation alloc] initWithPosition:patchCPosition
                                                                                       size:patchCSize
                                                                                     inputs:patchCInputs
                                                                                    outputs:patchCOutputs];
  DEIdentifier patchCIdentifier = 3;

  // CONNECTIONS
  NSMutableArray<DEConnectionModel *> *connections = [NSMutableArray new];
  // A to B
  DEConnectionModel *aToB = [[DEConnectionModel alloc] initWithFromPort:110
                                                              fromPatch:patchAIdentifier
                                                                 toPort:200
                                                                toPatch:patchBIdentifier];
  [connections addObject:aToB];
  // B to C
  DEConnectionModel *bToC = [[DEConnectionModel alloc] initWithFromPort:210
                                                              fromPatch:patchBIdentifier
                                                                 toPort:300
                                                                toPatch:patchCIdentifier];
  [connections addObject:bToC];

  // CALL AUTOLAYOUT
  DEPatchLayoutManager *patchLayoutManager = [DEPatchLayoutManager new];
  NSMutableDictionary<NSNumber *, DEPatchLayoutInformation *> *selectionAndInfo = [NSMutableDictionary new];
  selectionAndInfo[@(patchAIdentifier)] = patchAInfo;
  selectionAndInfo[@(patchBIdentifier)] = patchBInfo;
  selectionAndInfo[@(patchCIdentifier)] = patchCInfo;

  NSMutableDictionary<NSNumber *, NSMutableSet<NSNumber *> *> *commentsToContainedPatchesAndComments =
    [NSMutableDictionary new];
  NSDictionary<NSNumber *, NSNumber *> *patchToSmallestContainingComment = [NSDictionary new];
  NSDictionary<NSNumber *, DEPatchLayoutInformation *> *patchPositions =
    [patchLayoutManager autoLayoutPatches:selectionAndInfo
                                connections:[connections copy]
                            portOffsetsByID:@{}
      commentsToContainedPatchesAndComments:commentsToContainedPatchesAndComments
           patchToSmallestContainingComment:patchToSmallestContainingComment];

  [self assertValidLayout:patchPositions
                selection:selectionAndInfo
              connections:connections
                 comments:commentsToContainedPatchesAndComments
                   owners:patchToSmallestContainingComment];
  // CHECK RESULTS
  // patch A
  DEPatchLayoutInformation *patchALayout = patchPositions[@(patchAIdentifier)];
  CGPoint patchAFinalPosition = patchALayout.position;
  CGPoint patchAExpectedPosition = CGPointZero;
  DEAssertEqualPoints(patchAFinalPosition, patchAExpectedPosition);

  // patch B
  DEPatchLayoutInformation *patchBLayout = patchPositions[@(patchBIdentifier)];
  CGPoint patchBFinalPosition = patchBLayout.position;
  CGPoint patchBExpectedPosition = CGPointMake(22, 0);
  DEAssertEqualPoints(patchBFinalPosition, patchBExpectedPosition);

  // patch C
  DEPatchLayoutInformation *patchCLayout = patchPositions[@(patchCIdentifier)];
  CGPoint patchCFinalPosition = patchCLayout.position;
  CGPoint patchCExpectedPosition = CGPointMake(44, 0);
  DEAssertEqualPoints(patchCFinalPosition, patchCExpectedPosition);

  NSDictionary<NSNumber *, NSValue *> *offsets = @{
    @110 : [NSValue valueWithPoint:CGPointMake(20, 2)],
    @200 : [NSValue valueWithPoint:CGPointMake(0, 2)],
    @210 : [NSValue valueWithPoint:CGPointMake(20, 2)],
    @300 : [NSValue valueWithPoint:CGPointMake(0, 2)],
  };
  NSDictionary<NSNumber *, DEPatchLayoutInformation *> *fixedPortPositions =
    [patchLayoutManager autoLayoutPatches:selectionAndInfo
                                connections:connections
                            portOffsetsByID:offsets
      commentsToContainedPatchesAndComments:commentsToContainedPatchesAndComments
           patchToSmallestContainingComment:patchToSmallestContainingComment];
  XCTAssertNotNil(fixedPortPositions);
  XCTAssertEqual(fixedPortPositions.count, 3);
  DEAssertEqualPoints(fixedPortPositions[@1].position, patchAExpectedPosition);
  DEAssertEqualPoints(fixedPortPositions[@2].position, patchBExpectedPosition);
  DEAssertEqualPoints(fixedPortPositions[@3].position, patchCExpectedPosition);
}

/* clang-format off */
// A -> B1 -> C1
//   -> B2 -> C2
/* clang-format on */
- (void)test_split_chain_simple
{
  // things to reuse
  DETypeInfo *typeInfo = [[DETypeInfo alloc] initWithType:DEValueType::FLOAT
                                                  subtype:{.floatSubtype = DEValueSubtypeFloat::Generic}
                                             maximumValue:[DEValue valueWithFloat:1]
                                             minimumValue:[DEValue valueWithFloat:0]
                                        autoSentinelValue:nil
                                         dependencyVector:{}];
  DEPortEditorData *portEditorData = [DEPortEditorData defaultEditorData];
  DEValue *valueZero = [DEValue valueWithFloat:0];

  // PATCHES
  // patch A
  CGPoint patchAPosition = CGPointZero;
  CGSize patchASize = CGSizeMake(20, 10);
  NSMutableArray<DEPortModel *> *patchAInputs = [NSMutableArray new];
  NSMutableArray<DEPortModel *> *patchAOutputs = [NSMutableArray new];
  DEPortModel *patchAOutput = [[DEPortModel alloc] initWithName:nil
                                                     identifier:110
                                                            tag:110
                                                       typeInfo:typeInfo
                                                   defaultValue:valueZero
                                                     editorData:portEditorData
                                                   loopBehavior:DEPortLoopBehavior::InputLoop
                                                  virtualPortID:DEIdentifierInvalid];
  [patchAOutputs addObject:patchAOutput];
  DEPatchLayoutInformation *patchAInfo = [[DEPatchLayoutInformation alloc] initWithPosition:patchAPosition
                                                                                       size:patchASize
                                                                                     inputs:patchAInputs
                                                                                    outputs:patchAOutputs];
  DEIdentifier patchAIdentifier = 1;

  // patch B1
  CGPoint patchB1Position = CGPointZero;
  CGSize patchB1Size = CGSizeMake(20, 10);
  NSMutableArray<DEPortModel *> *patchB1Inputs = [NSMutableArray new];
  DEPortModel *patchB1Input = [[DEPortModel alloc] initWithName:nil
                                                     identifier:200
                                                            tag:200
                                                       typeInfo:typeInfo
                                                   defaultValue:valueZero
                                                     editorData:portEditorData
                                                   loopBehavior:DEPortLoopBehavior::InputLoop
                                                  virtualPortID:DEIdentifierInvalid];
  [patchB1Inputs addObject:patchB1Input];
  NSMutableArray<DEPortModel *> *patchB1Outputs = [NSMutableArray new];
  DEPortModel *patchB1Output = [[DEPortModel alloc] initWithName:nil
                                                      identifier:210
                                                             tag:210
                                                        typeInfo:typeInfo
                                                    defaultValue:valueZero
                                                      editorData:portEditorData
                                                    loopBehavior:DEPortLoopBehavior::InputLoop
                                                   virtualPortID:DEIdentifierInvalid];
  [patchB1Outputs addObject:patchB1Output];
  DEPatchLayoutInformation *patchB1Info = [[DEPatchLayoutInformation alloc] initWithPosition:patchB1Position
                                                                                        size:patchB1Size
                                                                                      inputs:patchB1Inputs
                                                                                     outputs:patchB1Outputs];
  DEIdentifier patchB1Identifier = 2;

  // patch B2
  CGPoint patchB2Position = CGPointZero;
  CGSize patchB2Size = CGSizeMake(20, 10);
  NSMutableArray<DEPortModel *> *patchB2Inputs = [NSMutableArray new];
  DEPortModel *patchB2Input = [[DEPortModel alloc] initWithName:nil
                                                     identifier:300
                                                            tag:300
                                                       typeInfo:typeInfo
                                                   defaultValue:valueZero
                                                     editorData:portEditorData
                                                   loopBehavior:DEPortLoopBehavior::InputLoop
                                                  virtualPortID:DEIdentifierInvalid];
  [patchB2Inputs addObject:patchB2Input];
  NSMutableArray<DEPortModel *> *patchB2Outputs = [NSMutableArray new];
  DEPortModel *patchB2Output = [[DEPortModel alloc] initWithName:nil
                                                      identifier:310
                                                             tag:310
                                                        typeInfo:typeInfo
                                                    defaultValue:valueZero
                                                      editorData:portEditorData
                                                    loopBehavior:DEPortLoopBehavior::InputLoop
                                                   virtualPortID:DEIdentifierInvalid];
  [patchB2Outputs addObject:patchB2Output];
  DEPatchLayoutInformation *patchB2Info = [[DEPatchLayoutInformation alloc] initWithPosition:patchB2Position
                                                                                        size:patchB2Size
                                                                                      inputs:patchB2Inputs
                                                                                     outputs:patchB2Outputs];
  DEIdentifier patchB2Identifier = 3;

  // patch C1
  CGPoint patchC1Position = CGPointZero;
  CGSize patchC1Size = CGSizeMake(20, 10);
  NSMutableArray<DEPortModel *> *patchC1Inputs = [NSMutableArray new];
  DEPortModel *patchC1Input = [[DEPortModel alloc] initWithName:nil
                                                     identifier:400
                                                            tag:400
                                                       typeInfo:typeInfo
                                                   defaultValue:[DEValue valueWithFloat:0]
                                                     editorData:portEditorData
                                                   loopBehavior:DEPortLoopBehavior::InputLoop
                                                  virtualPortID:DEIdentifierInvalid];
  [patchC1Inputs addObject:patchC1Input];
  NSMutableArray<DEPortModel *> *patchC1Outputs = [NSMutableArray new];
  DEPatchLayoutInformation *patchC1Info = [[DEPatchLayoutInformation alloc] initWithPosition:patchC1Position
                                                                                        size:patchC1Size
                                                                                      inputs:patchC1Inputs
                                                                                     outputs:patchC1Outputs];
  DEIdentifier patchC1Identifier = 4;

  // patch C2
  CGPoint patchC2Position = CGPointZero;
  CGSize patchC2Size = CGSizeMake(20, 10);
  NSMutableArray<DEPortModel *> *patchC2Inputs = [NSMutableArray new];
  DEPortModel *patchC2Input = [[DEPortModel alloc] initWithName:nil
                                                     identifier:500
                                                            tag:500
                                                       typeInfo:typeInfo
                                                   defaultValue:[DEValue valueWithFloat:0]
                                                     editorData:portEditorData
                                                   loopBehavior:DEPortLoopBehavior::InputLoop
                                                  virtualPortID:DEIdentifierInvalid];
  [patchC2Inputs addObject:patchC2Input];
  NSMutableArray<DEPortModel *> *patchC2Outputs = [NSMutableArray new];
  DEPatchLayoutInformation *patchC2Info = [[DEPatchLayoutInformation alloc] initWithPosition:patchC2Position
                                                                                        size:patchC2Size
                                                                                      inputs:patchC2Inputs
                                                                                     outputs:patchC2Outputs];
  DEIdentifier patchC2Identifier = 5;

  // CONNECTIONS
  NSMutableArray<DEConnectionModel *> *connections = [NSMutableArray new];
  // A to B1
  DEConnectionModel *aToB1 = [[DEConnectionModel alloc] initWithFromPort:110
                                                               fromPatch:patchAIdentifier
                                                                  toPort:200
                                                                 toPatch:patchB1Identifier];
  [connections addObject:aToB1];
  // A to B2
  DEConnectionModel *aToB2 = [[DEConnectionModel alloc] initWithFromPort:110
                                                               fromPatch:patchAIdentifier
                                                                  toPort:300
                                                                 toPatch:patchB2Identifier];
  [connections addObject:aToB2];
  // B1 to C1
  DEConnectionModel *b1ToC1 = [[DEConnectionModel alloc] initWithFromPort:210
                                                                fromPatch:patchB1Identifier
                                                                   toPort:400
                                                                  toPatch:patchC1Identifier];
  [connections addObject:b1ToC1];
  // B2 to C2
  DEConnectionModel *b2ToC2 = [[DEConnectionModel alloc] initWithFromPort:310
                                                                fromPatch:patchB2Identifier
                                                                   toPort:500
                                                                  toPatch:patchC2Identifier];
  [connections addObject:b2ToC2];

  // CALL AUTOLAYOUT
  DEPatchLayoutManager *patchLayoutManager = [DEPatchLayoutManager new];
  NSMutableDictionary<NSNumber *, DEPatchLayoutInformation *> *selectionAndInfo = [NSMutableDictionary new];
  selectionAndInfo[@(patchAIdentifier)] = patchAInfo;
  selectionAndInfo[@(patchB1Identifier)] = patchB1Info;
  selectionAndInfo[@(patchB2Identifier)] = patchB2Info;
  selectionAndInfo[@(patchC1Identifier)] = patchC1Info;
  selectionAndInfo[@(patchC2Identifier)] = patchC2Info;

  NSMutableDictionary<NSNumber *, NSMutableSet<NSNumber *> *> *commentsToContainedPatchesAndComments =
    [NSMutableDictionary new];
  NSDictionary<NSNumber *, NSNumber *> *patchToSmallestContainingComment = [NSDictionary new];
  NSDictionary<NSNumber *, DEPatchLayoutInformation *> *patchPositions =
    [patchLayoutManager autoLayoutPatches:selectionAndInfo
                                connections:[connections copy]
                            portOffsetsByID:@{}
      commentsToContainedPatchesAndComments:commentsToContainedPatchesAndComments
           patchToSmallestContainingComment:patchToSmallestContainingComment];

  [self assertValidLayout:patchPositions
                selection:selectionAndInfo
              connections:connections
                 comments:commentsToContainedPatchesAndComments
                   owners:patchToSmallestContainingComment];
}

/* clang-format off */
// A -> B1 -> C1 -> D
//         -> C2
//   -> B2 -> C3
/* clang-format on */
- (void)test_split_chain_complex
{
  // things to reuse
  DETypeInfo *typeInfo = [[DETypeInfo alloc] initWithType:DEValueType::FLOAT
                                                  subtype:{.floatSubtype = DEValueSubtypeFloat::Generic}
                                             maximumValue:[DEValue valueWithFloat:1]
                                             minimumValue:[DEValue valueWithFloat:0]
                                        autoSentinelValue:nil
                                         dependencyVector:{}];
  DEPortEditorData *portEditorData = [DEPortEditorData defaultEditorData];
  DEValue *valueZero = [DEValue valueWithFloat:0];

  // PATCHES
  // patch A
  CGPoint patchAPosition = CGPointZero;
  CGSize patchASize = CGSizeMake(20, 10);
  NSMutableArray<DEPortModel *> *patchAInputs = [NSMutableArray new];
  NSMutableArray<DEPortModel *> *patchAOutputs = [NSMutableArray new];
  DEPortModel *patchAOutput = [[DEPortModel alloc] initWithName:nil
                                                     identifier:110
                                                            tag:110
                                                       typeInfo:typeInfo
                                                   defaultValue:valueZero
                                                     editorData:portEditorData
                                                   loopBehavior:DEPortLoopBehavior::InputLoop
                                                  virtualPortID:DEIdentifierInvalid];
  [patchAOutputs addObject:patchAOutput];
  DEPatchLayoutInformation *patchAInfo = [[DEPatchLayoutInformation alloc] initWithPosition:patchAPosition
                                                                                       size:patchASize
                                                                                     inputs:patchAInputs
                                                                                    outputs:patchAOutputs];
  DEIdentifier patchAIdentifier = 1;

  // patch B1
  CGPoint patchB1Position = CGPointZero;
  CGSize patchB1Size = CGSizeMake(20, 10);
  NSMutableArray<DEPortModel *> *patchB1Inputs = [NSMutableArray new];
  DEPortModel *patchB1Input = [[DEPortModel alloc] initWithName:nil
                                                     identifier:200
                                                            tag:200
                                                       typeInfo:typeInfo
                                                   defaultValue:valueZero
                                                     editorData:portEditorData
                                                   loopBehavior:DEPortLoopBehavior::InputLoop
                                                  virtualPortID:DEIdentifierInvalid];
  [patchB1Inputs addObject:patchB1Input];
  NSMutableArray<DEPortModel *> *patchB1Outputs = [NSMutableArray new];
  DEPortModel *patchB1Output = [[DEPortModel alloc] initWithName:nil
                                                      identifier:210
                                                             tag:210
                                                        typeInfo:typeInfo
                                                    defaultValue:valueZero
                                                      editorData:portEditorData
                                                    loopBehavior:DEPortLoopBehavior::InputLoop
                                                   virtualPortID:DEIdentifierInvalid];
  [patchB1Outputs addObject:patchB1Output];
  DEPatchLayoutInformation *patchB1Info = [[DEPatchLayoutInformation alloc] initWithPosition:patchB1Position
                                                                                        size:patchB1Size
                                                                                      inputs:patchB1Inputs
                                                                                     outputs:patchB1Outputs];
  DEIdentifier patchB1Identifier = 2;

  // patch B2
  CGPoint patchB2Position = CGPointZero;
  CGSize patchB2Size = CGSizeMake(20, 10);
  NSMutableArray<DEPortModel *> *patchB2Inputs = [NSMutableArray new];
  DEPortModel *patchB2Input = [[DEPortModel alloc] initWithName:nil
                                                     identifier:300
                                                            tag:300
                                                       typeInfo:typeInfo
                                                   defaultValue:valueZero
                                                     editorData:portEditorData
                                                   loopBehavior:DEPortLoopBehavior::InputLoop
                                                  virtualPortID:DEIdentifierInvalid];
  [patchB2Inputs addObject:patchB2Input];
  NSMutableArray<DEPortModel *> *patchB2Outputs = [NSMutableArray new];
  DEPortModel *patchB2Output = [[DEPortModel alloc] initWithName:nil
                                                      identifier:310
                                                             tag:310
                                                        typeInfo:typeInfo
                                                    defaultValue:valueZero
                                                      editorData:portEditorData
                                                    loopBehavior:DEPortLoopBehavior::InputLoop
                                                   virtualPortID:DEIdentifierInvalid];
  [patchB2Outputs addObject:patchB2Output];
  DEPatchLayoutInformation *patchB2Info = [[DEPatchLayoutInformation alloc] initWithPosition:patchB2Position
                                                                                        size:patchB2Size
                                                                                      inputs:patchB2Inputs
                                                                                     outputs:patchB2Outputs];
  DEIdentifier patchB2Identifier = 3;

  // patch C1
  CGPoint patchC1Position = CGPointZero;
  CGSize patchC1Size = CGSizeMake(20, 10);
  NSMutableArray<DEPortModel *> *patchC1Inputs = [NSMutableArray new];
  DEPortModel *patchC1Input = [[DEPortModel alloc] initWithName:nil
                                                     identifier:400
                                                            tag:400
                                                       typeInfo:typeInfo
                                                   defaultValue:[DEValue valueWithFloat:0]
                                                     editorData:portEditorData
                                                   loopBehavior:DEPortLoopBehavior::InputLoop
                                                  virtualPortID:DEIdentifierInvalid];
  [patchC1Inputs addObject:patchC1Input];
  NSMutableArray<DEPortModel *> *patchC1Outputs = [NSMutableArray new];
  DEPortModel *patchC1Output = [[DEPortModel alloc] initWithName:nil
                                                      identifier:410
                                                             tag:410
                                                        typeInfo:typeInfo
                                                    defaultValue:[DEValue valueWithFloat:0]
                                                      editorData:portEditorData
                                                    loopBehavior:DEPortLoopBehavior::InputLoop
                                                   virtualPortID:DEIdentifierInvalid];
  [patchC1Outputs addObject:patchC1Output];
  DEPatchLayoutInformation *patchC1Info = [[DEPatchLayoutInformation alloc] initWithPosition:patchC1Position
                                                                                        size:patchC1Size
                                                                                      inputs:patchC1Inputs
                                                                                     outputs:patchC1Outputs];
  DEIdentifier patchC1Identifier = 4;

  // patch C2
  CGPoint patchC2Position = CGPointZero;
  CGSize patchC2Size = CGSizeMake(20, 10);
  NSMutableArray<DEPortModel *> *patchC2Inputs = [NSMutableArray new];
  DEPortModel *patchC2Input = [[DEPortModel alloc] initWithName:nil
                                                     identifier:500
                                                            tag:500
                                                       typeInfo:typeInfo
                                                   defaultValue:[DEValue valueWithFloat:0]
                                                     editorData:portEditorData
                                                   loopBehavior:DEPortLoopBehavior::InputLoop
                                                  virtualPortID:DEIdentifierInvalid];
  [patchC2Inputs addObject:patchC2Input];
  NSMutableArray<DEPortModel *> *patchC2Outputs = [NSMutableArray new];
  DEPatchLayoutInformation *patchC2Info = [[DEPatchLayoutInformation alloc] initWithPosition:patchC2Position
                                                                                        size:patchC2Size
                                                                                      inputs:patchC2Inputs
                                                                                     outputs:patchC2Outputs];
  DEIdentifier patchC2Identifier = 5;

  // patch C3
  CGPoint patchC3Position = CGPointZero;
  CGSize patchC3Size = CGSizeMake(20, 10);
  NSMutableArray<DEPortModel *> *patchC3Inputs = [NSMutableArray new];
  DEPortModel *patchC3Input = [[DEPortModel alloc] initWithName:nil
                                                     identifier:600
                                                            tag:600
                                                       typeInfo:typeInfo
                                                   defaultValue:[DEValue valueWithFloat:0]
                                                     editorData:portEditorData
                                                   loopBehavior:DEPortLoopBehavior::InputLoop
                                                  virtualPortID:DEIdentifierInvalid];
  [patchC3Inputs addObject:patchC3Input];
  NSMutableArray<DEPortModel *> *patchC3Outputs = [NSMutableArray new];
  DEPatchLayoutInformation *patchC3Info = [[DEPatchLayoutInformation alloc] initWithPosition:patchC3Position
                                                                                        size:patchC3Size
                                                                                      inputs:patchC3Inputs
                                                                                     outputs:patchC3Outputs];
  DEIdentifier patchC3Identifier = 6;

  // patch D
  CGPoint patchDPosition = CGPointZero;
  CGSize patchDSize = CGSizeMake(20, 10);
  NSMutableArray<DEPortModel *> *patchDInputs = [NSMutableArray new];
  DEPortModel *patchDInput = [[DEPortModel alloc] initWithName:nil
                                                    identifier:700
                                                           tag:700
                                                      typeInfo:typeInfo
                                                  defaultValue:valueZero
                                                    editorData:portEditorData
                                                  loopBehavior:DEPortLoopBehavior::InputLoop
                                                 virtualPortID:DEIdentifierInvalid];
  [patchDInputs addObject:patchDInput];
  NSMutableArray<DEPortModel *> *patchDOutputs = [NSMutableArray new];
  DEPatchLayoutInformation *patchDInfo = [[DEPatchLayoutInformation alloc] initWithPosition:patchDPosition
                                                                                       size:patchDSize
                                                                                     inputs:patchDInputs
                                                                                    outputs:patchDOutputs];
  DEIdentifier patchDIdentifier = 7;

  // CONNECTIONS
  NSMutableArray<DEConnectionModel *> *connections = [NSMutableArray new];
  // A to B1
  DEConnectionModel *aToB1 = [[DEConnectionModel alloc] initWithFromPort:110
                                                               fromPatch:patchAIdentifier
                                                                  toPort:200
                                                                 toPatch:patchB1Identifier];
  [connections addObject:aToB1];
  // A to B2
  DEConnectionModel *aToB2 = [[DEConnectionModel alloc] initWithFromPort:110
                                                               fromPatch:patchAIdentifier
                                                                  toPort:300
                                                                 toPatch:patchB2Identifier];
  [connections addObject:aToB2];
  // B1 to C1
  DEConnectionModel *b1ToC1 = [[DEConnectionModel alloc] initWithFromPort:210
                                                                fromPatch:patchB1Identifier
                                                                   toPort:400
                                                                  toPatch:patchC1Identifier];
  [connections addObject:b1ToC1];
  // B1 to C2
  DEConnectionModel *b1ToC2 = [[DEConnectionModel alloc] initWithFromPort:210
                                                                fromPatch:patchB1Identifier
                                                                   toPort:500
                                                                  toPatch:patchC2Identifier];
  [connections addObject:b1ToC2];
  // B2 to C3
  DEConnectionModel *b2ToC3 = [[DEConnectionModel alloc] initWithFromPort:310
                                                                fromPatch:patchB2Identifier
                                                                   toPort:600
                                                                  toPatch:patchC3Identifier];
  [connections addObject:b2ToC3];
  // C1 to D
  DEConnectionModel *c1ToD = [[DEConnectionModel alloc] initWithFromPort:410
                                                               fromPatch:patchC1Identifier
                                                                  toPort:700
                                                                 toPatch:patchDIdentifier];
  [connections addObject:c1ToD];

  // CALL AUTOLAYOUT
  DEPatchLayoutManager *patchLayoutManager = [DEPatchLayoutManager new];
  NSMutableDictionary<NSNumber *, DEPatchLayoutInformation *> *selectionAndInfo = [NSMutableDictionary new];
  selectionAndInfo[@(patchAIdentifier)] = patchAInfo;
  selectionAndInfo[@(patchB1Identifier)] = patchB1Info;
  selectionAndInfo[@(patchB2Identifier)] = patchB2Info;
  selectionAndInfo[@(patchC1Identifier)] = patchC1Info;
  selectionAndInfo[@(patchC2Identifier)] = patchC2Info;
  selectionAndInfo[@(patchC3Identifier)] = patchC3Info;
  selectionAndInfo[@(patchDIdentifier)] = patchDInfo;

  NSMutableDictionary<NSNumber *, NSMutableSet<NSNumber *> *> *commentsToContainedPatchesAndComments =
    [NSMutableDictionary new];
  NSDictionary<NSNumber *, NSNumber *> *patchToSmallestContainingComment = [NSDictionary new];
  NSDictionary<NSNumber *, DEPatchLayoutInformation *> *patchPositions =
    [patchLayoutManager autoLayoutPatches:selectionAndInfo
                                connections:[connections copy]
                            portOffsetsByID:@{}
      commentsToContainedPatchesAndComments:commentsToContainedPatchesAndComments
           patchToSmallestContainingComment:patchToSmallestContainingComment];

  [self assertValidLayout:patchPositions
                selection:selectionAndInfo
              connections:connections
                 comments:commentsToContainedPatchesAndComments
                   owners:patchToSmallestContainingComment];
}

/* clang-format off */
// A -> B1 -> C
//   -> B2 ->
/* clang-format on */
- (void)test_forward_loop
{
  // things to reuse
  DETypeInfo *typeInfo = [[DETypeInfo alloc] initWithType:DEValueType::FLOAT
                                                  subtype:{.floatSubtype = DEValueSubtypeFloat::Generic}
                                             maximumValue:[DEValue valueWithFloat:1]
                                             minimumValue:[DEValue valueWithFloat:0]
                                        autoSentinelValue:nil
                                         dependencyVector:{}];
  DEPortEditorData *portEditorData = [DEPortEditorData defaultEditorData];
  DEValue *valueZero = [DEValue valueWithFloat:0];

  // PATCHES
  // patch A
  CGPoint patchAPosition = CGPointZero;
  CGSize patchASize = CGSizeMake(20, 10);
  NSMutableArray<DEPortModel *> *patchAInputs = [NSMutableArray new];
  NSMutableArray<DEPortModel *> *patchAOutputs = [NSMutableArray new];
  DEPortModel *patchAOutput = [[DEPortModel alloc] initWithName:nil
                                                     identifier:110
                                                            tag:110
                                                       typeInfo:typeInfo
                                                   defaultValue:valueZero
                                                     editorData:portEditorData
                                                   loopBehavior:DEPortLoopBehavior::InputLoop
                                                  virtualPortID:DEIdentifierInvalid];
  [patchAOutputs addObject:patchAOutput];
  DEPatchLayoutInformation *patchAInfo = [[DEPatchLayoutInformation alloc] initWithPosition:patchAPosition
                                                                                       size:patchASize
                                                                                     inputs:patchAInputs
                                                                                    outputs:patchAOutputs];
  DEIdentifier patchAIdentifier = 1;

  // patch B1
  CGPoint patchB1Position = CGPointZero;
  CGSize patchB1Size = CGSizeMake(20, 10);
  NSMutableArray<DEPortModel *> *patchB1Inputs = [NSMutableArray new];
  DEPortModel *patchB1Input = [[DEPortModel alloc] initWithName:nil
                                                     identifier:200
                                                            tag:200
                                                       typeInfo:typeInfo
                                                   defaultValue:valueZero
                                                     editorData:portEditorData
                                                   loopBehavior:DEPortLoopBehavior::InputLoop
                                                  virtualPortID:DEIdentifierInvalid];
  [patchB1Inputs addObject:patchB1Input];
  NSMutableArray<DEPortModel *> *patchB1Outputs = [NSMutableArray new];
  DEPortModel *patchB1Output = [[DEPortModel alloc] initWithName:nil
                                                      identifier:210
                                                             tag:210
                                                        typeInfo:typeInfo
                                                    defaultValue:valueZero
                                                      editorData:portEditorData
                                                    loopBehavior:DEPortLoopBehavior::InputLoop
                                                   virtualPortID:DEIdentifierInvalid];
  [patchB1Outputs addObject:patchB1Output];
  DEPatchLayoutInformation *patchB1Info = [[DEPatchLayoutInformation alloc] initWithPosition:patchB1Position
                                                                                        size:patchB1Size
                                                                                      inputs:patchB1Inputs
                                                                                     outputs:patchB1Outputs];
  DEIdentifier patchB1Identifier = 2;

  // patch B2
  CGPoint patchB2Position = CGPointZero;
  CGSize patchB2Size = CGSizeMake(20, 10);
  NSMutableArray<DEPortModel *> *patchB2Inputs = [NSMutableArray new];
  DEPortModel *patchB2Input = [[DEPortModel alloc] initWithName:nil
                                                     identifier:300
                                                            tag:300
                                                       typeInfo:typeInfo
                                                   defaultValue:valueZero
                                                     editorData:portEditorData
                                                   loopBehavior:DEPortLoopBehavior::InputLoop
                                                  virtualPortID:DEIdentifierInvalid];
  [patchB2Inputs addObject:patchB2Input];
  NSMutableArray<DEPortModel *> *patchB2Outputs = [NSMutableArray new];
  DEPortModel *patchB2Output = [[DEPortModel alloc] initWithName:nil
                                                      identifier:310
                                                             tag:310
                                                        typeInfo:typeInfo
                                                    defaultValue:valueZero
                                                      editorData:portEditorData
                                                    loopBehavior:DEPortLoopBehavior::InputLoop
                                                   virtualPortID:DEIdentifierInvalid];
  [patchB2Outputs addObject:patchB2Output];
  DEPatchLayoutInformation *patchB2Info = [[DEPatchLayoutInformation alloc] initWithPosition:patchB2Position
                                                                                        size:patchB2Size
                                                                                      inputs:patchB2Inputs
                                                                                     outputs:patchB2Outputs];
  DEIdentifier patchB2Identifier = 3;

  // patch C
  CGPoint patchCPosition = CGPointZero;
  CGSize patchCSize = CGSizeMake(20, 10);
  NSMutableArray<DEPortModel *> *patchCInputs = [NSMutableArray new];
  DEPortModel *patchCInput = [[DEPortModel alloc] initWithName:nil
                                                    identifier:400
                                                           tag:400
                                                      typeInfo:typeInfo
                                                  defaultValue:[DEValue valueWithFloat:0]
                                                    editorData:portEditorData
                                                  loopBehavior:DEPortLoopBehavior::InputLoop
                                                 virtualPortID:DEIdentifierInvalid];
  [patchCInputs addObject:patchCInput];
  NSMutableArray<DEPortModel *> *patchCOutputs = [NSMutableArray new];
  DEPatchLayoutInformation *patchCInfo = [[DEPatchLayoutInformation alloc] initWithPosition:patchCPosition
                                                                                       size:patchCSize
                                                                                     inputs:patchCInputs
                                                                                    outputs:patchCOutputs];
  DEIdentifier patchCIdentifier = 4;

  // CONNECTIONS
  NSMutableArray<DEConnectionModel *> *connections = [NSMutableArray new];
  // A to B1
  DEConnectionModel *aToB1 = [[DEConnectionModel alloc] initWithFromPort:110
                                                               fromPatch:patchAIdentifier
                                                                  toPort:200
                                                                 toPatch:patchB1Identifier];
  [connections addObject:aToB1];
  // A to B2
  DEConnectionModel *aToB2 = [[DEConnectionModel alloc] initWithFromPort:110
                                                               fromPatch:patchAIdentifier
                                                                  toPort:300
                                                                 toPatch:patchB2Identifier];
  [connections addObject:aToB2];
  // B1 to C
  DEConnectionModel *b1ToC = [[DEConnectionModel alloc] initWithFromPort:210
                                                               fromPatch:patchB1Identifier
                                                                  toPort:400
                                                                 toPatch:patchCIdentifier];
  [connections addObject:b1ToC];
  // B2 to C
  DEConnectionModel *b2ToC = [[DEConnectionModel alloc] initWithFromPort:310
                                                               fromPatch:patchB2Identifier
                                                                  toPort:400
                                                                 toPatch:patchCIdentifier];
  [connections addObject:b2ToC];

  // CALL AUTOLAYOUT
  DEPatchLayoutManager *patchLayoutManager = [DEPatchLayoutManager new];
  NSMutableDictionary<NSNumber *, DEPatchLayoutInformation *> *selectionAndInfo = [NSMutableDictionary new];
  selectionAndInfo[@(patchAIdentifier)] = patchAInfo;
  selectionAndInfo[@(patchB1Identifier)] = patchB1Info;
  selectionAndInfo[@(patchB2Identifier)] = patchB2Info;
  selectionAndInfo[@(patchCIdentifier)] = patchCInfo;

  NSMutableDictionary<NSNumber *, NSMutableSet<NSNumber *> *> *commentsToContainedPatchesAndComments =
    [NSMutableDictionary new];
  NSDictionary<NSNumber *, NSNumber *> *patchToSmallestContainingComment = [NSDictionary new];
  NSDictionary<NSNumber *, DEPatchLayoutInformation *> *patchPositions =
    [patchLayoutManager autoLayoutPatches:selectionAndInfo
                                connections:[connections copy]
                            portOffsetsByID:@{}
      commentsToContainedPatchesAndComments:commentsToContainedPatchesAndComments
           patchToSmallestContainingComment:patchToSmallestContainingComment];

  [self assertValidLayout:patchPositions
                selection:selectionAndInfo
              connections:connections
                 comments:commentsToContainedPatchesAndComments
                   owners:patchToSmallestContainingComment];
}

// A -> B -> C -> B
- (void)test_single_backward_loop
{
  // things to reuse
  DETypeInfo *typeInfo = [[DETypeInfo alloc] initWithType:DEValueType::FLOAT
                                                  subtype:{.floatSubtype = DEValueSubtypeFloat::Generic}
                                             maximumValue:[DEValue valueWithFloat:1]
                                             minimumValue:[DEValue valueWithFloat:0]
                                        autoSentinelValue:nil
                                         dependencyVector:{}];
  DEPortEditorData *portEditorData = [DEPortEditorData defaultEditorData];
  DEValue *valueZero = [DEValue valueWithFloat:0];

  // PATCHES
  // patch A
  CGPoint patchAPosition = CGPointZero;
  CGSize patchASize = CGSizeMake(20, 10);
  NSMutableArray<DEPortModel *> *patchAInputs = [NSMutableArray new];
  NSMutableArray<DEPortModel *> *patchAOutputs = [NSMutableArray new];
  DEPortModel *patchAOutput = [[DEPortModel alloc] initWithName:nil
                                                     identifier:110
                                                            tag:110
                                                       typeInfo:typeInfo
                                                   defaultValue:valueZero
                                                     editorData:portEditorData
                                                   loopBehavior:DEPortLoopBehavior::InputLoop
                                                  virtualPortID:DEIdentifierInvalid];
  [patchAOutputs addObject:patchAOutput];
  DEPatchLayoutInformation *patchAInfo = [[DEPatchLayoutInformation alloc] initWithPosition:patchAPosition
                                                                                       size:patchASize
                                                                                     inputs:patchAInputs
                                                                                    outputs:patchAOutputs];
  DEIdentifier patchAIdentifier = 1;

  // patch B
  CGPoint patchBPosition = CGPointZero;
  CGSize patchBSize = CGSizeMake(20, 10);
  NSMutableArray<DEPortModel *> *patchBInputs = [NSMutableArray new];
  DEPortModel *patchBInput = [[DEPortModel alloc] initWithName:nil
                                                    identifier:200
                                                           tag:200
                                                      typeInfo:typeInfo
                                                  defaultValue:valueZero
                                                    editorData:portEditorData
                                                  loopBehavior:DEPortLoopBehavior::InputLoop
                                                 virtualPortID:DEIdentifierInvalid];
  [patchBInputs addObject:patchBInput];
  DEPortModel *patchBInput2 = [[DEPortModel alloc] initWithName:nil
                                                     identifier:201
                                                            tag:201
                                                       typeInfo:typeInfo
                                                   defaultValue:valueZero
                                                     editorData:portEditorData
                                                   loopBehavior:DEPortLoopBehavior::InputLoop
                                                  virtualPortID:DEIdentifierInvalid];
  [patchBInputs addObject:patchBInput2];
  NSMutableArray<DEPortModel *> *patchBOutputs = [NSMutableArray new];
  DEPortModel *patchBOutput = [[DEPortModel alloc] initWithName:nil
                                                     identifier:210
                                                            tag:210
                                                       typeInfo:typeInfo
                                                   defaultValue:valueZero
                                                     editorData:portEditorData
                                                   loopBehavior:DEPortLoopBehavior::InputLoop
                                                  virtualPortID:DEIdentifierInvalid];
  [patchBOutputs addObject:patchBOutput];
  DEPatchLayoutInformation *patchBInfo = [[DEPatchLayoutInformation alloc] initWithPosition:patchBPosition
                                                                                       size:patchBSize
                                                                                     inputs:patchBInputs
                                                                                    outputs:patchBOutputs];
  DEIdentifier patchBIdentifier = 2;

  // patch C
  CGPoint patchCPosition = CGPointZero;
  CGSize patchCSize = CGSizeMake(20, 10);
  NSMutableArray<DEPortModel *> *patchCInputs = [NSMutableArray new];
  DEPortModel *patchCInput = [[DEPortModel alloc] initWithName:nil
                                                    identifier:300
                                                           tag:300
                                                      typeInfo:typeInfo
                                                  defaultValue:[DEValue valueWithFloat:0]
                                                    editorData:portEditorData
                                                  loopBehavior:DEPortLoopBehavior::InputLoop
                                                 virtualPortID:DEIdentifierInvalid];
  [patchCInputs addObject:patchCInput];
  NSMutableArray<DEPortModel *> *patchCOutputs = [NSMutableArray new];
  DEPortModel *patchCOutput = [[DEPortModel alloc] initWithName:nil
                                                     identifier:310
                                                            tag:310
                                                       typeInfo:typeInfo
                                                   defaultValue:valueZero
                                                     editorData:portEditorData
                                                   loopBehavior:DEPortLoopBehavior::InputLoop
                                                  virtualPortID:DEIdentifierInvalid];
  [patchCOutputs addObject:patchCOutput];
  DEPatchLayoutInformation *patchCInfo = [[DEPatchLayoutInformation alloc] initWithPosition:patchCPosition
                                                                                       size:patchCSize
                                                                                     inputs:patchCInputs
                                                                                    outputs:patchCOutputs];
  DEIdentifier patchCIdentifier = 3;

  // CONNECTIONS
  NSMutableArray<DEConnectionModel *> *connections = [NSMutableArray new];
  // A to B
  DEConnectionModel *aToB = [[DEConnectionModel alloc] initWithFromPort:110
                                                              fromPatch:patchAIdentifier
                                                                 toPort:200
                                                                toPatch:patchBIdentifier];
  [connections addObject:aToB];
  // B to C
  DEConnectionModel *bToC = [[DEConnectionModel alloc] initWithFromPort:210
                                                              fromPatch:patchBIdentifier
                                                                 toPort:300
                                                                toPatch:patchCIdentifier];
  [connections addObject:bToC];
  // C to B
  DEConnectionModel *cToB = [[DEConnectionModel alloc] initWithFromPort:310
                                                              fromPatch:patchCIdentifier
                                                                 toPort:201
                                                                toPatch:patchBIdentifier];
  [connections addObject:cToB];

  // CALL AUTOLAYOUT
  DEPatchLayoutManager *patchLayoutManager = [DEPatchLayoutManager new];
  NSMutableDictionary<NSNumber *, DEPatchLayoutInformation *> *selectionAndInfo = [NSMutableDictionary new];
  selectionAndInfo[@(patchAIdentifier)] = patchAInfo;
  selectionAndInfo[@(patchBIdentifier)] = patchBInfo;
  selectionAndInfo[@(patchCIdentifier)] = patchCInfo;

  NSMutableDictionary<NSNumber *, NSMutableSet<NSNumber *> *> *commentsToContainedPatchesAndComments =
    [NSMutableDictionary new];
  NSDictionary<NSNumber *, NSNumber *> *patchToSmallestContainingComment = [NSDictionary new];
  NSDictionary<NSNumber *, DEPatchLayoutInformation *> *patchPositions =
    [patchLayoutManager autoLayoutPatches:selectionAndInfo
                                connections:[connections copy]
                            portOffsetsByID:@{}
      commentsToContainedPatchesAndComments:commentsToContainedPatchesAndComments
           patchToSmallestContainingComment:patchToSmallestContainingComment];

  [self assertValidLayout:patchPositions
                selection:selectionAndInfo
              connections:connections
                 comments:commentsToContainedPatchesAndComments
                   owners:patchToSmallestContainingComment];
}

/* clang-format off */
// A -> B -> C -> D -> C
//             -> B
/* clang-format on */
- (void)test_multiple_backward_loop_to_different_patches
{
  // things to reuse
  DETypeInfo *typeInfo = [[DETypeInfo alloc] initWithType:DEValueType::FLOAT
                                                  subtype:{.floatSubtype = DEValueSubtypeFloat::Generic}
                                             maximumValue:[DEValue valueWithFloat:1]
                                             minimumValue:[DEValue valueWithFloat:0]
                                        autoSentinelValue:nil
                                         dependencyVector:{}];
  DEPortEditorData *portEditorData = [DEPortEditorData defaultEditorData];
  DEValue *valueZero = [DEValue valueWithFloat:0];

  // PATCHES
  // patch A
  CGPoint patchAPosition = CGPointZero;
  CGSize patchASize = CGSizeMake(20, 10);
  NSMutableArray<DEPortModel *> *patchAInputs = [NSMutableArray new];
  NSMutableArray<DEPortModel *> *patchAOutputs = [NSMutableArray new];
  DEPortModel *patchAOutput = [[DEPortModel alloc] initWithName:nil
                                                     identifier:110
                                                            tag:110
                                                       typeInfo:typeInfo
                                                   defaultValue:valueZero
                                                     editorData:portEditorData
                                                   loopBehavior:DEPortLoopBehavior::InputLoop
                                                  virtualPortID:DEIdentifierInvalid];
  [patchAOutputs addObject:patchAOutput];
  DEPatchLayoutInformation *patchAInfo = [[DEPatchLayoutInformation alloc] initWithPosition:patchAPosition
                                                                                       size:patchASize
                                                                                     inputs:patchAInputs
                                                                                    outputs:patchAOutputs];
  DEIdentifier patchAIdentifier = 1;

  // patch B
  CGPoint patchBPosition = CGPointZero;
  CGSize patchBSize = CGSizeMake(20, 10);
  NSMutableArray<DEPortModel *> *patchBInputs = [NSMutableArray new];
  DEPortModel *patchBInput = [[DEPortModel alloc] initWithName:nil
                                                    identifier:200
                                                           tag:200
                                                      typeInfo:typeInfo
                                                  defaultValue:valueZero
                                                    editorData:portEditorData
                                                  loopBehavior:DEPortLoopBehavior::InputLoop
                                                 virtualPortID:DEIdentifierInvalid];
  [patchBInputs addObject:patchBInput];
  DEPortModel *patchBInput2 = [[DEPortModel alloc] initWithName:nil
                                                     identifier:201
                                                            tag:201
                                                       typeInfo:typeInfo
                                                   defaultValue:valueZero
                                                     editorData:portEditorData
                                                   loopBehavior:DEPortLoopBehavior::InputLoop
                                                  virtualPortID:DEIdentifierInvalid];
  [patchBInputs addObject:patchBInput2];
  NSMutableArray<DEPortModel *> *patchBOutputs = [NSMutableArray new];
  DEPortModel *patchBOutput = [[DEPortModel alloc] initWithName:nil
                                                     identifier:210
                                                            tag:210
                                                       typeInfo:typeInfo
                                                   defaultValue:valueZero
                                                     editorData:portEditorData
                                                   loopBehavior:DEPortLoopBehavior::InputLoop
                                                  virtualPortID:DEIdentifierInvalid];
  [patchBOutputs addObject:patchBOutput];
  DEPatchLayoutInformation *patchBInfo = [[DEPatchLayoutInformation alloc] initWithPosition:patchBPosition
                                                                                       size:patchBSize
                                                                                     inputs:patchBInputs
                                                                                    outputs:patchBOutputs];
  DEIdentifier patchBIdentifier = 2;

  // patch C
  CGPoint patchCPosition = CGPointZero;
  CGSize patchCSize = CGSizeMake(20, 10);
  NSMutableArray<DEPortModel *> *patchCInputs = [NSMutableArray new];
  DEPortModel *patchCInput = [[DEPortModel alloc] initWithName:nil
                                                    identifier:300
                                                           tag:300
                                                      typeInfo:typeInfo
                                                  defaultValue:[DEValue valueWithFloat:0]
                                                    editorData:portEditorData
                                                  loopBehavior:DEPortLoopBehavior::InputLoop
                                                 virtualPortID:DEIdentifierInvalid];
  [patchCInputs addObject:patchCInput];
  DEPortModel *patchCInput2 = [[DEPortModel alloc] initWithName:nil
                                                     identifier:301
                                                            tag:301
                                                       typeInfo:typeInfo
                                                   defaultValue:valueZero
                                                     editorData:portEditorData
                                                   loopBehavior:DEPortLoopBehavior::InputLoop
                                                  virtualPortID:DEIdentifierInvalid];
  [patchCInputs addObject:patchCInput2];
  NSMutableArray<DEPortModel *> *patchCOutputs = [NSMutableArray new];
  DEPortModel *patchCOutput = [[DEPortModel alloc] initWithName:nil
                                                     identifier:310
                                                            tag:310
                                                       typeInfo:typeInfo
                                                   defaultValue:valueZero
                                                     editorData:portEditorData
                                                   loopBehavior:DEPortLoopBehavior::InputLoop
                                                  virtualPortID:DEIdentifierInvalid];
  [patchCOutputs addObject:patchCOutput];
  DEPatchLayoutInformation *patchCInfo = [[DEPatchLayoutInformation alloc] initWithPosition:patchCPosition
                                                                                       size:patchCSize
                                                                                     inputs:patchCInputs
                                                                                    outputs:patchCOutputs];
  DEIdentifier patchCIdentifier = 3;

  // patch D
  CGPoint patchDPosition = CGPointZero;
  CGSize patchDSize = CGSizeMake(20, 10);
  NSMutableArray<DEPortModel *> *patchDInputs = [NSMutableArray new];
  DEPortModel *patchDInput = [[DEPortModel alloc] initWithName:nil
                                                    identifier:400
                                                           tag:400
                                                      typeInfo:typeInfo
                                                  defaultValue:[DEValue valueWithFloat:0]
                                                    editorData:portEditorData
                                                  loopBehavior:DEPortLoopBehavior::InputLoop
                                                 virtualPortID:DEIdentifierInvalid];
  [patchDInputs addObject:patchDInput];
  NSMutableArray<DEPortModel *> *patchDOutputs = [NSMutableArray new];
  DEPortModel *patchDOutput = [[DEPortModel alloc] initWithName:nil
                                                     identifier:410
                                                            tag:410
                                                       typeInfo:typeInfo
                                                   defaultValue:valueZero
                                                     editorData:portEditorData
                                                   loopBehavior:DEPortLoopBehavior::InputLoop
                                                  virtualPortID:DEIdentifierInvalid];
  [patchDOutputs addObject:patchDOutput];
  DEPatchLayoutInformation *patchDInfo = [[DEPatchLayoutInformation alloc] initWithPosition:patchDPosition
                                                                                       size:patchDSize
                                                                                     inputs:patchDInputs
                                                                                    outputs:patchDOutputs];
  DEIdentifier patchDIdentifier = 4;

  // CONNECTIONS
  NSMutableArray<DEConnectionModel *> *connections = [NSMutableArray new];
  // A to B
  DEConnectionModel *aToB = [[DEConnectionModel alloc] initWithFromPort:110
                                                              fromPatch:patchAIdentifier
                                                                 toPort:200
                                                                toPatch:patchBIdentifier];
  [connections addObject:aToB];
  // B to C
  DEConnectionModel *bToC = [[DEConnectionModel alloc] initWithFromPort:210
                                                              fromPatch:patchBIdentifier
                                                                 toPort:300
                                                                toPatch:patchCIdentifier];
  [connections addObject:bToC];
  // C to B
  DEConnectionModel *cToB = [[DEConnectionModel alloc] initWithFromPort:310
                                                              fromPatch:patchCIdentifier
                                                                 toPort:201
                                                                toPatch:patchBIdentifier];
  [connections addObject:cToB];
  // C to D
  DEConnectionModel *cToD = [[DEConnectionModel alloc] initWithFromPort:310
                                                              fromPatch:patchCIdentifier
                                                                 toPort:400
                                                                toPatch:patchDIdentifier];
  [connections addObject:cToD];
  // D to C
  DEConnectionModel *dToB = [[DEConnectionModel alloc] initWithFromPort:410
                                                              fromPatch:patchDIdentifier
                                                                 toPort:301
                                                                toPatch:patchCIdentifier];
  [connections addObject:dToB];

  // CALL AUTOLAYOUT
  DEPatchLayoutManager *patchLayoutManager = [DEPatchLayoutManager new];
  NSMutableDictionary<NSNumber *, DEPatchLayoutInformation *> *selectionAndInfo = [NSMutableDictionary new];
  selectionAndInfo[@(patchAIdentifier)] = patchAInfo;
  selectionAndInfo[@(patchBIdentifier)] = patchBInfo;
  selectionAndInfo[@(patchCIdentifier)] = patchCInfo;
  selectionAndInfo[@(patchDIdentifier)] = patchDInfo;

  NSMutableDictionary<NSNumber *, NSMutableSet<NSNumber *> *> *commentsToContainedPatchesAndComments =
    [NSMutableDictionary new];
  NSDictionary<NSNumber *, NSNumber *> *patchToSmallestContainingComment = [NSDictionary new];
  NSDictionary<NSNumber *, DEPatchLayoutInformation *> *patchPositions =
    [patchLayoutManager autoLayoutPatches:selectionAndInfo
                                connections:[connections copy]
                            portOffsetsByID:@{}
      commentsToContainedPatchesAndComments:commentsToContainedPatchesAndComments
           patchToSmallestContainingComment:patchToSmallestContainingComment];

  [self assertValidLayout:patchPositions
                selection:selectionAndInfo
              connections:connections
                 comments:commentsToContainedPatchesAndComments
                   owners:patchToSmallestContainingComment];
}

/* clang-format off */
// A -> B -> C -> D -> B
//             -> B
/* clang-format on */
- (void)test_multiple_backward_loop_to_same_patch
{
  // things to reuse
  DETypeInfo *typeInfo = [[DETypeInfo alloc] initWithType:DEValueType::FLOAT
                                                  subtype:{.floatSubtype = DEValueSubtypeFloat::Generic}
                                             maximumValue:[DEValue valueWithFloat:1]
                                             minimumValue:[DEValue valueWithFloat:0]
                                        autoSentinelValue:nil
                                         dependencyVector:{}];
  DEPortEditorData *portEditorData = [DEPortEditorData defaultEditorData];
  DEValue *valueZero = [DEValue valueWithFloat:0];

  // PATCHES
  // patch A
  CGPoint patchAPosition = CGPointZero;
  CGSize patchASize = CGSizeMake(20, 10);
  NSMutableArray<DEPortModel *> *patchAInputs = [NSMutableArray new];
  NSMutableArray<DEPortModel *> *patchAOutputs = [NSMutableArray new];
  DEPortModel *patchAOutput = [[DEPortModel alloc] initWithName:nil
                                                     identifier:110
                                                            tag:110
                                                       typeInfo:typeInfo
                                                   defaultValue:valueZero
                                                     editorData:portEditorData
                                                   loopBehavior:DEPortLoopBehavior::InputLoop
                                                  virtualPortID:DEIdentifierInvalid];
  [patchAOutputs addObject:patchAOutput];
  DEPatchLayoutInformation *patchAInfo = [[DEPatchLayoutInformation alloc] initWithPosition:patchAPosition
                                                                                       size:patchASize
                                                                                     inputs:patchAInputs
                                                                                    outputs:patchAOutputs];
  DEIdentifier patchAIdentifier = 1;

  // patch B
  CGPoint patchBPosition = CGPointZero;
  CGSize patchBSize = CGSizeMake(20, 10);
  NSMutableArray<DEPortModel *> *patchBInputs = [NSMutableArray new];
  DEPortModel *patchBInput = [[DEPortModel alloc] initWithName:nil
                                                    identifier:200
                                                           tag:200
                                                      typeInfo:typeInfo
                                                  defaultValue:valueZero
                                                    editorData:portEditorData
                                                  loopBehavior:DEPortLoopBehavior::InputLoop
                                                 virtualPortID:DEIdentifierInvalid];
  [patchBInputs addObject:patchBInput];
  DEPortModel *patchBInput2 = [[DEPortModel alloc] initWithName:nil
                                                     identifier:201
                                                            tag:201
                                                       typeInfo:typeInfo
                                                   defaultValue:valueZero
                                                     editorData:portEditorData
                                                   loopBehavior:DEPortLoopBehavior::InputLoop
                                                  virtualPortID:DEIdentifierInvalid];
  [patchBInputs addObject:patchBInput2];
  DEPortModel *patchBInput3 = [[DEPortModel alloc] initWithName:nil
                                                     identifier:202
                                                            tag:202
                                                       typeInfo:typeInfo
                                                   defaultValue:valueZero
                                                     editorData:portEditorData
                                                   loopBehavior:DEPortLoopBehavior::InputLoop
                                                  virtualPortID:DEIdentifierInvalid];
  [patchBInputs addObject:patchBInput3];
  NSMutableArray<DEPortModel *> *patchBOutputs = [NSMutableArray new];
  DEPortModel *patchBOutput = [[DEPortModel alloc] initWithName:nil
                                                     identifier:210
                                                            tag:210
                                                       typeInfo:typeInfo
                                                   defaultValue:valueZero
                                                     editorData:portEditorData
                                                   loopBehavior:DEPortLoopBehavior::InputLoop
                                                  virtualPortID:DEIdentifierInvalid];
  [patchBOutputs addObject:patchBOutput];
  DEPatchLayoutInformation *patchBInfo = [[DEPatchLayoutInformation alloc] initWithPosition:patchBPosition
                                                                                       size:patchBSize
                                                                                     inputs:patchBInputs
                                                                                    outputs:patchBOutputs];
  DEIdentifier patchBIdentifier = 2;

  // patch C
  CGPoint patchCPosition = CGPointZero;
  CGSize patchCSize = CGSizeMake(20, 10);
  NSMutableArray<DEPortModel *> *patchCInputs = [NSMutableArray new];
  DEPortModel *patchCInput = [[DEPortModel alloc] initWithName:nil
                                                    identifier:300
                                                           tag:300
                                                      typeInfo:typeInfo
                                                  defaultValue:[DEValue valueWithFloat:0]
                                                    editorData:portEditorData
                                                  loopBehavior:DEPortLoopBehavior::InputLoop
                                                 virtualPortID:DEIdentifierInvalid];
  [patchCInputs addObject:patchCInput];
  NSMutableArray<DEPortModel *> *patchCOutputs = [NSMutableArray new];
  DEPortModel *patchCOutput = [[DEPortModel alloc] initWithName:nil
                                                     identifier:310
                                                            tag:310
                                                       typeInfo:typeInfo
                                                   defaultValue:valueZero
                                                     editorData:portEditorData
                                                   loopBehavior:DEPortLoopBehavior::InputLoop
                                                  virtualPortID:DEIdentifierInvalid];
  [patchCOutputs addObject:patchCOutput];
  DEPatchLayoutInformation *patchCInfo = [[DEPatchLayoutInformation alloc] initWithPosition:patchCPosition
                                                                                       size:patchCSize
                                                                                     inputs:patchCInputs
                                                                                    outputs:patchCOutputs];
  DEIdentifier patchCIdentifier = 3;

  // patch D
  CGPoint patchDPosition = CGPointZero;
  CGSize patchDSize = CGSizeMake(20, 10);
  NSMutableArray<DEPortModel *> *patchDInputs = [NSMutableArray new];
  DEPortModel *patchDInput = [[DEPortModel alloc] initWithName:nil
                                                    identifier:400
                                                           tag:400
                                                      typeInfo:typeInfo
                                                  defaultValue:[DEValue valueWithFloat:0]
                                                    editorData:portEditorData
                                                  loopBehavior:DEPortLoopBehavior::InputLoop
                                                 virtualPortID:DEIdentifierInvalid];
  [patchDInputs addObject:patchDInput];
  NSMutableArray<DEPortModel *> *patchDOutputs = [NSMutableArray new];
  DEPortModel *patchDOutput = [[DEPortModel alloc] initWithName:nil
                                                     identifier:410
                                                            tag:410
                                                       typeInfo:typeInfo
                                                   defaultValue:valueZero
                                                     editorData:portEditorData
                                                   loopBehavior:DEPortLoopBehavior::InputLoop
                                                  virtualPortID:DEIdentifierInvalid];
  [patchDOutputs addObject:patchDOutput];
  DEPatchLayoutInformation *patchDInfo = [[DEPatchLayoutInformation alloc] initWithPosition:patchDPosition
                                                                                       size:patchDSize
                                                                                     inputs:patchDInputs
                                                                                    outputs:patchDOutputs];
  DEIdentifier patchDIdentifier = 4;

  // CONNECTIONS
  NSMutableArray<DEConnectionModel *> *connections = [NSMutableArray new];
  // A to B
  DEConnectionModel *aToB = [[DEConnectionModel alloc] initWithFromPort:110
                                                              fromPatch:patchAIdentifier
                                                                 toPort:200
                                                                toPatch:patchBIdentifier];
  [connections addObject:aToB];
  // B to C
  DEConnectionModel *bToC = [[DEConnectionModel alloc] initWithFromPort:210
                                                              fromPatch:patchBIdentifier
                                                                 toPort:300
                                                                toPatch:patchCIdentifier];
  [connections addObject:bToC];
  // C to B
  DEConnectionModel *cToB = [[DEConnectionModel alloc] initWithFromPort:310
                                                              fromPatch:patchCIdentifier
                                                                 toPort:201
                                                                toPatch:patchBIdentifier];
  [connections addObject:cToB];
  // C to D
  DEConnectionModel *cToD = [[DEConnectionModel alloc] initWithFromPort:310
                                                              fromPatch:patchCIdentifier
                                                                 toPort:400
                                                                toPatch:patchDIdentifier];
  [connections addObject:cToD];
  // D to B
  DEConnectionModel *dToB = [[DEConnectionModel alloc] initWithFromPort:410
                                                              fromPatch:patchDIdentifier
                                                                 toPort:202
                                                                toPatch:patchBIdentifier];
  [connections addObject:dToB];

  // CALL AUTOLAYOUT
  DEPatchLayoutManager *patchLayoutManager = [DEPatchLayoutManager new];
  NSMutableDictionary<NSNumber *, DEPatchLayoutInformation *> *selectionAndInfo = [NSMutableDictionary new];
  selectionAndInfo[@(patchAIdentifier)] = patchAInfo;
  selectionAndInfo[@(patchBIdentifier)] = patchBInfo;
  selectionAndInfo[@(patchCIdentifier)] = patchCInfo;
  selectionAndInfo[@(patchDIdentifier)] = patchDInfo;

  NSMutableDictionary<NSNumber *, NSMutableSet<NSNumber *> *> *commentsToContainedPatchesAndComments =
    [NSMutableDictionary new];
  NSDictionary<NSNumber *, NSNumber *> *patchToSmallestContainingComment = [NSDictionary new];
  NSDictionary<NSNumber *, DEPatchLayoutInformation *> *patchPositions =
    [patchLayoutManager autoLayoutPatches:selectionAndInfo
                                connections:[connections copy]
                            portOffsetsByID:@{}
      commentsToContainedPatchesAndComments:commentsToContainedPatchesAndComments
           patchToSmallestContainingComment:patchToSmallestContainingComment];

  [self assertValidLayout:patchPositions
                selection:selectionAndInfo
              connections:connections
                 comments:commentsToContainedPatchesAndComments
                   owners:patchToSmallestContainingComment];
}

/* clang-format off */
// A1 -> B1 -> C1 -> D
// A2 -> B2 -> C2
//    -> B3
/* clang-format on */
- (void)test_zig_zag
{
  // things to reuse
  DETypeInfo *typeInfo = [[DETypeInfo alloc] initWithType:DEValueType::FLOAT
                                                  subtype:{.floatSubtype = DEValueSubtypeFloat::Generic}
                                             maximumValue:[DEValue valueWithFloat:1]
                                             minimumValue:[DEValue valueWithFloat:0]
                                        autoSentinelValue:nil
                                         dependencyVector:{}];
  DEPortEditorData *portEditorData = [DEPortEditorData defaultEditorData];
  DEValue *valueZero = [DEValue valueWithFloat:0];

  // PATCHES
  // patch A1
  CGPoint patchA1Position = CGPointZero;
  CGSize patchA1Size = CGSizeMake(20, 10);
  NSMutableArray<DEPortModel *> *patchA1Inputs = [NSMutableArray new];
  NSMutableArray<DEPortModel *> *patchA1Outputs = [NSMutableArray new];
  DEPortModel *patchA1Output = [[DEPortModel alloc] initWithName:nil
                                                      identifier:110
                                                             tag:110
                                                        typeInfo:typeInfo
                                                    defaultValue:valueZero
                                                      editorData:portEditorData
                                                    loopBehavior:DEPortLoopBehavior::InputLoop
                                                   virtualPortID:DEIdentifierInvalid];
  [patchA1Outputs addObject:patchA1Output];
  DEPatchLayoutInformation *patchA1Info = [[DEPatchLayoutInformation alloc] initWithPosition:patchA1Position
                                                                                        size:patchA1Size
                                                                                      inputs:patchA1Inputs
                                                                                     outputs:patchA1Outputs];
  DEIdentifier patchA1Identifier = 1;

  // patch A2
  CGPoint patchA2Position = CGPointZero;
  CGSize patchA2Size = CGSizeMake(20, 10);
  NSMutableArray<DEPortModel *> *patchA2Inputs = [NSMutableArray new];
  NSMutableArray<DEPortModel *> *patchA2Outputs = [NSMutableArray new];
  DEPortModel *patchA2Output = [[DEPortModel alloc] initWithName:nil
                                                      identifier:210
                                                             tag:210
                                                        typeInfo:typeInfo
                                                    defaultValue:valueZero
                                                      editorData:portEditorData
                                                    loopBehavior:DEPortLoopBehavior::InputLoop
                                                   virtualPortID:DEIdentifierInvalid];
  [patchA2Outputs addObject:patchA2Output];
  DEPatchLayoutInformation *patchA2Info = [[DEPatchLayoutInformation alloc] initWithPosition:patchA2Position
                                                                                        size:patchA2Size
                                                                                      inputs:patchA2Inputs
                                                                                     outputs:patchA2Outputs];
  DEIdentifier patchA2Identifier = 2;

  // patch B1
  CGPoint patchB1Position = CGPointZero;
  CGSize patchB1Size = CGSizeMake(20, 10);
  NSMutableArray<DEPortModel *> *patchB1Inputs = [NSMutableArray new];
  DEPortModel *patchB1Input = [[DEPortModel alloc] initWithName:nil
                                                     identifier:300
                                                            tag:300
                                                       typeInfo:typeInfo
                                                   defaultValue:valueZero
                                                     editorData:portEditorData
                                                   loopBehavior:DEPortLoopBehavior::InputLoop
                                                  virtualPortID:DEIdentifierInvalid];
  [patchB1Inputs addObject:patchB1Input];
  NSMutableArray<DEPortModel *> *patchB1Outputs = [NSMutableArray new];
  DEPortModel *patchB1Output = [[DEPortModel alloc] initWithName:nil
                                                      identifier:310
                                                             tag:310
                                                        typeInfo:typeInfo
                                                    defaultValue:valueZero
                                                      editorData:portEditorData
                                                    loopBehavior:DEPortLoopBehavior::InputLoop
                                                   virtualPortID:DEIdentifierInvalid];
  [patchB1Outputs addObject:patchB1Output];
  DEPatchLayoutInformation *patchB1Info = [[DEPatchLayoutInformation alloc] initWithPosition:patchB1Position
                                                                                        size:patchB1Size
                                                                                      inputs:patchB1Inputs
                                                                                     outputs:patchB1Outputs];
  DEIdentifier patchB1Identifier = 3;

  // patch B2
  CGPoint patchB2Position = CGPointZero;
  CGSize patchB2Size = CGSizeMake(20, 10);
  NSMutableArray<DEPortModel *> *patchB2Inputs = [NSMutableArray new];
  DEPortModel *patchB2Input = [[DEPortModel alloc] initWithName:nil
                                                     identifier:400
                                                            tag:400
                                                       typeInfo:typeInfo
                                                   defaultValue:valueZero
                                                     editorData:portEditorData
                                                   loopBehavior:DEPortLoopBehavior::InputLoop
                                                  virtualPortID:DEIdentifierInvalid];
  [patchB2Inputs addObject:patchB2Input];
  NSMutableArray<DEPortModel *> *patchB2Outputs = [NSMutableArray new];
  DEPortModel *patchB2Output = [[DEPortModel alloc] initWithName:nil
                                                      identifier:410
                                                             tag:410
                                                        typeInfo:typeInfo
                                                    defaultValue:valueZero
                                                      editorData:portEditorData
                                                    loopBehavior:DEPortLoopBehavior::InputLoop
                                                   virtualPortID:DEIdentifierInvalid];
  [patchB2Outputs addObject:patchB2Output];
  DEPatchLayoutInformation *patchB2Info = [[DEPatchLayoutInformation alloc] initWithPosition:patchB2Position
                                                                                        size:patchB2Size
                                                                                      inputs:patchB2Inputs
                                                                                     outputs:patchB2Outputs];
  DEIdentifier patchB2Identifier = 4;

  // patch B3
  CGPoint patchB3Position = CGPointZero;
  CGSize patchB3Size = CGSizeMake(20, 10);
  NSMutableArray<DEPortModel *> *patchB3Inputs = [NSMutableArray new];
  DEPortModel *patchB3Input = [[DEPortModel alloc] initWithName:nil
                                                     identifier:500
                                                            tag:500
                                                       typeInfo:typeInfo
                                                   defaultValue:valueZero
                                                     editorData:portEditorData
                                                   loopBehavior:DEPortLoopBehavior::InputLoop
                                                  virtualPortID:DEIdentifierInvalid];
  [patchB3Inputs addObject:patchB3Input];
  NSMutableArray<DEPortModel *> *patchB3Outputs = [NSMutableArray new];
  DEPatchLayoutInformation *patchB3Info = [[DEPatchLayoutInformation alloc] initWithPosition:patchB3Position
                                                                                        size:patchB3Size
                                                                                      inputs:patchB3Inputs
                                                                                     outputs:patchB3Outputs];
  DEIdentifier patchB3Identifier = 5;

  // patch C1
  CGPoint patchC1Position = CGPointZero;
  CGSize patchC1Size = CGSizeMake(20, 10);
  NSMutableArray<DEPortModel *> *patchC1Inputs = [NSMutableArray new];
  DEPortModel *patchC1Input = [[DEPortModel alloc] initWithName:nil
                                                     identifier:600
                                                            tag:600
                                                       typeInfo:typeInfo
                                                   defaultValue:[DEValue valueWithFloat:0]
                                                     editorData:portEditorData
                                                   loopBehavior:DEPortLoopBehavior::InputLoop
                                                  virtualPortID:DEIdentifierInvalid];
  [patchC1Inputs addObject:patchC1Input];
  NSMutableArray<DEPortModel *> *patchC1Outputs = [NSMutableArray new];
  DEPortModel *patchC1Output = [[DEPortModel alloc] initWithName:nil
                                                      identifier:610
                                                             tag:610
                                                        typeInfo:typeInfo
                                                    defaultValue:valueZero
                                                      editorData:portEditorData
                                                    loopBehavior:DEPortLoopBehavior::InputLoop
                                                   virtualPortID:DEIdentifierInvalid];
  [patchC1Outputs addObject:patchC1Output];
  DEPatchLayoutInformation *patchC1Info = [[DEPatchLayoutInformation alloc] initWithPosition:patchC1Position
                                                                                        size:patchC1Size
                                                                                      inputs:patchC1Inputs
                                                                                     outputs:patchC1Outputs];
  DEIdentifier patchC1Identifier = 6;

  // patch C2
  CGPoint patchC2Position = CGPointZero;
  CGSize patchC2Size = CGSizeMake(20, 10);
  NSMutableArray<DEPortModel *> *patchC2Inputs = [NSMutableArray new];
  DEPortModel *patchC2Input = [[DEPortModel alloc] initWithName:nil
                                                     identifier:700
                                                            tag:700
                                                       typeInfo:typeInfo
                                                   defaultValue:[DEValue valueWithFloat:0]
                                                     editorData:portEditorData
                                                   loopBehavior:DEPortLoopBehavior::InputLoop
                                                  virtualPortID:DEIdentifierInvalid];
  DEPortModel *patchC2Input2 = [[DEPortModel alloc] initWithName:nil
                                                      identifier:701
                                                             tag:701
                                                        typeInfo:typeInfo
                                                    defaultValue:[DEValue valueWithFloat:0]
                                                      editorData:portEditorData
                                                    loopBehavior:DEPortLoopBehavior::InputLoop
                                                   virtualPortID:DEIdentifierInvalid];
  [patchC2Inputs addObject:patchC2Input];
  [patchC2Inputs addObject:patchC2Input2];
  NSMutableArray<DEPortModel *> *patchC2Outputs = [NSMutableArray new];
  DEPatchLayoutInformation *patchC2Info = [[DEPatchLayoutInformation alloc] initWithPosition:patchC2Position
                                                                                        size:patchC2Size
                                                                                      inputs:patchC2Inputs
                                                                                     outputs:patchC2Outputs];
  DEIdentifier patchC2Identifier = 7;

  // patch D
  CGPoint patchDPosition = CGPointZero;
  CGSize patchDSize = CGSizeMake(20, 10);
  NSMutableArray<DEPortModel *> *patchDInputs = [NSMutableArray new];
  DEPortModel *patchDInput = [[DEPortModel alloc] initWithName:nil
                                                    identifier:800
                                                           tag:800
                                                      typeInfo:typeInfo
                                                  defaultValue:[DEValue valueWithFloat:0]
                                                    editorData:portEditorData
                                                  loopBehavior:DEPortLoopBehavior::InputLoop
                                                 virtualPortID:DEIdentifierInvalid];
  [patchDInputs addObject:patchDInput];
  NSMutableArray<DEPortModel *> *patchDOutputs = [NSMutableArray new];
  DEPatchLayoutInformation *patchDInfo = [[DEPatchLayoutInformation alloc] initWithPosition:patchDPosition
                                                                                       size:patchDSize
                                                                                     inputs:patchDInputs
                                                                                    outputs:patchDOutputs];
  DEIdentifier patchDIdentifier = 8;

  // CONNECTIONS
  NSMutableArray<DEConnectionModel *> *connections = [NSMutableArray new];
  // A1 to B1
  DEConnectionModel *a1ToB1 = [[DEConnectionModel alloc] initWithFromPort:110
                                                                fromPatch:patchA1Identifier
                                                                   toPort:300
                                                                  toPatch:patchB1Identifier];
  [connections addObject:a1ToB1];
  // A2 to B2
  DEConnectionModel *a2ToB2 = [[DEConnectionModel alloc] initWithFromPort:210
                                                                fromPatch:patchA2Identifier
                                                                   toPort:400
                                                                  toPatch:patchB2Identifier];
  [connections addObject:a2ToB2];
  // A2 to B3
  DEConnectionModel *a2ToB3 = [[DEConnectionModel alloc] initWithFromPort:210
                                                                fromPatch:patchA2Identifier
                                                                   toPort:500
                                                                  toPatch:patchB3Identifier];
  [connections addObject:a2ToB3];
  // B1 to C1
  DEConnectionModel *b1ToC1 = [[DEConnectionModel alloc] initWithFromPort:310
                                                                fromPatch:patchB1Identifier
                                                                   toPort:600
                                                                  toPatch:patchC1Identifier];
  [connections addObject:b1ToC1];
  // B1 to C2
  DEConnectionModel *b1ToC2 = [[DEConnectionModel alloc] initWithFromPort:310
                                                                fromPatch:patchB1Identifier
                                                                   toPort:700
                                                                  toPatch:patchC2Identifier];
  [connections addObject:b1ToC2];
  // B2 to C2
  DEConnectionModel *b2ToC2 = [[DEConnectionModel alloc] initWithFromPort:410
                                                                fromPatch:patchB2Identifier
                                                                   toPort:701
                                                                  toPatch:patchC2Identifier];
  [connections addObject:b2ToC2];
  // C1 to D
  DEConnectionModel *c1ToD = [[DEConnectionModel alloc] initWithFromPort:610
                                                               fromPatch:patchC1Identifier
                                                                  toPort:800
                                                                 toPatch:patchDIdentifier];
  [connections addObject:c1ToD];

  // CALL AUTOLAYOUT
  DEPatchLayoutManager *patchLayoutManager = [DEPatchLayoutManager new];
  NSMutableDictionary<NSNumber *, DEPatchLayoutInformation *> *selectionAndInfo = [NSMutableDictionary new];
  selectionAndInfo[@(patchA1Identifier)] = patchA1Info;
  selectionAndInfo[@(patchA2Identifier)] = patchA2Info;
  selectionAndInfo[@(patchB1Identifier)] = patchB1Info;
  selectionAndInfo[@(patchB2Identifier)] = patchB2Info;
  selectionAndInfo[@(patchB3Identifier)] = patchB3Info;
  selectionAndInfo[@(patchC1Identifier)] = patchC1Info;
  selectionAndInfo[@(patchC2Identifier)] = patchC2Info;
  selectionAndInfo[@(patchDIdentifier)] = patchDInfo;

  NSMutableDictionary<NSNumber *, NSMutableSet<NSNumber *> *> *commentsToContainedPatchesAndComments =
    [NSMutableDictionary new];
  NSDictionary<NSNumber *, NSNumber *> *patchToSmallestContainingComment = [NSDictionary new];
  NSDictionary<NSNumber *, DEPatchLayoutInformation *> *patchPositions =
    [patchLayoutManager autoLayoutPatches:selectionAndInfo
                                connections:[connections copy]
                            portOffsetsByID:@{}
      commentsToContainedPatchesAndComments:commentsToContainedPatchesAndComments
           patchToSmallestContainingComment:patchToSmallestContainingComment];

  [self assertValidLayout:patchPositions
                selection:selectionAndInfo
              connections:connections
                 comments:commentsToContainedPatchesAndComments
                   owners:patchToSmallestContainingComment];
}

#pragma mark - Connected component tests

// A
// B
- (void)test_single_patch_connected_components
{
  // things to reuse
  DETypeInfo *typeInfo = [[DETypeInfo alloc] initWithType:DEValueType::FLOAT
                                                  subtype:{.floatSubtype = DEValueSubtypeFloat::Generic}
                                             maximumValue:[DEValue valueWithFloat:1]
                                             minimumValue:[DEValue valueWithFloat:0]
                                        autoSentinelValue:nil
                                         dependencyVector:{}];
  DEPortEditorData *portEditorData = [DEPortEditorData defaultEditorData];
  DEValue *valueZero = [DEValue valueWithFloat:0];

  // PATCHES
  // patch A
  CGPoint patchAPosition = CGPointZero;
  CGSize patchASize = CGSizeMake(20, 10);
  NSMutableArray<DEPortModel *> *patchAInputs = [NSMutableArray new];
  NSMutableArray<DEPortModel *> *patchAOutputs = [NSMutableArray new];
  DEPortModel *patchAOutput = [[DEPortModel alloc] initWithName:nil
                                                     identifier:110
                                                            tag:110
                                                       typeInfo:typeInfo
                                                   defaultValue:valueZero
                                                     editorData:portEditorData
                                                   loopBehavior:DEPortLoopBehavior::InputLoop
                                                  virtualPortID:DEIdentifierInvalid];
  [patchAOutputs addObject:patchAOutput];
  DEPatchLayoutInformation *patchAInfo = [[DEPatchLayoutInformation alloc] initWithPosition:patchAPosition
                                                                                       size:patchASize
                                                                                     inputs:patchAInputs
                                                                                    outputs:patchAOutputs];
  DEIdentifier patchAIdentifier = 1;

  // patch B
  CGPoint patchBPosition = CGPointZero;
  CGSize patchBSize = CGSizeMake(20, 10);
  NSMutableArray<DEPortModel *> *patchBInputs = [NSMutableArray new];
  DEPortModel *patchBInput = [[DEPortModel alloc] initWithName:nil
                                                    identifier:200
                                                           tag:200
                                                      typeInfo:typeInfo
                                                  defaultValue:valueZero
                                                    editorData:portEditorData
                                                  loopBehavior:DEPortLoopBehavior::InputLoop
                                                 virtualPortID:DEIdentifierInvalid];
  [patchBInputs addObject:patchBInput];
  DEPortModel *patchBInput2 = [[DEPortModel alloc] initWithName:nil
                                                     identifier:201
                                                            tag:201
                                                       typeInfo:typeInfo
                                                   defaultValue:valueZero
                                                     editorData:portEditorData
                                                   loopBehavior:DEPortLoopBehavior::InputLoop
                                                  virtualPortID:DEIdentifierInvalid];
  [patchBInputs addObject:patchBInput2];
  NSMutableArray<DEPortModel *> *patchBOutputs = [NSMutableArray new];
  DEPortModel *patchBOutput = [[DEPortModel alloc] initWithName:nil
                                                     identifier:210
                                                            tag:210
                                                       typeInfo:typeInfo
                                                   defaultValue:valueZero
                                                     editorData:portEditorData
                                                   loopBehavior:DEPortLoopBehavior::InputLoop
                                                  virtualPortID:DEIdentifierInvalid];
  [patchBOutputs addObject:patchBOutput];
  DEPatchLayoutInformation *patchBInfo = [[DEPatchLayoutInformation alloc] initWithPosition:patchBPosition
                                                                                       size:patchBSize
                                                                                     inputs:patchBInputs
                                                                                    outputs:patchBOutputs];
  DEIdentifier patchBIdentifier = 2;

  // CONNECTIONS
  NSMutableArray<DEConnectionModel *> *connections = [NSMutableArray new];

  // CALL AUTOLAYOUT
  DEPatchLayoutManager *patchLayoutManager = [DEPatchLayoutManager new];
  NSMutableDictionary<NSNumber *, DEPatchLayoutInformation *> *selectionAndInfo = [NSMutableDictionary new];
  selectionAndInfo[@(patchAIdentifier)] = patchAInfo;
  selectionAndInfo[@(patchBIdentifier)] = patchBInfo;

  NSMutableDictionary<NSNumber *, NSMutableSet<NSNumber *> *> *commentsToContainedPatchesAndComments =
    [NSMutableDictionary new];
  NSDictionary<NSNumber *, NSNumber *> *patchToSmallestContainingComment = [NSDictionary new];
  NSDictionary<NSNumber *, DEPatchLayoutInformation *> *patchPositions =
    [patchLayoutManager autoLayoutPatches:selectionAndInfo
                                connections:[connections copy]
                            portOffsetsByID:@{}
      commentsToContainedPatchesAndComments:commentsToContainedPatchesAndComments
           patchToSmallestContainingComment:patchToSmallestContainingComment];

  [self assertValidLayout:patchPositions
                selection:selectionAndInfo
              connections:connections
                 comments:commentsToContainedPatchesAndComments
                   owners:patchToSmallestContainingComment];
}

// A -> B
// C -> D
- (void)test_multiple_patch_connected_components
{
  // things to reuse
  DETypeInfo *typeInfo = [[DETypeInfo alloc] initWithType:DEValueType::FLOAT
                                                  subtype:{.floatSubtype = DEValueSubtypeFloat::Generic}
                                             maximumValue:[DEValue valueWithFloat:1]
                                             minimumValue:[DEValue valueWithFloat:0]
                                        autoSentinelValue:nil
                                         dependencyVector:{}];
  DEPortEditorData *portEditorData = [DEPortEditorData defaultEditorData];
  DEValue *valueZero = [DEValue valueWithFloat:0];

  // PATCHES
  // patch A
  CGPoint patchAPosition = CGPointZero;
  CGSize patchASize = CGSizeMake(20, 10);
  NSMutableArray<DEPortModel *> *patchAInputs = [NSMutableArray new];
  NSMutableArray<DEPortModel *> *patchAOutputs = [NSMutableArray new];
  DEPortModel *patchAOutput = [[DEPortModel alloc] initWithName:nil
                                                     identifier:110
                                                            tag:110
                                                       typeInfo:typeInfo
                                                   defaultValue:valueZero
                                                     editorData:portEditorData
                                                   loopBehavior:DEPortLoopBehavior::InputLoop
                                                  virtualPortID:DEIdentifierInvalid];
  [patchAOutputs addObject:patchAOutput];
  DEPatchLayoutInformation *patchAInfo = [[DEPatchLayoutInformation alloc] initWithPosition:patchAPosition
                                                                                       size:patchASize
                                                                                     inputs:patchAInputs
                                                                                    outputs:patchAOutputs];
  DEIdentifier patchAIdentifier = 1;

  // patch B
  CGPoint patchBPosition = CGPointZero;
  CGSize patchBSize = CGSizeMake(20, 10);
  NSMutableArray<DEPortModel *> *patchBInputs = [NSMutableArray new];
  DEPortModel *patchBInput = [[DEPortModel alloc] initWithName:nil
                                                    identifier:200
                                                           tag:200
                                                      typeInfo:typeInfo
                                                  defaultValue:valueZero
                                                    editorData:portEditorData
                                                  loopBehavior:DEPortLoopBehavior::InputLoop
                                                 virtualPortID:DEIdentifierInvalid];
  [patchBInputs addObject:patchBInput];
  DEPortModel *patchBInput2 = [[DEPortModel alloc] initWithName:nil
                                                     identifier:201
                                                            tag:201
                                                       typeInfo:typeInfo
                                                   defaultValue:valueZero
                                                     editorData:portEditorData
                                                   loopBehavior:DEPortLoopBehavior::InputLoop
                                                  virtualPortID:DEIdentifierInvalid];
  [patchBInputs addObject:patchBInput2];
  NSMutableArray<DEPortModel *> *patchBOutputs = [NSMutableArray new];
  DEPortModel *patchBOutput = [[DEPortModel alloc] initWithName:nil
                                                     identifier:210
                                                            tag:210
                                                       typeInfo:typeInfo
                                                   defaultValue:valueZero
                                                     editorData:portEditorData
                                                   loopBehavior:DEPortLoopBehavior::InputLoop
                                                  virtualPortID:DEIdentifierInvalid];
  [patchBOutputs addObject:patchBOutput];
  DEPatchLayoutInformation *patchBInfo = [[DEPatchLayoutInformation alloc] initWithPosition:patchBPosition
                                                                                       size:patchBSize
                                                                                     inputs:patchBInputs
                                                                                    outputs:patchBOutputs];
  DEIdentifier patchBIdentifier = 2;

  // patch C
  CGPoint patchCPosition = CGPointMake(0, 2);
  CGSize patchCSize = CGSizeMake(20, 10);
  NSMutableArray<DEPortModel *> *patchCInputs = [NSMutableArray new];
  DEPortModel *patchCInput = [[DEPortModel alloc] initWithName:nil
                                                    identifier:300
                                                           tag:300
                                                      typeInfo:typeInfo
                                                  defaultValue:[DEValue valueWithFloat:0]
                                                    editorData:portEditorData
                                                  loopBehavior:DEPortLoopBehavior::InputLoop
                                                 virtualPortID:DEIdentifierInvalid];
  [patchCInputs addObject:patchCInput];
  DEPortModel *patchCInput2 = [[DEPortModel alloc] initWithName:nil
                                                     identifier:301
                                                            tag:301
                                                       typeInfo:typeInfo
                                                   defaultValue:valueZero
                                                     editorData:portEditorData
                                                   loopBehavior:DEPortLoopBehavior::InputLoop
                                                  virtualPortID:DEIdentifierInvalid];
  [patchCInputs addObject:patchCInput2];
  NSMutableArray<DEPortModel *> *patchCOutputs = [NSMutableArray new];
  DEPortModel *patchCOutput = [[DEPortModel alloc] initWithName:nil
                                                     identifier:310
                                                            tag:310
                                                       typeInfo:typeInfo
                                                   defaultValue:valueZero
                                                     editorData:portEditorData
                                                   loopBehavior:DEPortLoopBehavior::InputLoop
                                                  virtualPortID:DEIdentifierInvalid];
  [patchCOutputs addObject:patchCOutput];
  DEPatchLayoutInformation *patchCInfo = [[DEPatchLayoutInformation alloc] initWithPosition:patchCPosition
                                                                                       size:patchCSize
                                                                                     inputs:patchCInputs
                                                                                    outputs:patchCOutputs];
  DEIdentifier patchCIdentifier = 3;

  // patch D
  CGPoint patchDPosition = CGPointMake(0, 2);
  CGSize patchDSize = CGSizeMake(20, 10);
  NSMutableArray<DEPortModel *> *patchDInputs = [NSMutableArray new];
  DEPortModel *patchDInput = [[DEPortModel alloc] initWithName:nil
                                                    identifier:400
                                                           tag:400
                                                      typeInfo:typeInfo
                                                  defaultValue:[DEValue valueWithFloat:0]
                                                    editorData:portEditorData
                                                  loopBehavior:DEPortLoopBehavior::InputLoop
                                                 virtualPortID:DEIdentifierInvalid];
  [patchDInputs addObject:patchDInput];
  NSMutableArray<DEPortModel *> *patchDOutputs = [NSMutableArray new];
  DEPortModel *patchDOutput = [[DEPortModel alloc] initWithName:nil
                                                     identifier:410
                                                            tag:410
                                                       typeInfo:typeInfo
                                                   defaultValue:valueZero
                                                     editorData:portEditorData
                                                   loopBehavior:DEPortLoopBehavior::InputLoop
                                                  virtualPortID:DEIdentifierInvalid];
  [patchDOutputs addObject:patchDOutput];
  DEPatchLayoutInformation *patchDInfo = [[DEPatchLayoutInformation alloc] initWithPosition:patchDPosition
                                                                                       size:patchDSize
                                                                                     inputs:patchDInputs
                                                                                    outputs:patchDOutputs];
  DEIdentifier patchDIdentifier = 4;

  // CONNECTIONS
  NSMutableArray<DEConnectionModel *> *connections = [NSMutableArray new];
  // A to B
  DEConnectionModel *aToB = [[DEConnectionModel alloc] initWithFromPort:110
                                                              fromPatch:patchAIdentifier
                                                                 toPort:200
                                                                toPatch:patchBIdentifier];
  [connections addObject:aToB];
  // C to D
  DEConnectionModel *cToD = [[DEConnectionModel alloc] initWithFromPort:310
                                                              fromPatch:patchCIdentifier
                                                                 toPort:400
                                                                toPatch:patchDIdentifier];
  [connections addObject:cToD];

  // CALL AUTOLAYOUT
  DEPatchLayoutManager *patchLayoutManager = [DEPatchLayoutManager new];
  NSMutableDictionary<NSNumber *, DEPatchLayoutInformation *> *selectionAndInfo = [NSMutableDictionary new];
  selectionAndInfo[@(patchAIdentifier)] = patchAInfo;
  selectionAndInfo[@(patchBIdentifier)] = patchBInfo;
  selectionAndInfo[@(patchCIdentifier)] = patchCInfo;
  selectionAndInfo[@(patchDIdentifier)] = patchDInfo;

  NSMutableDictionary<NSNumber *, NSMutableSet<NSNumber *> *> *commentsToContainedPatchesAndComments =
    [NSMutableDictionary new];
  NSDictionary<NSNumber *, NSNumber *> *patchToSmallestContainingComment = [NSDictionary new];
  NSDictionary<NSNumber *, DEPatchLayoutInformation *> *patchPositions =
    [patchLayoutManager autoLayoutPatches:selectionAndInfo
                                connections:[connections copy]
                            portOffsetsByID:@{}
      commentsToContainedPatchesAndComments:commentsToContainedPatchesAndComments
           patchToSmallestContainingComment:patchToSmallestContainingComment];

  [self assertValidLayout:patchPositions
                selection:selectionAndInfo
              connections:connections
                 comments:commentsToContainedPatchesAndComments
                   owners:patchToSmallestContainingComment];
}

#pragma mark - Comment tests

// A, B, and C in comment
// Only A and B selected
// A and B adjust, C does not, comment does not
- (void)test_not_all_patches_in_comment_selected
{
  // things to reuse
  DETypeInfo *typeInfo = [[DETypeInfo alloc] initWithType:DEValueType::FLOAT
                                                  subtype:{.floatSubtype = DEValueSubtypeFloat::Generic}
                                             maximumValue:[DEValue valueWithFloat:1]
                                             minimumValue:[DEValue valueWithFloat:0]
                                        autoSentinelValue:nil
                                         dependencyVector:{}];
  DEPortEditorData *portEditorData = [DEPortEditorData defaultEditorData];
  DEValue *valueZero = [DEValue valueWithFloat:0];

  // PATCHES
  // patch A
  CGPoint patchAPosition = CGPointZero;
  CGSize patchASize = CGSizeMake(20, 10);
  NSMutableArray<DEPortModel *> *patchAInputs = [NSMutableArray new];
  NSMutableArray<DEPortModel *> *patchAOutputs = [NSMutableArray new];
  DEPortModel *patchAOutput = [[DEPortModel alloc] initWithName:nil
                                                     identifier:110
                                                            tag:110
                                                       typeInfo:typeInfo
                                                   defaultValue:valueZero
                                                     editorData:portEditorData
                                                   loopBehavior:DEPortLoopBehavior::InputLoop
                                                  virtualPortID:DEIdentifierInvalid];
  [patchAOutputs addObject:patchAOutput];
  DEPatchLayoutInformation *patchAInfo = [[DEPatchLayoutInformation alloc] initWithPosition:patchAPosition
                                                                                       size:patchASize
                                                                                     inputs:patchAInputs
                                                                                    outputs:patchAOutputs];
  DEIdentifier patchAIdentifier = 1;

  // patch B
  CGPoint patchBPosition = CGPointZero;
  CGSize patchBSize = CGSizeMake(20, 10);
  NSMutableArray<DEPortModel *> *patchBInputs = [NSMutableArray new];
  DEPortModel *patchBInput = [[DEPortModel alloc] initWithName:nil
                                                    identifier:200
                                                           tag:200
                                                      typeInfo:typeInfo
                                                  defaultValue:valueZero
                                                    editorData:portEditorData
                                                  loopBehavior:DEPortLoopBehavior::InputLoop
                                                 virtualPortID:DEIdentifierInvalid];
  [patchBInputs addObject:patchBInput];
  DEPortModel *patchBInput2 = [[DEPortModel alloc] initWithName:nil
                                                     identifier:201
                                                            tag:201
                                                       typeInfo:typeInfo
                                                   defaultValue:valueZero
                                                     editorData:portEditorData
                                                   loopBehavior:DEPortLoopBehavior::InputLoop
                                                  virtualPortID:DEIdentifierInvalid];
  [patchBInputs addObject:patchBInput2];
  NSMutableArray<DEPortModel *> *patchBOutputs = [NSMutableArray new];
  DEPortModel *patchBOutput = [[DEPortModel alloc] initWithName:nil
                                                     identifier:210
                                                            tag:210
                                                       typeInfo:typeInfo
                                                   defaultValue:valueZero
                                                     editorData:portEditorData
                                                   loopBehavior:DEPortLoopBehavior::InputLoop
                                                  virtualPortID:DEIdentifierInvalid];
  [patchBOutputs addObject:patchBOutput];
  DEPatchLayoutInformation *patchBInfo = [[DEPatchLayoutInformation alloc] initWithPosition:patchBPosition
                                                                                       size:patchBSize
                                                                                     inputs:patchBInputs
                                                                                    outputs:patchBOutputs];
  DEIdentifier patchBIdentifier = 2;

  // CONNECTIONS
  NSMutableArray<DEConnectionModel *> *connections = [NSMutableArray new];
  // A to B
  DEConnectionModel *aToB = [[DEConnectionModel alloc] initWithFromPort:110
                                                              fromPatch:patchAIdentifier
                                                                 toPort:200
                                                                toPatch:patchBIdentifier];
  [connections addObject:aToB];

  // CALL AUTOLAYOUT
  DEPatchLayoutManager *patchLayoutManager = [DEPatchLayoutManager new];
  NSMutableDictionary<NSNumber *, DEPatchLayoutInformation *> *selectionAndInfo = [NSMutableDictionary new];
  selectionAndInfo[@(patchAIdentifier)] = patchAInfo;
  selectionAndInfo[@(patchBIdentifier)] = patchBInfo;

  NSMutableDictionary<NSNumber *, NSMutableSet<NSNumber *> *> *commentsToContainedPatchesAndComments =
    [NSMutableDictionary new];
  NSMutableDictionary<NSNumber *, NSNumber *> *patchToSmallestContainingComment = [NSMutableDictionary new];
  NSDictionary<NSNumber *, DEPatchLayoutInformation *> *patchPositions =
    [patchLayoutManager autoLayoutPatches:selectionAndInfo
                                connections:[connections copy]
                            portOffsetsByID:@{}
      commentsToContainedPatchesAndComments:commentsToContainedPatchesAndComments
           patchToSmallestContainingComment:patchToSmallestContainingComment];

  [self assertValidLayout:patchPositions
                selection:selectionAndInfo
              connections:connections
                 comments:commentsToContainedPatchesAndComments
                   owners:patchToSmallestContainingComment];
}

// A, B, and C in comment and selected
// A, B, and C adjust, comment repositions and resizes
- (void)test_all_patches_in_comment_selected
{
  // things to reuse
  DETypeInfo *typeInfo = [[DETypeInfo alloc] initWithType:DEValueType::FLOAT
                                                  subtype:{.floatSubtype = DEValueSubtypeFloat::Generic}
                                             maximumValue:[DEValue valueWithFloat:1]
                                             minimumValue:[DEValue valueWithFloat:0]
                                        autoSentinelValue:nil
                                         dependencyVector:{}];
  DEPortEditorData *portEditorData = [DEPortEditorData defaultEditorData];
  DEValue *valueZero = [DEValue valueWithFloat:0];

  // PATCHES
  // patch A
  CGPoint patchAPosition = CGPointZero;
  CGSize patchASize = CGSizeMake(20, 10);
  NSMutableArray<DEPortModel *> *patchAInputs = [NSMutableArray new];
  NSMutableArray<DEPortModel *> *patchAOutputs = [NSMutableArray new];
  DEPortModel *patchAOutput = [[DEPortModel alloc] initWithName:nil
                                                     identifier:110
                                                            tag:110
                                                       typeInfo:typeInfo
                                                   defaultValue:valueZero
                                                     editorData:portEditorData
                                                   loopBehavior:DEPortLoopBehavior::InputLoop
                                                  virtualPortID:DEIdentifierInvalid];
  [patchAOutputs addObject:patchAOutput];
  DEPatchLayoutInformation *patchAInfo = [[DEPatchLayoutInformation alloc] initWithPosition:patchAPosition
                                                                                       size:patchASize
                                                                                     inputs:patchAInputs
                                                                                    outputs:patchAOutputs];
  DEIdentifier patchAIdentifier = 1;

  // patch B
  CGPoint patchBPosition = CGPointZero;
  CGSize patchBSize = CGSizeMake(20, 10);
  NSMutableArray<DEPortModel *> *patchBInputs = [NSMutableArray new];
  DEPortModel *patchBInput = [[DEPortModel alloc] initWithName:nil
                                                    identifier:200
                                                           tag:200
                                                      typeInfo:typeInfo
                                                  defaultValue:valueZero
                                                    editorData:portEditorData
                                                  loopBehavior:DEPortLoopBehavior::InputLoop
                                                 virtualPortID:DEIdentifierInvalid];
  [patchBInputs addObject:patchBInput];
  NSMutableArray<DEPortModel *> *patchBOutputs = [NSMutableArray new];
  DEPortModel *patchBOutput = [[DEPortModel alloc] initWithName:nil
                                                     identifier:210
                                                            tag:210
                                                       typeInfo:typeInfo
                                                   defaultValue:valueZero
                                                     editorData:portEditorData
                                                   loopBehavior:DEPortLoopBehavior::InputLoop
                                                  virtualPortID:DEIdentifierInvalid];
  [patchBOutputs addObject:patchBOutput];
  DEPatchLayoutInformation *patchBInfo = [[DEPatchLayoutInformation alloc] initWithPosition:patchBPosition
                                                                                       size:patchBSize
                                                                                     inputs:patchBInputs
                                                                                    outputs:patchBOutputs];
  DEIdentifier patchBIdentifier = 2;

  // patch C
  CGPoint patchCPosition = CGPointZero;
  CGSize patchCSize = CGSizeMake(20, 10);
  NSMutableArray<DEPortModel *> *patchCInputs = [NSMutableArray new];
  DEPortModel *patchCInput = [[DEPortModel alloc] initWithName:nil
                                                    identifier:300
                                                           tag:300
                                                      typeInfo:typeInfo
                                                  defaultValue:[DEValue valueWithFloat:0]
                                                    editorData:portEditorData
                                                  loopBehavior:DEPortLoopBehavior::InputLoop
                                                 virtualPortID:DEIdentifierInvalid];
  [patchCInputs addObject:patchCInput];
  NSMutableArray<DEPortModel *> *patchCOutputs = [NSMutableArray new];
  DEPortModel *patchCOutput = [[DEPortModel alloc] initWithName:nil
                                                     identifier:310
                                                            tag:310
                                                       typeInfo:typeInfo
                                                   defaultValue:valueZero
                                                     editorData:portEditorData
                                                   loopBehavior:DEPortLoopBehavior::InputLoop
                                                  virtualPortID:DEIdentifierInvalid];
  [patchCOutputs addObject:patchCOutput];
  DEPatchLayoutInformation *patchCInfo = [[DEPatchLayoutInformation alloc] initWithPosition:patchCPosition
                                                                                       size:patchCSize
                                                                                     inputs:patchCInputs
                                                                                    outputs:patchCOutputs];
  DEIdentifier patchCIdentifier = 3;

  // comment patch
  CGPoint commentPatchPosition = CGPointMake(-2, -2);
  CGSize commentPatchSize = CGSizeMake(50, 30);
  NSMutableArray<DEPortModel *> *commentPatchInputs = [NSMutableArray new];
  NSMutableArray<DEPortModel *> *commentPatchOutputs = [NSMutableArray new];
  DEPatchLayoutInformation *commentPatchInfo = [[DEPatchLayoutInformation alloc] initWithPosition:commentPatchPosition
                                                                                             size:commentPatchSize
                                                                                           inputs:commentPatchInputs
                                                                                          outputs:commentPatchOutputs];
  DEIdentifier commentPatchIdentifier = 4;

  // CONNECTIONS
  NSMutableArray<DEConnectionModel *> *connections = [NSMutableArray new];
  // A to B
  DEConnectionModel *aToB = [[DEConnectionModel alloc] initWithFromPort:110
                                                              fromPatch:patchAIdentifier
                                                                 toPort:200
                                                                toPatch:patchBIdentifier];
  [connections addObject:aToB];
  // B to C
  DEConnectionModel *bToC = [[DEConnectionModel alloc] initWithFromPort:210
                                                              fromPatch:patchBIdentifier
                                                                 toPort:300
                                                                toPatch:patchCIdentifier];
  [connections addObject:bToC];

  // CALL AUTOLAYOUT
  DEPatchLayoutManager *patchLayoutManager = [DEPatchLayoutManager new];
  NSMutableDictionary<NSNumber *, DEPatchLayoutInformation *> *selectionAndInfo = [NSMutableDictionary new];
  selectionAndInfo[@(patchAIdentifier)] = patchAInfo;
  selectionAndInfo[@(patchBIdentifier)] = patchBInfo;
  selectionAndInfo[@(patchCIdentifier)] = patchCInfo;
  selectionAndInfo[@(commentPatchIdentifier)] = commentPatchInfo;

  NSMutableDictionary<NSNumber *, NSMutableSet<NSNumber *> *> *commentsToContainedPatchesAndComments =
    [NSMutableDictionary new];
  commentsToContainedPatchesAndComments[@(commentPatchIdentifier)] = [NSMutableSet new];
  [commentsToContainedPatchesAndComments[@(commentPatchIdentifier)] addObject:@(patchAIdentifier)];
  [commentsToContainedPatchesAndComments[@(commentPatchIdentifier)] addObject:@(patchBIdentifier)];
  [commentsToContainedPatchesAndComments[@(commentPatchIdentifier)] addObject:@(patchCIdentifier)];
  NSMutableDictionary<NSNumber *, NSNumber *> *patchToSmallestContainingComment = [NSMutableDictionary new];
  patchToSmallestContainingComment[@(patchAIdentifier)] = @(commentPatchIdentifier);
  patchToSmallestContainingComment[@(patchBIdentifier)] = @(commentPatchIdentifier);
  patchToSmallestContainingComment[@(patchCIdentifier)] = @(commentPatchIdentifier);
  NSDictionary<NSNumber *, DEPatchLayoutInformation *> *patchPositions =
    [patchLayoutManager autoLayoutPatches:selectionAndInfo
                                connections:[connections copy]
                            portOffsetsByID:@{}
      commentsToContainedPatchesAndComments:commentsToContainedPatchesAndComments
           patchToSmallestContainingComment:patchToSmallestContainingComment];

  [self assertValidLayout:patchPositions
                selection:selectionAndInfo
              connections:connections
                 comments:commentsToContainedPatchesAndComments
                   owners:patchToSmallestContainingComment];
}

// A and D outside of comment
// B and C inside of comment
// A -> B -> C -> D
- (void)test_all_patches_in_comment_and_patches_outside_comment_selected
{
  // things to reuse
  DETypeInfo *typeInfo = [[DETypeInfo alloc] initWithType:DEValueType::FLOAT
                                                  subtype:{.floatSubtype = DEValueSubtypeFloat::Generic}
                                             maximumValue:[DEValue valueWithFloat:1]
                                             minimumValue:[DEValue valueWithFloat:0]
                                        autoSentinelValue:nil
                                         dependencyVector:{}];
  DEPortEditorData *portEditorData = [DEPortEditorData defaultEditorData];
  DEValue *valueZero = [DEValue valueWithFloat:0];

  // PATCHES
  // patch A
  CGPoint patchAPosition = CGPointZero;
  CGSize patchASize = CGSizeMake(20, 10);
  NSMutableArray<DEPortModel *> *patchAInputs = [NSMutableArray new];
  NSMutableArray<DEPortModel *> *patchAOutputs = [NSMutableArray new];
  DEPortModel *patchAOutput = [[DEPortModel alloc] initWithName:nil
                                                     identifier:110
                                                            tag:110
                                                       typeInfo:typeInfo
                                                   defaultValue:valueZero
                                                     editorData:portEditorData
                                                   loopBehavior:DEPortLoopBehavior::InputLoop
                                                  virtualPortID:DEIdentifierInvalid];
  [patchAOutputs addObject:patchAOutput];
  DEPatchLayoutInformation *patchAInfo = [[DEPatchLayoutInformation alloc] initWithPosition:patchAPosition
                                                                                       size:patchASize
                                                                                     inputs:patchAInputs
                                                                                    outputs:patchAOutputs];
  DEIdentifier patchAIdentifier = 1;

  // patch B
  CGPoint patchBPosition = CGPointMake(30, 0);
  CGSize patchBSize = CGSizeMake(20, 10);
  NSMutableArray<DEPortModel *> *patchBInputs = [NSMutableArray new];
  DEPortModel *patchBInput = [[DEPortModel alloc] initWithName:nil
                                                    identifier:200
                                                           tag:200
                                                      typeInfo:typeInfo
                                                  defaultValue:valueZero
                                                    editorData:portEditorData
                                                  loopBehavior:DEPortLoopBehavior::InputLoop
                                                 virtualPortID:DEIdentifierInvalid];
  [patchBInputs addObject:patchBInput];
  NSMutableArray<DEPortModel *> *patchBOutputs = [NSMutableArray new];
  DEPortModel *patchBOutput = [[DEPortModel alloc] initWithName:nil
                                                     identifier:210
                                                            tag:210
                                                       typeInfo:typeInfo
                                                   defaultValue:valueZero
                                                     editorData:portEditorData
                                                   loopBehavior:DEPortLoopBehavior::InputLoop
                                                  virtualPortID:DEIdentifierInvalid];
  [patchBOutputs addObject:patchBOutput];
  DEPatchLayoutInformation *patchBInfo = [[DEPatchLayoutInformation alloc] initWithPosition:patchBPosition
                                                                                       size:patchBSize
                                                                                     inputs:patchBInputs
                                                                                    outputs:patchBOutputs];
  DEIdentifier patchBIdentifier = 2;

  // patch C
  CGPoint patchCPosition = CGPointMake(60, 2);
  CGSize patchCSize = CGSizeMake(20, 10);
  NSMutableArray<DEPortModel *> *patchCInputs = [NSMutableArray new];
  DEPortModel *patchCInput = [[DEPortModel alloc] initWithName:nil
                                                    identifier:300
                                                           tag:300
                                                      typeInfo:typeInfo
                                                  defaultValue:[DEValue valueWithFloat:0]
                                                    editorData:portEditorData
                                                  loopBehavior:DEPortLoopBehavior::InputLoop
                                                 virtualPortID:DEIdentifierInvalid];
  [patchCInputs addObject:patchCInput];
  NSMutableArray<DEPortModel *> *patchCOutputs = [NSMutableArray new];
  DEPortModel *patchCOutput = [[DEPortModel alloc] initWithName:nil
                                                     identifier:310
                                                            tag:310
                                                       typeInfo:typeInfo
                                                   defaultValue:valueZero
                                                     editorData:portEditorData
                                                   loopBehavior:DEPortLoopBehavior::InputLoop
                                                  virtualPortID:DEIdentifierInvalid];
  [patchCOutputs addObject:patchCOutput];
  DEPatchLayoutInformation *patchCInfo = [[DEPatchLayoutInformation alloc] initWithPosition:patchCPosition
                                                                                       size:patchCSize
                                                                                     inputs:patchCInputs
                                                                                    outputs:patchCOutputs];
  DEIdentifier patchCIdentifier = 3;

  // patch D
  CGPoint patchDPosition = CGPointMake(90, 2);
  CGSize patchDSize = CGSizeMake(20, 10);
  NSMutableArray<DEPortModel *> *patchDInputs = [NSMutableArray new];
  DEPortModel *patchDInput = [[DEPortModel alloc] initWithName:nil
                                                    identifier:400
                                                           tag:400
                                                      typeInfo:typeInfo
                                                  defaultValue:[DEValue valueWithFloat:0]
                                                    editorData:portEditorData
                                                  loopBehavior:DEPortLoopBehavior::InputLoop
                                                 virtualPortID:DEIdentifierInvalid];
  [patchDInputs addObject:patchDInput];
  NSMutableArray<DEPortModel *> *patchDOutputs = [NSMutableArray new];
  DEPortModel *patchDOutput = [[DEPortModel alloc] initWithName:nil
                                                     identifier:410
                                                            tag:410
                                                       typeInfo:typeInfo
                                                   defaultValue:valueZero
                                                     editorData:portEditorData
                                                   loopBehavior:DEPortLoopBehavior::InputLoop
                                                  virtualPortID:DEIdentifierInvalid];
  [patchDOutputs addObject:patchDOutput];
  DEPatchLayoutInformation *patchDInfo = [[DEPatchLayoutInformation alloc] initWithPosition:patchDPosition
                                                                                       size:patchDSize
                                                                                     inputs:patchDInputs
                                                                                    outputs:patchDOutputs];
  DEIdentifier patchDIdentifier = 4;

  // comment patch
  CGPoint commentPatchPosition = CGPointMake(20, -4);
  CGSize commentPatchSize = CGSizeMake(80, 30);
  NSMutableArray<DEPortModel *> *commentPatchInputs = [NSMutableArray new];
  NSMutableArray<DEPortModel *> *commentPatchOutputs = [NSMutableArray new];
  DEPatchLayoutInformation *commentPatchInfo = [[DEPatchLayoutInformation alloc] initWithPosition:commentPatchPosition
                                                                                             size:commentPatchSize
                                                                                           inputs:commentPatchInputs
                                                                                          outputs:commentPatchOutputs];
  DEIdentifier commentPatchIdentifier = 5;

  // CONNECTIONS
  NSMutableArray<DEConnectionModel *> *connections = [NSMutableArray new];
  // A to B
  DEConnectionModel *aToB = [[DEConnectionModel alloc] initWithFromPort:110
                                                              fromPatch:patchAIdentifier
                                                                 toPort:200
                                                                toPatch:patchBIdentifier];
  [connections addObject:aToB];
  // B to C
  DEConnectionModel *bToC = [[DEConnectionModel alloc] initWithFromPort:210
                                                              fromPatch:patchBIdentifier
                                                                 toPort:300
                                                                toPatch:patchCIdentifier];
  [connections addObject:bToC];
  // C to D
  DEConnectionModel *cToD = [[DEConnectionModel alloc] initWithFromPort:310
                                                              fromPatch:patchCIdentifier
                                                                 toPort:400
                                                                toPatch:patchDIdentifier];
  [connections addObject:cToD];

  // CALL AUTOLAYOUT
  DEPatchLayoutManager *patchLayoutManager = [DEPatchLayoutManager new];
  NSMutableDictionary<NSNumber *, DEPatchLayoutInformation *> *selectionAndInfo = [NSMutableDictionary new];
  selectionAndInfo[@(patchAIdentifier)] = patchAInfo;
  selectionAndInfo[@(patchBIdentifier)] = patchBInfo;
  selectionAndInfo[@(patchCIdentifier)] = patchCInfo;
  selectionAndInfo[@(patchDIdentifier)] = patchDInfo;
  selectionAndInfo[@(commentPatchIdentifier)] = commentPatchInfo;

  NSMutableDictionary<NSNumber *, NSMutableSet<NSNumber *> *> *commentsToContainedPatchesAndComments =
    [NSMutableDictionary new];
  commentsToContainedPatchesAndComments[@(commentPatchIdentifier)] = [NSMutableSet new];
  [commentsToContainedPatchesAndComments[@(commentPatchIdentifier)] addObject:@(patchBIdentifier)];
  [commentsToContainedPatchesAndComments[@(commentPatchIdentifier)] addObject:@(patchCIdentifier)];
  NSMutableDictionary<NSNumber *, NSNumber *> *patchToSmallestContainingComment = [NSMutableDictionary new];
  patchToSmallestContainingComment[@(patchBIdentifier)] = @(commentPatchIdentifier);
  patchToSmallestContainingComment[@(patchCIdentifier)] = @(commentPatchIdentifier);
  NSDictionary<NSNumber *, DEPatchLayoutInformation *> *patchPositions =
    [patchLayoutManager autoLayoutPatches:selectionAndInfo
                                connections:[connections copy]
                            portOffsetsByID:@{}
      commentsToContainedPatchesAndComments:commentsToContainedPatchesAndComments
           patchToSmallestContainingComment:patchToSmallestContainingComment];

  [self assertValidLayout:patchPositions
                selection:selectionAndInfo
              connections:connections
                 comments:commentsToContainedPatchesAndComments
                   owners:patchToSmallestContainingComment];
}

// A and B inside of nested comments
- (void)test_nested_comment
{
  // things to reuse
  DETypeInfo *typeInfo = [[DETypeInfo alloc] initWithType:DEValueType::FLOAT
                                                  subtype:{.floatSubtype = DEValueSubtypeFloat::Generic}
                                             maximumValue:[DEValue valueWithFloat:1]
                                             minimumValue:[DEValue valueWithFloat:0]
                                        autoSentinelValue:nil
                                         dependencyVector:{}];
  DEPortEditorData *portEditorData = [DEPortEditorData defaultEditorData];
  DEValue *valueZero = [DEValue valueWithFloat:0];

  // PATCHES
  // patch A
  CGPoint patchAPosition = CGPointZero;
  CGSize patchASize = CGSizeMake(20, 10);
  NSMutableArray<DEPortModel *> *patchAInputs = [NSMutableArray new];
  NSMutableArray<DEPortModel *> *patchAOutputs = [NSMutableArray new];
  DEPortModel *patchAOutput = [[DEPortModel alloc] initWithName:nil
                                                     identifier:110
                                                            tag:110
                                                       typeInfo:typeInfo
                                                   defaultValue:valueZero
                                                     editorData:portEditorData
                                                   loopBehavior:DEPortLoopBehavior::InputLoop
                                                  virtualPortID:DEIdentifierInvalid];
  [patchAOutputs addObject:patchAOutput];
  DEPatchLayoutInformation *patchAInfo = [[DEPatchLayoutInformation alloc] initWithPosition:patchAPosition
                                                                                       size:patchASize
                                                                                     inputs:patchAInputs
                                                                                    outputs:patchAOutputs];
  DEIdentifier patchAIdentifier = 1;

  // patch B
  CGPoint patchBPosition = CGPointZero;
  CGSize patchBSize = CGSizeMake(20, 10);
  NSMutableArray<DEPortModel *> *patchBInputs = [NSMutableArray new];
  DEPortModel *patchBInput = [[DEPortModel alloc] initWithName:nil
                                                    identifier:200
                                                           tag:200
                                                      typeInfo:typeInfo
                                                  defaultValue:valueZero
                                                    editorData:portEditorData
                                                  loopBehavior:DEPortLoopBehavior::InputLoop
                                                 virtualPortID:DEIdentifierInvalid];
  [patchBInputs addObject:patchBInput];
  NSMutableArray<DEPortModel *> *patchBOutputs = [NSMutableArray new];
  DEPortModel *patchBOutput = [[DEPortModel alloc] initWithName:nil
                                                     identifier:210
                                                            tag:210
                                                       typeInfo:typeInfo
                                                   defaultValue:valueZero
                                                     editorData:portEditorData
                                                   loopBehavior:DEPortLoopBehavior::InputLoop
                                                  virtualPortID:DEIdentifierInvalid];
  [patchBOutputs addObject:patchBOutput];
  DEPatchLayoutInformation *patchBInfo = [[DEPatchLayoutInformation alloc] initWithPosition:patchBPosition
                                                                                       size:patchBSize
                                                                                     inputs:patchBInputs
                                                                                    outputs:patchBOutputs];
  DEIdentifier patchBIdentifier = 2;

  // smaller comment patch
  CGPoint smallerCommentPatchPosition = CGPointMake(-2, -2);
  CGSize smallerCommentPatchSize = CGSizeMake(50, 30);
  NSMutableArray<DEPortModel *> *smallerCommentPatchInputs = [NSMutableArray new];
  NSMutableArray<DEPortModel *> *smallerCommentPatchOutputs = [NSMutableArray new];
  DEPatchLayoutInformation *smallerCommentPatchInfo =
    [[DEPatchLayoutInformation alloc] initWithPosition:smallerCommentPatchPosition
                                                  size:smallerCommentPatchSize
                                                inputs:smallerCommentPatchInputs
                                               outputs:smallerCommentPatchOutputs];
  DEIdentifier smallerCommentPatchIdentifier = 3;

  // larger comment patch
  CGPoint largerCommentPatchPosition = CGPointMake(-4, -4);
  CGSize largerCommentPatchSize = CGSizeMake(100, 60);
  NSMutableArray<DEPortModel *> *largerCommentPatchInputs = [NSMutableArray new];
  NSMutableArray<DEPortModel *> *largerCommentPatchOutputs = [NSMutableArray new];
  DEPatchLayoutInformation *largerCommentPatchInfo =
    [[DEPatchLayoutInformation alloc] initWithPosition:largerCommentPatchPosition
                                                  size:largerCommentPatchSize
                                                inputs:largerCommentPatchInputs
                                               outputs:largerCommentPatchOutputs];
  DEIdentifier largerCommentPatchIdentifier = 4;

  // CONNECTIONS
  NSMutableArray<DEConnectionModel *> *connections = [NSMutableArray new];
  // A to B
  DEConnectionModel *aToB = [[DEConnectionModel alloc] initWithFromPort:110
                                                              fromPatch:patchAIdentifier
                                                                 toPort:200
                                                                toPatch:patchBIdentifier];
  [connections addObject:aToB];

  // CALL AUTOLAYOUT
  DEPatchLayoutManager *patchLayoutManager = [DEPatchLayoutManager new];
  NSMutableDictionary<NSNumber *, DEPatchLayoutInformation *> *selectionAndInfo = [NSMutableDictionary new];
  selectionAndInfo[@(patchAIdentifier)] = patchAInfo;
  selectionAndInfo[@(patchBIdentifier)] = patchBInfo;
  selectionAndInfo[@(smallerCommentPatchIdentifier)] = smallerCommentPatchInfo;
  selectionAndInfo[@(largerCommentPatchIdentifier)] = largerCommentPatchInfo;

  NSMutableDictionary<NSNumber *, NSMutableSet<NSNumber *> *> *commentsToContainedPatchesAndComments =
    [NSMutableDictionary new];
  commentsToContainedPatchesAndComments[@(smallerCommentPatchIdentifier)] = [NSMutableSet new];
  [commentsToContainedPatchesAndComments[@(smallerCommentPatchIdentifier)] addObject:@(patchAIdentifier)];
  [commentsToContainedPatchesAndComments[@(smallerCommentPatchIdentifier)] addObject:@(patchBIdentifier)];
  commentsToContainedPatchesAndComments[@(largerCommentPatchIdentifier)] = [NSMutableSet new];
  [commentsToContainedPatchesAndComments[@(largerCommentPatchIdentifier)] addObject:@(smallerCommentPatchIdentifier)];
  NSMutableDictionary<NSNumber *, NSNumber *> *patchToSmallestContainingComment = [NSMutableDictionary new];
  patchToSmallestContainingComment[@(patchAIdentifier)] = @(smallerCommentPatchIdentifier);
  patchToSmallestContainingComment[@(patchBIdentifier)] = @(smallerCommentPatchIdentifier);
  patchToSmallestContainingComment[@(smallerCommentPatchIdentifier)] = @(largerCommentPatchIdentifier);
  NSDictionary<NSNumber *, DEPatchLayoutInformation *> *patchPositions =
    [patchLayoutManager autoLayoutPatches:selectionAndInfo
                                connections:[connections copy]
                            portOffsetsByID:@{}
      commentsToContainedPatchesAndComments:commentsToContainedPatchesAndComments
           patchToSmallestContainingComment:patchToSmallestContainingComment];

  [self assertValidLayout:patchPositions
                selection:selectionAndInfo
              connections:connections
                 comments:commentsToContainedPatchesAndComments
                   owners:patchToSmallestContainingComment];

  selectionAndInfo[@5] = [[DEPatchLayoutInformation alloc] initWithPosition:CGPointMake(-6, -6)
                                                                       size:CGSizeMake(120, 80)
                                                                     inputs:@[]
                                                                    outputs:@[]];
  commentsToContainedPatchesAndComments[@5] = [NSMutableSet setWithObjects:@3, @4, nil];
  patchToSmallestContainingComment[@4] = @5;
  NSDictionary<NSNumber *, DEPatchLayoutInformation *> *threeLevelLayout =
    [patchLayoutManager autoLayoutPatches:selectionAndInfo
                                connections:connections
                            portOffsetsByID:@{}
      commentsToContainedPatchesAndComments:commentsToContainedPatchesAndComments
           patchToSmallestContainingComment:patchToSmallestContainingComment];
  [self assertValidLayout:threeLevelLayout
                selection:selectionAndInfo
              connections:connections
                 comments:commentsToContainedPatchesAndComments
                   owners:patchToSmallestContainingComment];
}

#pragma mark - Backwards edge tests

// A -> B -> A
- (void)test_simple_backwards_edge
{
  // things to reuse
  DETypeInfo *typeInfo = [[DETypeInfo alloc] initWithType:DEValueType::FLOAT
                                                  subtype:{.floatSubtype = DEValueSubtypeFloat::Generic}
                                             maximumValue:[DEValue valueWithFloat:1]
                                             minimumValue:[DEValue valueWithFloat:0]
                                        autoSentinelValue:nil
                                         dependencyVector:{}];
  DEPortEditorData *portEditorData = [DEPortEditorData defaultEditorData];
  DEValue *valueZero = [DEValue valueWithFloat:0];

  // PATCHES
  // patch A
  CGPoint patchAPosition = CGPointZero;
  CGSize patchASize = CGSizeMake(20, 10);
  NSMutableArray<DEPortModel *> *patchAInputs = [NSMutableArray new];
  DEPortModel *patchAInput = [[DEPortModel alloc] initWithName:nil
                                                    identifier:100
                                                           tag:100
                                                      typeInfo:typeInfo
                                                  defaultValue:valueZero
                                                    editorData:portEditorData
                                                  loopBehavior:DEPortLoopBehavior::InputLoop
                                                 virtualPortID:DEIdentifierInvalid];
  [patchAInputs addObject:patchAInput];
  NSMutableArray<DEPortModel *> *patchAOutputs = [NSMutableArray new];
  DEPortModel *patchAOutput = [[DEPortModel alloc] initWithName:nil
                                                     identifier:110
                                                            tag:110
                                                       typeInfo:typeInfo
                                                   defaultValue:valueZero
                                                     editorData:portEditorData
                                                   loopBehavior:DEPortLoopBehavior::InputLoop
                                                  virtualPortID:DEIdentifierInvalid];
  [patchAOutputs addObject:patchAOutput];
  DEPatchLayoutInformation *patchAInfo = [[DEPatchLayoutInformation alloc] initWithPosition:patchAPosition
                                                                                       size:patchASize
                                                                                     inputs:patchAInputs
                                                                                    outputs:patchAOutputs];
  DEIdentifier patchAIdentifier = 1;

  // patch B
  CGPoint patchBPosition = CGPointZero;
  CGSize patchBSize = CGSizeMake(20, 10);
  NSMutableArray<DEPortModel *> *patchBInputs = [NSMutableArray new];
  DEPortModel *patchBInput = [[DEPortModel alloc] initWithName:nil
                                                    identifier:200
                                                           tag:200
                                                      typeInfo:typeInfo
                                                  defaultValue:valueZero
                                                    editorData:portEditorData
                                                  loopBehavior:DEPortLoopBehavior::InputLoop
                                                 virtualPortID:DEIdentifierInvalid];
  [patchBInputs addObject:patchBInput];
  NSMutableArray<DEPortModel *> *patchBOutputs = [NSMutableArray new];
  DEPortModel *patchBOutput = [[DEPortModel alloc] initWithName:nil
                                                     identifier:210
                                                            tag:210
                                                       typeInfo:typeInfo
                                                   defaultValue:valueZero
                                                     editorData:portEditorData
                                                   loopBehavior:DEPortLoopBehavior::InputLoop
                                                  virtualPortID:DEIdentifierInvalid];
  [patchBOutputs addObject:patchBOutput];
  DEPatchLayoutInformation *patchBInfo = [[DEPatchLayoutInformation alloc] initWithPosition:patchBPosition
                                                                                       size:patchBSize
                                                                                     inputs:patchBInputs
                                                                                    outputs:patchBOutputs];
  DEIdentifier patchBIdentifier = 2;

  // CONNECTIONS
  NSMutableArray<DEConnectionModel *> *connections = [NSMutableArray new];
  // A to B
  DEConnectionModel *aToB = [[DEConnectionModel alloc] initWithFromPort:110
                                                              fromPatch:patchAIdentifier
                                                                 toPort:200
                                                                toPatch:patchBIdentifier];
  [connections addObject:aToB];
  // B to A
  DEConnectionModel *bToA = [[DEConnectionModel alloc] initWithFromPort:210
                                                              fromPatch:patchBIdentifier
                                                                 toPort:100
                                                                toPatch:patchAIdentifier];
  [connections addObject:bToA];

  // CALL AUTOLAYOUT
  DEPatchLayoutManager *patchLayoutManager = [DEPatchLayoutManager new];
  NSMutableDictionary<NSNumber *, DEPatchLayoutInformation *> *selectionAndInfo = [NSMutableDictionary new];
  selectionAndInfo[@(patchAIdentifier)] = patchAInfo;
  selectionAndInfo[@(patchBIdentifier)] = patchBInfo;

  NSMutableDictionary<NSNumber *, NSMutableSet<NSNumber *> *> *commentsToContainedPatchesAndComments =
    [NSMutableDictionary new];
  NSDictionary<NSNumber *, NSNumber *> *patchToSmallestContainingComment = [NSDictionary new];
  NSDictionary<NSNumber *, DEPatchLayoutInformation *> *patchPositions =
    [patchLayoutManager autoLayoutPatches:selectionAndInfo
                                connections:[connections copy]
                            portOffsetsByID:@{}
      commentsToContainedPatchesAndComments:commentsToContainedPatchesAndComments
           patchToSmallestContainingComment:patchToSmallestContainingComment];

  [self assertValidLayout:patchPositions
                selection:selectionAndInfo
              connections:connections
                 comments:commentsToContainedPatchesAndComments
                   owners:patchToSmallestContainingComment];
}

// A -> B -> C -> A
- (void)test_backwards_edge_in_connection_chain_top
{
  // things to reuse
  DETypeInfo *typeInfo = [[DETypeInfo alloc] initWithType:DEValueType::FLOAT
                                                  subtype:{.floatSubtype = DEValueSubtypeFloat::Generic}
                                             maximumValue:[DEValue valueWithFloat:1]
                                             minimumValue:[DEValue valueWithFloat:0]
                                        autoSentinelValue:nil
                                         dependencyVector:{}];
  DEPortEditorData *portEditorData = [DEPortEditorData defaultEditorData];
  DEValue *valueZero = [DEValue valueWithFloat:0];

  // PATCHES
  // patch A
  CGPoint patchAPosition = CGPointZero;
  CGSize patchASize = CGSizeMake(20, 10);
  NSMutableArray<DEPortModel *> *patchAInputs = [NSMutableArray new];
  DEPortModel *patchAInput = [[DEPortModel alloc] initWithName:nil
                                                    identifier:100
                                                           tag:100
                                                      typeInfo:typeInfo
                                                  defaultValue:valueZero
                                                    editorData:portEditorData
                                                  loopBehavior:DEPortLoopBehavior::InputLoop
                                                 virtualPortID:DEIdentifierInvalid];
  [patchAInputs addObject:patchAInput];
  NSMutableArray<DEPortModel *> *patchAOutputs = [NSMutableArray new];
  DEPortModel *patchAOutput = [[DEPortModel alloc] initWithName:nil
                                                     identifier:110
                                                            tag:110
                                                       typeInfo:typeInfo
                                                   defaultValue:valueZero
                                                     editorData:portEditorData
                                                   loopBehavior:DEPortLoopBehavior::InputLoop
                                                  virtualPortID:DEIdentifierInvalid];
  [patchAOutputs addObject:patchAOutput];
  DEPatchLayoutInformation *patchAInfo = [[DEPatchLayoutInformation alloc] initWithPosition:patchAPosition
                                                                                       size:patchASize
                                                                                     inputs:patchAInputs
                                                                                    outputs:patchAOutputs];
  DEIdentifier patchAIdentifier = 1;

  // patch B
  CGPoint patchBPosition = CGPointZero;
  CGSize patchBSize = CGSizeMake(20, 10);
  NSMutableArray<DEPortModel *> *patchBInputs = [NSMutableArray new];
  DEPortModel *patchBInput = [[DEPortModel alloc] initWithName:nil
                                                    identifier:200
                                                           tag:200
                                                      typeInfo:typeInfo
                                                  defaultValue:valueZero
                                                    editorData:portEditorData
                                                  loopBehavior:DEPortLoopBehavior::InputLoop
                                                 virtualPortID:DEIdentifierInvalid];
  [patchBInputs addObject:patchBInput];
  NSMutableArray<DEPortModel *> *patchBOutputs = [NSMutableArray new];
  DEPortModel *patchBOutput = [[DEPortModel alloc] initWithName:nil
                                                     identifier:210
                                                            tag:210
                                                       typeInfo:typeInfo
                                                   defaultValue:valueZero
                                                     editorData:portEditorData
                                                   loopBehavior:DEPortLoopBehavior::InputLoop
                                                  virtualPortID:DEIdentifierInvalid];
  [patchBOutputs addObject:patchBOutput];
  DEPatchLayoutInformation *patchBInfo = [[DEPatchLayoutInformation alloc] initWithPosition:patchBPosition
                                                                                       size:patchBSize
                                                                                     inputs:patchBInputs
                                                                                    outputs:patchBOutputs];
  DEIdentifier patchBIdentifier = 2;

  // patch C
  CGPoint patchCPosition = CGPointMake(1, 0);
  CGSize patchCSize = CGSizeMake(20, 10);
  NSMutableArray<DEPortModel *> *patchCInputs = [NSMutableArray new];
  DEPortModel *patchCInput = [[DEPortModel alloc] initWithName:nil
                                                    identifier:300
                                                           tag:300
                                                      typeInfo:typeInfo
                                                  defaultValue:[DEValue valueWithFloat:0]
                                                    editorData:portEditorData
                                                  loopBehavior:DEPortLoopBehavior::InputLoop
                                                 virtualPortID:DEIdentifierInvalid];
  [patchCInputs addObject:patchCInput];
  NSMutableArray<DEPortModel *> *patchCOutputs = [NSMutableArray new];
  DEPortModel *patchCOutput = [[DEPortModel alloc] initWithName:nil
                                                     identifier:310
                                                            tag:310
                                                       typeInfo:typeInfo
                                                   defaultValue:valueZero
                                                     editorData:portEditorData
                                                   loopBehavior:DEPortLoopBehavior::InputLoop
                                                  virtualPortID:DEIdentifierInvalid];
  [patchCOutputs addObject:patchCOutput];
  DEPatchLayoutInformation *patchCInfo = [[DEPatchLayoutInformation alloc] initWithPosition:patchCPosition
                                                                                       size:patchCSize
                                                                                     inputs:patchCInputs
                                                                                    outputs:patchCOutputs];
  DEIdentifier patchCIdentifier = 3;

  // CONNECTIONS
  NSMutableArray<DEConnectionModel *> *connections = [NSMutableArray new];
  // A to B
  DEConnectionModel *aToB = [[DEConnectionModel alloc] initWithFromPort:110
                                                              fromPatch:patchAIdentifier
                                                                 toPort:200
                                                                toPatch:patchBIdentifier];
  [connections addObject:aToB];
  // B to C
  DEConnectionModel *bToC = [[DEConnectionModel alloc] initWithFromPort:210
                                                              fromPatch:patchBIdentifier
                                                                 toPort:300
                                                                toPatch:patchCIdentifier];
  [connections addObject:bToC];
  // C to A
  DEConnectionModel *cToA = [[DEConnectionModel alloc] initWithFromPort:310
                                                              fromPatch:patchCIdentifier
                                                                 toPort:100
                                                                toPatch:patchAIdentifier];
  [connections addObject:cToA];

  // CALL AUTOLAYOUT
  DEPatchLayoutManager *patchLayoutManager = [DEPatchLayoutManager new];
  NSMutableDictionary<NSNumber *, DEPatchLayoutInformation *> *selectionAndInfo = [NSMutableDictionary new];
  selectionAndInfo[@(patchAIdentifier)] = patchAInfo;
  selectionAndInfo[@(patchBIdentifier)] = patchBInfo;
  selectionAndInfo[@(patchCIdentifier)] = patchCInfo;

  NSMutableDictionary<NSNumber *, NSMutableSet<NSNumber *> *> *commentsToContainedPatchesAndComments =
    [NSMutableDictionary new];
  NSDictionary<NSNumber *, NSNumber *> *patchToSmallestContainingComment = [NSDictionary new];
  NSDictionary<NSNumber *, DEPatchLayoutInformation *> *patchPositions =
    [patchLayoutManager autoLayoutPatches:selectionAndInfo
                                connections:[connections copy]
                            portOffsetsByID:@{}
      commentsToContainedPatchesAndComments:commentsToContainedPatchesAndComments
           patchToSmallestContainingComment:patchToSmallestContainingComment];

  [self assertValidLayout:patchPositions
                selection:selectionAndInfo
              connections:connections
                 comments:commentsToContainedPatchesAndComments
                   owners:patchToSmallestContainingComment];
}

/* clang-format off */
// A -> B1 -> C1
//   -> B2 -> C2 -> D -> B2
/* clang-format on */
- (void)test_backwards_edge_in_connection_chain_not_top
{
  // things to reuse
  DETypeInfo *typeInfo = [[DETypeInfo alloc] initWithType:DEValueType::FLOAT
                                                  subtype:{.floatSubtype = DEValueSubtypeFloat::Generic}
                                             maximumValue:[DEValue valueWithFloat:1]
                                             minimumValue:[DEValue valueWithFloat:0]
                                        autoSentinelValue:nil
                                         dependencyVector:{}];
  DEPortEditorData *portEditorData = [DEPortEditorData defaultEditorData];
  DEValue *valueZero = [DEValue valueWithFloat:0];

  // PATCHES
  // patch A
  CGPoint patchAPosition = CGPointZero;
  CGSize patchASize = CGSizeMake(20, 10);
  NSMutableArray<DEPortModel *> *patchAInputs = [NSMutableArray new];
  NSMutableArray<DEPortModel *> *patchAOutputs = [NSMutableArray new];
  DEPortModel *patchAOutput = [[DEPortModel alloc] initWithName:nil
                                                     identifier:110
                                                            tag:110
                                                       typeInfo:typeInfo
                                                   defaultValue:valueZero
                                                     editorData:portEditorData
                                                   loopBehavior:DEPortLoopBehavior::InputLoop
                                                  virtualPortID:DEIdentifierInvalid];
  [patchAOutputs addObject:patchAOutput];
  DEPortModel *patchAOutput2 = [[DEPortModel alloc] initWithName:nil
                                                      identifier:111
                                                             tag:111
                                                        typeInfo:typeInfo
                                                    defaultValue:valueZero
                                                      editorData:portEditorData
                                                    loopBehavior:DEPortLoopBehavior::InputLoop
                                                   virtualPortID:DEIdentifierInvalid];
  [patchAOutputs addObject:patchAOutput2];
  DEPatchLayoutInformation *patchAInfo = [[DEPatchLayoutInformation alloc] initWithPosition:patchAPosition
                                                                                       size:patchASize
                                                                                     inputs:patchAInputs
                                                                                    outputs:patchAOutputs];
  DEIdentifier patchAIdentifier = 1;

  // patch B1
  CGPoint patchB1Position = CGPointZero;
  CGSize patchB1Size = CGSizeMake(20, 10);
  NSMutableArray<DEPortModel *> *patchB1Inputs = [NSMutableArray new];
  DEPortModel *patchB1Input = [[DEPortModel alloc] initWithName:nil
                                                     identifier:200
                                                            tag:200
                                                       typeInfo:typeInfo
                                                   defaultValue:valueZero
                                                     editorData:portEditorData
                                                   loopBehavior:DEPortLoopBehavior::InputLoop
                                                  virtualPortID:DEIdentifierInvalid];
  [patchB1Inputs addObject:patchB1Input];
  NSMutableArray<DEPortModel *> *patchB1Outputs = [NSMutableArray new];
  DEPortModel *patchB1Output = [[DEPortModel alloc] initWithName:nil
                                                      identifier:210
                                                             tag:210
                                                        typeInfo:typeInfo
                                                    defaultValue:valueZero
                                                      editorData:portEditorData
                                                    loopBehavior:DEPortLoopBehavior::InputLoop
                                                   virtualPortID:DEIdentifierInvalid];
  [patchB1Outputs addObject:patchB1Output];
  DEPatchLayoutInformation *patchB1Info = [[DEPatchLayoutInformation alloc] initWithPosition:patchB1Position
                                                                                        size:patchB1Size
                                                                                      inputs:patchB1Inputs
                                                                                     outputs:patchB1Outputs];
  DEIdentifier patchB1Identifier = 2;

  // patch B2
  CGPoint patchB2Position = CGPointZero;
  CGSize patchB2Size = CGSizeMake(20, 10);
  NSMutableArray<DEPortModel *> *patchB2Inputs = [NSMutableArray new];
  DEPortModel *patchB2Input = [[DEPortModel alloc] initWithName:nil
                                                     identifier:300
                                                            tag:300
                                                       typeInfo:typeInfo
                                                   defaultValue:valueZero
                                                     editorData:portEditorData
                                                   loopBehavior:DEPortLoopBehavior::InputLoop
                                                  virtualPortID:DEIdentifierInvalid];
  [patchB2Inputs addObject:patchB2Input];
  DEPortModel *patchB2Input2 = [[DEPortModel alloc] initWithName:nil
                                                      identifier:301
                                                             tag:301
                                                        typeInfo:typeInfo
                                                    defaultValue:valueZero
                                                      editorData:portEditorData
                                                    loopBehavior:DEPortLoopBehavior::InputLoop
                                                   virtualPortID:DEIdentifierInvalid];
  [patchB2Inputs addObject:patchB2Input2];
  NSMutableArray<DEPortModel *> *patchB2Outputs = [NSMutableArray new];
  DEPortModel *patchB2Output = [[DEPortModel alloc] initWithName:nil
                                                      identifier:310
                                                             tag:310
                                                        typeInfo:typeInfo
                                                    defaultValue:valueZero
                                                      editorData:portEditorData
                                                    loopBehavior:DEPortLoopBehavior::InputLoop
                                                   virtualPortID:DEIdentifierInvalid];
  [patchB2Outputs addObject:patchB2Output];
  DEPatchLayoutInformation *patchB2Info = [[DEPatchLayoutInformation alloc] initWithPosition:patchB2Position
                                                                                        size:patchB2Size
                                                                                      inputs:patchB2Inputs
                                                                                     outputs:patchB2Outputs];
  DEIdentifier patchB2Identifier = 3;

  // patch C1
  CGPoint patchC1Position = CGPointZero;
  CGSize patchC1Size = CGSizeMake(20, 10);
  NSMutableArray<DEPortModel *> *patchC1Inputs = [NSMutableArray new];
  DEPortModel *patchC1Input = [[DEPortModel alloc] initWithName:nil
                                                     identifier:400
                                                            tag:400
                                                       typeInfo:typeInfo
                                                   defaultValue:[DEValue valueWithFloat:0]
                                                     editorData:portEditorData
                                                   loopBehavior:DEPortLoopBehavior::InputLoop
                                                  virtualPortID:DEIdentifierInvalid];
  [patchC1Inputs addObject:patchC1Input];
  NSMutableArray<DEPortModel *> *patchC1Outputs = [NSMutableArray new];
  DEPatchLayoutInformation *patchC1Info = [[DEPatchLayoutInformation alloc] initWithPosition:patchC1Position
                                                                                        size:patchC1Size
                                                                                      inputs:patchC1Inputs
                                                                                     outputs:patchC1Outputs];
  DEIdentifier patchC1Identifier = 4;

  // patch C2
  CGPoint patchC2Position = CGPointZero;
  CGSize patchC2Size = CGSizeMake(20, 10);
  NSMutableArray<DEPortModel *> *patchC2Inputs = [NSMutableArray new];
  DEPortModel *patchC2Input = [[DEPortModel alloc] initWithName:nil
                                                     identifier:500
                                                            tag:500
                                                       typeInfo:typeInfo
                                                   defaultValue:[DEValue valueWithFloat:0]
                                                     editorData:portEditorData
                                                   loopBehavior:DEPortLoopBehavior::InputLoop
                                                  virtualPortID:DEIdentifierInvalid];
  [patchC2Inputs addObject:patchC2Input];
  NSMutableArray<DEPortModel *> *patchC2Outputs = [NSMutableArray new];
  DEPortModel *patchC2Output = [[DEPortModel alloc] initWithName:nil
                                                      identifier:510
                                                             tag:510
                                                        typeInfo:typeInfo
                                                    defaultValue:[DEValue valueWithFloat:0]
                                                      editorData:portEditorData
                                                    loopBehavior:DEPortLoopBehavior::InputLoop
                                                   virtualPortID:DEIdentifierInvalid];
  [patchC2Outputs addObject:patchC2Output];
  DEPatchLayoutInformation *patchC2Info = [[DEPatchLayoutInformation alloc] initWithPosition:patchC2Position
                                                                                        size:patchC2Size
                                                                                      inputs:patchC2Inputs
                                                                                     outputs:patchC2Outputs];
  DEIdentifier patchC2Identifier = 5;

  // patch D
  CGPoint patchDPosition = CGPointZero;
  CGSize patchDSize = CGSizeMake(20, 10);
  NSMutableArray<DEPortModel *> *patchDInputs = [NSMutableArray new];
  DEPortModel *patchDInput = [[DEPortModel alloc] initWithName:nil
                                                    identifier:600
                                                           tag:600
                                                      typeInfo:typeInfo
                                                  defaultValue:valueZero
                                                    editorData:portEditorData
                                                  loopBehavior:DEPortLoopBehavior::InputLoop
                                                 virtualPortID:DEIdentifierInvalid];
  [patchDInputs addObject:patchDInput];
  NSMutableArray<DEPortModel *> *patchDOutputs = [NSMutableArray new];
  DEPortModel *patchDOutput = [[DEPortModel alloc] initWithName:nil
                                                     identifier:610
                                                            tag:610
                                                       typeInfo:typeInfo
                                                   defaultValue:valueZero
                                                     editorData:portEditorData
                                                   loopBehavior:DEPortLoopBehavior::InputLoop
                                                  virtualPortID:DEIdentifierInvalid];
  [patchDOutputs addObject:patchDOutput];
  DEPatchLayoutInformation *patchDInfo = [[DEPatchLayoutInformation alloc] initWithPosition:patchDPosition
                                                                                       size:patchDSize
                                                                                     inputs:patchDInputs
                                                                                    outputs:patchDOutputs];
  DEIdentifier patchDIdentifier = 6;

  // CONNECTIONS
  NSMutableArray<DEConnectionModel *> *connections = [NSMutableArray new];
  // A to B1
  DEConnectionModel *aToB1 = [[DEConnectionModel alloc] initWithFromPort:110
                                                               fromPatch:patchAIdentifier
                                                                  toPort:200
                                                                 toPatch:patchB1Identifier];
  [connections addObject:aToB1];
  // A to B2
  DEConnectionModel *aToB2 = [[DEConnectionModel alloc] initWithFromPort:111
                                                               fromPatch:patchAIdentifier
                                                                  toPort:300
                                                                 toPatch:patchB2Identifier];
  [connections addObject:aToB2];
  // B1 to C1
  DEConnectionModel *b1ToC1 = [[DEConnectionModel alloc] initWithFromPort:210
                                                                fromPatch:patchB1Identifier
                                                                   toPort:400
                                                                  toPatch:patchC1Identifier];
  [connections addObject:b1ToC1];
  // B2 to C2
  DEConnectionModel *b2ToC2 = [[DEConnectionModel alloc] initWithFromPort:310
                                                                fromPatch:patchB2Identifier
                                                                   toPort:500
                                                                  toPatch:patchC2Identifier];
  [connections addObject:b2ToC2];
  // C2 to D
  DEConnectionModel *c2ToD = [[DEConnectionModel alloc] initWithFromPort:510
                                                               fromPatch:patchC2Identifier
                                                                  toPort:600
                                                                 toPatch:patchDIdentifier];
  [connections addObject:c2ToD];
  // D to B2
  DEConnectionModel *dToB2 = [[DEConnectionModel alloc] initWithFromPort:610
                                                               fromPatch:patchDIdentifier
                                                                  toPort:301
                                                                 toPatch:patchB2Identifier];
  [connections addObject:dToB2];

  // CALL AUTOLAYOUT
  DEPatchLayoutManager *patchLayoutManager = [DEPatchLayoutManager new];
  NSMutableDictionary<NSNumber *, DEPatchLayoutInformation *> *selectionAndInfo = [NSMutableDictionary new];
  selectionAndInfo[@(patchAIdentifier)] = patchAInfo;
  selectionAndInfo[@(patchB1Identifier)] = patchB1Info;
  selectionAndInfo[@(patchB2Identifier)] = patchB2Info;
  selectionAndInfo[@(patchC1Identifier)] = patchC1Info;
  selectionAndInfo[@(patchC2Identifier)] = patchC2Info;
  selectionAndInfo[@(patchDIdentifier)] = patchDInfo;

  NSMutableDictionary<NSNumber *, NSMutableSet<NSNumber *> *> *commentsToContainedPatchesAndComments =
    [NSMutableDictionary new];
  NSDictionary<NSNumber *, NSNumber *> *patchToSmallestContainingComment = [NSDictionary new];
  NSDictionary<NSNumber *, DEPatchLayoutInformation *> *patchPositions =
    [patchLayoutManager autoLayoutPatches:selectionAndInfo
                                connections:[connections copy]
                            portOffsetsByID:@{}
      commentsToContainedPatchesAndComments:commentsToContainedPatchesAndComments
           patchToSmallestContainingComment:patchToSmallestContainingComment];

  [self assertValidLayout:patchPositions
                selection:selectionAndInfo
              connections:connections
                 comments:commentsToContainedPatchesAndComments
                   owners:patchToSmallestContainingComment];
}

#pragma mark - forward loop test

/* clang-format off */
// A -> C
//   -> B -> C
/* clang-format on */
- (void)test_forwards_loop_with_offset
{
  // things to reuse
  DETypeInfo *typeInfo = [[DETypeInfo alloc] initWithType:DEValueType::FLOAT
                                                  subtype:{.floatSubtype = DEValueSubtypeFloat::Generic}
                                             maximumValue:[DEValue valueWithFloat:1]
                                             minimumValue:[DEValue valueWithFloat:0]
                                        autoSentinelValue:nil
                                         dependencyVector:{}];
  DEPortEditorData *portEditorData = [DEPortEditorData defaultEditorData];
  DEValue *valueZero = [DEValue valueWithFloat:0];

  // PATCHES
  // patch A
  CGPoint patchAPosition = CGPointZero;
  CGSize patchASize = CGSizeMake(20, 10);
  NSMutableArray<DEPortModel *> *patchAInputs = [NSMutableArray new];
  NSMutableArray<DEPortModel *> *patchAOutputs = [NSMutableArray new];
  DEPortModel *patchAOutput = [[DEPortModel alloc] initWithName:nil
                                                     identifier:110
                                                            tag:110
                                                       typeInfo:typeInfo
                                                   defaultValue:valueZero
                                                     editorData:portEditorData
                                                   loopBehavior:DEPortLoopBehavior::InputLoop
                                                  virtualPortID:DEIdentifierInvalid];
  [patchAOutputs addObject:patchAOutput];
  DEPatchLayoutInformation *patchAInfo = [[DEPatchLayoutInformation alloc] initWithPosition:patchAPosition
                                                                                       size:patchASize
                                                                                     inputs:patchAInputs
                                                                                    outputs:patchAOutputs];
  DEIdentifier patchAIdentifier = 1;

  // patch B
  CGPoint patchBPosition = CGPointZero;
  CGSize patchBSize = CGSizeMake(20, 10);
  NSMutableArray<DEPortModel *> *patchBInputs = [NSMutableArray new];
  DEPortModel *patchBInput = [[DEPortModel alloc] initWithName:nil
                                                    identifier:200
                                                           tag:200
                                                      typeInfo:typeInfo
                                                  defaultValue:valueZero
                                                    editorData:portEditorData
                                                  loopBehavior:DEPortLoopBehavior::InputLoop
                                                 virtualPortID:DEIdentifierInvalid];
  [patchBInputs addObject:patchBInput];
  NSMutableArray<DEPortModel *> *patchBOutputs = [NSMutableArray new];
  DEPortModel *patchBOutput = [[DEPortModel alloc] initWithName:nil
                                                     identifier:210
                                                            tag:210
                                                       typeInfo:typeInfo
                                                   defaultValue:valueZero
                                                     editorData:portEditorData
                                                   loopBehavior:DEPortLoopBehavior::InputLoop
                                                  virtualPortID:DEIdentifierInvalid];
  [patchBOutputs addObject:patchBOutput];
  DEPatchLayoutInformation *patchBInfo = [[DEPatchLayoutInformation alloc] initWithPosition:patchBPosition
                                                                                       size:patchBSize
                                                                                     inputs:patchBInputs
                                                                                    outputs:patchBOutputs];
  DEIdentifier patchBIdentifier = 2;

  // patch C
  CGPoint patchCPosition = CGPointZero;
  CGSize patchCSize = CGSizeMake(20, 10);
  NSMutableArray<DEPortModel *> *patchCInputs = [NSMutableArray new];
  DEPortModel *patchCInput = [[DEPortModel alloc] initWithName:nil
                                                    identifier:300
                                                           tag:300
                                                      typeInfo:typeInfo
                                                  defaultValue:[DEValue valueWithFloat:0]
                                                    editorData:portEditorData
                                                  loopBehavior:DEPortLoopBehavior::InputLoop
                                                 virtualPortID:DEIdentifierInvalid];
  [patchCInputs addObject:patchCInput];
  DEPortModel *patchCInput2 = [[DEPortModel alloc] initWithName:nil
                                                     identifier:301
                                                            tag:301
                                                       typeInfo:typeInfo
                                                   defaultValue:[DEValue valueWithFloat:0]
                                                     editorData:portEditorData
                                                   loopBehavior:DEPortLoopBehavior::InputLoop
                                                  virtualPortID:DEIdentifierInvalid];
  [patchCInputs addObject:patchCInput2];
  NSMutableArray<DEPortModel *> *patchCOutputs = [NSMutableArray new];
  DEPatchLayoutInformation *patchCInfo = [[DEPatchLayoutInformation alloc] initWithPosition:patchCPosition
                                                                                       size:patchCSize
                                                                                     inputs:patchCInputs
                                                                                    outputs:patchCOutputs];
  DEIdentifier patchCIdentifier = 3;

  // CONNECTIONS
  NSMutableArray<DEConnectionModel *> *connections = [NSMutableArray new];
  // A to B
  DEConnectionModel *aToB = [[DEConnectionModel alloc] initWithFromPort:110
                                                              fromPatch:patchAIdentifier
                                                                 toPort:200
                                                                toPatch:patchBIdentifier];
  [connections addObject:aToB];
  // A to C
  DEConnectionModel *aToC = [[DEConnectionModel alloc] initWithFromPort:110
                                                              fromPatch:patchAIdentifier
                                                                 toPort:300
                                                                toPatch:patchCIdentifier];
  [connections addObject:aToC];
  // B to C
  DEConnectionModel *bToC = [[DEConnectionModel alloc] initWithFromPort:210
                                                              fromPatch:patchBIdentifier
                                                                 toPort:301
                                                                toPatch:patchCIdentifier];
  [connections addObject:bToC];

  // CALL AUTOLAYOUT
  DEPatchLayoutManager *patchLayoutManager = [DEPatchLayoutManager new];
  NSMutableDictionary<NSNumber *, DEPatchLayoutInformation *> *selectionAndInfo = [NSMutableDictionary new];
  selectionAndInfo[@(patchAIdentifier)] = patchAInfo;
  selectionAndInfo[@(patchBIdentifier)] = patchBInfo;
  selectionAndInfo[@(patchCIdentifier)] = patchCInfo;

  NSMutableDictionary<NSNumber *, NSMutableSet<NSNumber *> *> *commentsToContainedPatchesAndComments =
    [NSMutableDictionary new];
  NSDictionary<NSNumber *, NSNumber *> *patchToSmallestContainingComment = [NSDictionary new];
  NSDictionary<NSNumber *, DEPatchLayoutInformation *> *patchPositions =
    [patchLayoutManager autoLayoutPatches:selectionAndInfo
                                connections:[connections copy]
                            portOffsetsByID:@{}
      commentsToContainedPatchesAndComments:commentsToContainedPatchesAndComments
           patchToSmallestContainingComment:patchToSmallestContainingComment];

  [self assertValidLayout:patchPositions
                selection:selectionAndInfo
              connections:connections
                 comments:commentsToContainedPatchesAndComments
                   owners:patchToSmallestContainingComment];
}

@end
