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

#import <Model/DECanvasEditorData+Utils.h>

@interface DECanvasEditorDataTests : XCTestCase
@end

@implementation DECanvasEditorDataTests

- (void)testCreationOfArtboardCanvasEditorData
{
  NSDictionary<NSString *, id> *testData = @{
    @"identifier" : @101,
    @"position" : @ {@"x" : @10.5, @"y" : @10},
    @"resizable" : @ {@"width" : @300, @"height" : @300},
  };

  CGPoint expectedPosition = CGPointMake(10.5, 10);
  CGSize expectedSize = CGSizeMake(300, 300);

  DECanvasEditorData *canvasEditorData = [[DECanvasEditorData alloc] initWithDictionaryRepresentation:testData];

  DECanvasEditorData *expectedEditorData = [[DECanvasEditorData alloc] initWithIdentifier:101
                                                                                 position:expectedPosition
                                                                            resizableSize:expectedSize];

  XCTAssertEqualObjects(expectedEditorData, canvasEditorData);

  XCTAssertEqual(canvasEditorData.identifier, 101);
  XCTAssertTrue(CGPointEqualToPoint(canvasEditorData.position, expectedPosition));
  XCTAssertTrue(CGSizeEqualToSize(canvasEditorData.resizableSize, expectedSize));
}

- (void)testCreationArtboardWithLegacyMetadata
{
  NSDictionary<NSString *, id> *testData = @{
    @"identifier" : @101,
    @"name" : @"Artboard 1",
    @"renderRootIdentifier" : @118,
    @"causeModel" : @ {
      @"causePatch" : @664,
      @"type" : @3,
    },
  };

  DECanvasEditorData *canvasEditorData = [[DECanvasEditorData alloc] initWithDictionaryRepresentation:testData];

  DECanvasEditorData *expectedEditorData = [[DECanvasEditorData alloc] initWithIdentifier:101
                                                                                 position:CGPointZero
                                                                            resizableSize:CGSizeZero];

  XCTAssertEqualObjects(expectedEditorData, canvasEditorData);

  XCTAssertEqual(canvasEditorData.identifier, 101);
  XCTAssertTrue(CGPointEqualToPoint(canvasEditorData.position, CGPointZero));
  XCTAssertTrue(CGSizeEqualToSize(canvasEditorData.resizableSize, CGSizeZero));
}

- (void)testCreationOfInvalidCanvasEditorData
{
  NSDictionary<NSString *, id> *testData = @{
    @"parentState" : @101,
    @"progressPatch" : @111,
    @"resizable" : @ {@"width" : @300, @"height" : @300},
  };

  DECanvasEditorData *canvasEditorData = [[DECanvasEditorData alloc] initWithDictionaryRepresentation:testData];

  XCTAssertNil(canvasEditorData);
}

- (void)testCreationOfEmptyCanvasEditorData
{
  DECanvasEditorData *canvasEditorData = [[DECanvasEditorData alloc] initWithDictionaryRepresentation:@{}];
  XCTAssertNil(canvasEditorData);
}

- (void)testDictionaryRepresentationForArtboard
{
  DECanvasEditorData *artboardCanvasEditorData = [[DECanvasEditorData alloc] initWithIdentifier:101
                                                                                       position:CGPointMake(10, 10)
                                                                                  resizableSize:CGSizeZero];

  NSDictionary<NSString *, id> *dictRep = [artboardCanvasEditorData dictionaryRepresentation];
  DECanvasEditorData *canvasEditorDataFromDict = [[DECanvasEditorData alloc] initWithDictionaryRepresentation:dictRep];
  XCTAssertEqualObjects(artboardCanvasEditorData, canvasEditorDataFromDict);
}

@end
