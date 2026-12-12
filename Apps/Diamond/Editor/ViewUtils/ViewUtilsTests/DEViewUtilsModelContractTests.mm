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

#import <ModelSupportTestSupport/DEModelContractTestSupport.h>
#import <ViewUtils/DEComponentDetailsRowItem.h>
#import <ViewUtils/DEFormRadioButtonOption.h>

@interface DEViewUtilsModelContractTests : XCTestCase
@end

@implementation DEViewUtilsModelContractTests

- (void)testRadioButtonOptionContractCoversEveryProperty
{
  DEModelFactory factory = ^{
    return [[DEFormRadioButtonOption alloc] initWithValue:@"value" title:@"title" subtitle:@"subtitle"];
  };
  NSArray<NSString *> *failures = DEModelContractFailures(DEFormRadioButtonOption.class, factory, @{
    @"value" : @"other-value",
    @"title" : @"other-title",
    @"subtitle" : NSNull.null,
  });
  XCTAssertEqual(failures.count, 0u, @"%@", failures);
}

- (void)testComponentDetailsRowItemContractCoversEveryProperty
{
  DEModelFactory factory = ^{
    return [[DEComponentDetailsRowItem alloc] initWithIdentifier:1
                                                         rowType:DEDetailsRowTypeGeneric
                                                 flattenChildren:YES
                                                         section:nil
                                                            item:nil
                                              itemIndexInSection:2
                                                            rows:nil];
  };
  NSArray<NSString *> *failures = DEModelContractFailures(DEComponentDetailsRowItem.class, factory, @{
    @"identifier" : @3,
    @"rowType" : @(DEDetailsRowTypeSpacer),
    @"flattenChildren" : @NO,
    @"section" : @"section",
    @"item" : @"item",
    @"itemIndexInSection" : @4,
    @"rows" : @[ @"row" ],
  });
  XCTAssertEqual(failures.count, 0u, @"%@", failures);
}

@end
