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

#include <diamond/networkRequestManager/NetworkRequestInputs.h>
#include <folly/container/F14Map.h>

using namespace diamond::network;
using diamond::engine::Unstructured;

@interface NetworkRequestInputsTests : XCTestCase
@end

@implementation NetworkRequestInputsTests

- (void)testEquality {
  const diamond::network::NetworkRequestInputs inputs1 = {
      .method = diamond::network::HTTPRequestMethod::GET,
      .contentType = diamond::network::HTTPRequestContentType::AUTO,
      .url = "https://www.facebook.com/",
      .getParams = Unstructured::Map{{"getKey", "getValue"}},
      .bodyParams = Unstructured::Map{{"bodyKey", "bodyValue"}},
      .files = {{"foo.png", 123456789}},
      .headers = Unstructured::Map{{"headerKey", "headerValue"}},
  };

  {
    diamond::network::NetworkRequestInputs inputs2 = inputs1;
    XCTAssertEqual(inputs1, inputs2, @"Same inputs should be equal.");
    XCTAssertEqual(
        inputs1.hash(), inputs2.hash(), @"Same inputs should have same hash.");
  }

  {
    diamond::network::NetworkRequestInputs inputs2 = inputs1;
    inputs2.method = diamond::network::HTTPRequestMethod::POST;
    XCTAssertNotEqual(
        inputs1, inputs2, @"Different method should not be equal.");
    XCTAssertNotEqual(
        inputs1.hash(),
        inputs2.hash(),
        @"Different method should have different hash.");
  }

  {
    diamond::network::NetworkRequestInputs inputs2 = inputs1;
    inputs2.contentType =
        diamond::network::HTTPRequestContentType::APPLICATION_JSON;
    XCTAssertNotEqual(
        inputs1, inputs2, @"Different contentType should not be equal.");
    XCTAssertNotEqual(
        inputs1.hash(),
        inputs2.hash(),
        @"Different contentType should have different hash.");
  }

  {
    diamond::network::NetworkRequestInputs inputs2 = inputs1;
    inputs2.url = "https://www.example.org/";
    XCTAssertNotEqual(inputs1, inputs2, @"Different url should not be equal.");
    XCTAssertNotEqual(
        inputs1.hash(),
        inputs2.hash(),
        @"Different url should have different hash.");
  }

  {
    diamond::network::NetworkRequestInputs inputs2 = inputs1;
    inputs2.getParams = Unstructured::emptyMap();
    XCTAssertNotEqual(
        inputs1, inputs2, @"Different getParams should not be equal.");
    XCTAssertNotEqual(
        inputs1.hash(),
        inputs2.hash(),
        @"Different getParams should have different hash.");
    inputs2.getParams = Unstructured::Map{{"getKey2", "getValue2"}};
    XCTAssertNotEqual(
        inputs1, inputs2, @"Different getParams should not be equal.");
    XCTAssertNotEqual(
        inputs1.hash(),
        inputs2.hash(),
        @"Different getParams should have different hash.");
  }

  {
    diamond::network::NetworkRequestInputs inputs2 = inputs1;
    inputs2.bodyParams = Unstructured::emptyMap();
    XCTAssertNotEqual(
        inputs1, inputs2, @"Different bodyParams should not be equal.");
    XCTAssertNotEqual(
        inputs1.hash(),
        inputs2.hash(),
        @"Different bodyParams should have different hash.");
    inputs2.bodyParams = Unstructured::Map{{"bodyKey2", "bodyValue2"}};
    XCTAssertNotEqual(
        inputs1, inputs2, @"Different bodyParams should not be equal.");
    XCTAssertNotEqual(
        inputs1.hash(),
        inputs2.hash(),
        @"Different bodyParams should have different hash.");
  }

  {
    diamond::network::NetworkRequestInputs inputs2 = inputs1;
    inputs2.files = {};
    XCTAssertNotEqual(
        inputs1, inputs2, @"Different files should not be equal.");
    XCTAssertNotEqual(
        inputs1.hash(),
        inputs2.hash(),
        @"Different files should have different hash.");
    inputs2.files = {{"bar.png", 987654321}},
    XCTAssertNotEqual(
        inputs1, inputs2, @"Different files should not be equal.");
    XCTAssertNotEqual(
        inputs1.hash(),
        inputs2.hash(),
        @"Different files should have different hash.");
  }

  {
    diamond::network::NetworkRequestInputs inputs2 = inputs1;
    inputs2.headers = Unstructured::emptyMap();
    XCTAssertNotEqual(
        inputs1, inputs2, @"Different headers should not be equal.");
    XCTAssertNotEqual(
        inputs1.hash(),
        inputs2.hash(),
        @"Different headers should have different hash.");
    inputs2.headers = Unstructured::Map{{"headerKey2", "headerValue2"}};
    XCTAssertNotEqual(
        inputs1, inputs2, @"Different headers should not be equal.");
    XCTAssertNotEqual(
        inputs1.hash(),
        inputs2.hash(),
        @"Different headers should have different hash.");
  }
}

@end
