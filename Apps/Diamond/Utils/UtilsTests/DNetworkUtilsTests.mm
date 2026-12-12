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

#include <EngineTypeAdapter/objc_interop.h>
#include <Utils/DNetworkUtils.h>
#include <diamond/foundation/types.h>
#include <diamond/foundation/unstructured.h>

using namespace diamond::engine;
using namespace diamond::network;

@interface DNetworkUtilsTests : XCTestCase
@end

@implementation DNetworkUtilsTests

- (void)testStringValueForParameter
{
  XCTAssertEqualObjects(stringValueForParameter(@1), @"1");
  XCTAssertEqualObjects(stringValueForParameter(@"Hello"), @"Hello");
  XCTAssertEqualObjects(stringValueForParameter(@[ @"Hi", @"Hello" ]), @"[\"Hi\",\"Hello\"]");
  XCTAssertEqualObjects(stringValueForParameter(@{@"Hi" : @"Hello"}), @"{\"Hi\":\"Hello\"}");
}

@end
