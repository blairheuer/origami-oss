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

#import <EditorMCP/DEMCPValueEncoder.h>
#import <Model/DETypeInfo.h>
#import <Model/DETypeInfo+Factories.h>

NS_ASSUME_NONNULL_BEGIN

@interface DEMCPTypeNameTests : XCTestCase
@end

@implementation DEMCPTypeNameTests

- (void)test_typesTheEditorNames_keepItsName
{
  XCTAssertEqualObjects(DEMCPTypeName([DETypeInfo typeInfoWithType:DEValueType::FLOAT]), @"Number");
  XCTAssertEqualObjects(DEMCPTypeName([DETypeInfo typeInfoWithType:DEValueType::VEC2
                                                           subtype:{.floatSubtype = DEValueSubtypeFloat::Anchor}]),
                        @"Anchor");
  XCTAssertEqualObjects(DEMCPTypeName([DETypeInfo typeInfoWithType:DEValueType::DIMENSION_VEC2]), @"Size");
}

- (void)test_pairsTheEditorDoesNotName_readAsTheTypeTheyAre
{
  XCTAssertEqualObjects(DEMCPTypeName([DETypeInfo typeInfoWithType:DEValueType::VEC2]), @"Position");
  XCTAssertEqualObjects(DEMCPTypeName([DETypeInfo typeInfoWithType:DEValueType::VEC2
                                                           subtype:{.floatSubtype = DEValueSubtypeFloat::Size}]),
                        @"Size");
  XCTAssertEqualObjects(DEMCPTypeName([DETypeInfo typeInfoWithType:DEValueType::TEXT_ATTRIBUTES]), @"JSON");
  XCTAssertNil(DEMCPTypeName([DETypeInfo typeInfoWithType:DEValueType::SCRIPT]));
}

@end

NS_ASSUME_NONNULL_END
