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

#import <Model/DECanvasEditorData.h>
#import <Model/DEPatchEditorDataJavascriptPrompt.h>
#import <Model/DEPatchEditorDataShaderPrompt.h>
#import <Model/DEPatchGraphSearchQuery.h>
#import <Model/DEPatchNameLookupInfo.h>
#import <Model/DERasterizedInfo.h>
#import <Model/DESelectedDevice.h>
#import <Model/DETypeInfo+Factories.h>
#import <ModelSupportTestSupport/DEModelContractTestSupport.h>

@interface DEEditorMetadataModelContractTests : XCTestCase
@end

@implementation DEEditorMetadataModelContractTests

- (void)testCanvasEditorDataContractCoversEveryProperty
{
  DEModelFactory factory = ^{
    return [[DECanvasEditorData alloc] initWithIdentifier:1 position:CGPointMake(2, 3) resizableSize:CGSizeMake(4, 5)];
  };
  CGPoint alternatePosition = CGPointMake(7, 8);
  CGSize alternateSize = CGSizeMake(9, 10);
  NSDictionary<NSString *, id> *alternates = @{
    @"identifier" : @6,
    @"position" : [NSValue valueWithBytes:&alternatePosition objCType:@encode(CGPoint)],
    @"resizableSize" : [NSValue valueWithBytes:&alternateSize objCType:@encode(CGSize)],
  };

  NSArray<NSString *> *failures = DEModelContractFailures(DECanvasEditorData.class, factory, alternates);
  XCTAssertEqual(failures.count, 0u, @"%@", failures);
}

- (void)testJavascriptPromptContractCoversEveryProperty
{
  DEModelFactory factory = ^{
    return [[DEPatchEditorDataJavascriptPrompt alloc] initWithUnsubmittedPrompt:@"draft"
                                                                 originalPrompt:@"original"
                                                                additionalEdits:@[ @"edit" ]
                                                                     lastRating:1
                                                             codeEditorExpanded:YES];
  };
  NSDictionary<NSString *, id> *alternates = @{
    @"unsubmittedPrompt" : NSNull.null,
    @"originalPrompt" : @"other-original",
    @"additionalEdits" : @[ @"edit", @"other-edit" ],
    @"lastRating" : @2,
    @"codeEditorExpanded" : @NO,
  };

  NSArray<NSString *> *failures = DEModelContractFailures(DEPatchEditorDataJavascriptPrompt.class, factory, alternates);
  XCTAssertEqual(failures.count, 0u, @"%@", failures);
}

- (void)testShaderPromptContractCoversEveryProperty
{
  DEModelFactory factory = ^{
    return [[DEPatchEditorDataShaderPrompt alloc] initWithUnsubmittedPrompt:@"draft"
                                                             originalPrompt:@"original"
                                                            additionalEdits:@[ @"edit" ]
                                                                 lastRating:1
                                                         codeEditorExpanded:YES];
  };
  NSDictionary<NSString *, id> *alternates = @{
    @"unsubmittedPrompt" : @"other-draft",
    @"originalPrompt" : NSNull.null,
    @"additionalEdits" : @[ @"edit", @"other-edit" ],
    @"lastRating" : @2,
    @"codeEditorExpanded" : @NO,
  };

  NSArray<NSString *> *failures = DEModelContractFailures(DEPatchEditorDataShaderPrompt.class, factory, alternates);
  XCTAssertEqual(failures.count, 0u, @"%@", failures);
}

- (void)testPatchGraphSearchQueryContractCoversEveryProperty
{
  DEModelFactory factory = ^{
    return [[DEPatchGraphSearchQuery alloc] initWithFilterCategories:@[ @1 ]
                                                               query:@"query"
                                                             layerId:@2
                                                           layerName:@"layer"
                                                currentSearchResults:@[ @3 ]
                                                         searchIndex:4
                                                           isFocused:YES];
  };
  NSDictionary<NSString *, id> *alternates = @{
    @"filterCategories" : @[ @5, @6 ],
    @"query" : @"other-query",
    @"layerId" : NSNull.null,
    @"layerName" : @"other-layer",
    @"currentSearchResults" : @[ @7, @8 ],
    @"searchIndex" : @9,
    @"isFocused" : @NO,
  };

  NSArray<NSString *> *failures = DEModelContractFailures(DEPatchGraphSearchQuery.class, factory, alternates);
  XCTAssertEqual(failures.count, 0u, @"%@", failures);
}

- (void)testPatchNameLookupInfoContractCoversEveryProperty
{
  DEModelFactory factory = ^{
    return [[DEPatchNameLookupInfo alloc] initWithName:@"name"
                                             prototype:@"prototype"
                                              typeInfo:[DETypeInfo typeInfoWithType:DEValueType::FLOAT]];
  };
  NSDictionary<NSString *, id> *alternates = @{
    @"name" : @"other-name",
    @"prototype" : @"other-prototype",
    @"typeInfo" : [DETypeInfo typeInfoWithType:DEValueType::STRING],
  };

  NSArray<NSString *> *failures = DEModelContractFailures(DEPatchNameLookupInfo.class, factory, alternates);
  XCTAssertEqual(failures.count, 0u, @"%@", failures);
}

- (void)testRasterizedInfoContractCoversEveryProperty
{
  const uint8_t baselineBytes[] = {1};
  const uint8_t alternateBytes[] = {2, 3};
  NSData *baselineData = [NSData dataWithBytes:baselineBytes length:sizeof(baselineBytes)];
  NSData *alternateData = [NSData dataWithBytes:alternateBytes length:sizeof(alternateBytes)];
  DEModelFactory factory = ^{
    return [[DERasterizedInfo alloc] initWithData:baselineData resourcesIdentifiers:[NSSet setWithObject:@1] version:2];
  };
  NSDictionary<NSString *, id> *alternates = @{
    @"data" : alternateData,
    @"resourcesIdentifiers" : [NSSet setWithObjects:@3, @4, nil],
    @"version" : @5,
  };

  NSArray<NSString *> *failures = DEModelContractFailures(DERasterizedInfo.class, factory, alternates);
  XCTAssertEqual(failures.count, 0u, @"%@", failures);
}

- (void)testSelectedDeviceContractCoversEveryProperty
{
  DEModelFactory factory = ^{
    return [[DESelectedDevice alloc] initWithKey:@"device"
                                      screenSize:CGSizeMake(10, 20)
                                     screenScale:2
                                        platform:@"iOS"
                                      deviceType:@"phone"
                                deviceIdentifier:@"identifier"];
  };
  CGSize alternateSize = CGSizeMake(30, 40);
  NSDictionary<NSString *, id> *alternates = @{
    @"key" : @"other-device",
    @"screenSize" : [NSValue valueWithBytes:&alternateSize objCType:@encode(CGSize)],
    @"screenScale" : @3,
    @"platform" : NSNull.null,
    @"deviceType" : @"tablet",
    @"deviceIdentifier" : @"other-identifier",
  };

  NSArray<NSString *> *failures = DEModelContractFailures(DESelectedDevice.class, factory, alternates);
  XCTAssertEqual(failures.count, 0u, @"%@", failures);
}

@end
