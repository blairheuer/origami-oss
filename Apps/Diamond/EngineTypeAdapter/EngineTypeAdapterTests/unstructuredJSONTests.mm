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

#import <Foundation/Foundation.h>
#import <XCTest/XCTest.h>

#import <diamond/foundation/unstructured.h>
#import <diamond/foundation/unstructured_parser.h>

using namespace diamond::engine;

@interface UnstructuredJSONTests : XCTestCase

@end

@implementation UnstructuredJSONTests

- (void)testConvertJSON
{
  using namespace diamond;
  const std::string json = R"({"key":12,"key2":[false, 3.14, null, "yay"]})";

  std::optional<Unstructured> p = parseJSONToUnstructured(json);

  XCTAssertTrue(p.has_value());

  const Unstructured parsed = *p;

  XCTAssertEqual(parsed.type(), Unstructured::Type::MAP);
  Unstructured::Map m = parsed.asMap();

  XCTAssertEqual(m["key"], (Integer)12);
  XCTAssertEqual(m["key2"].asArray()[0], false);
  XCTAssertEqual(m["key2"].asArray()[1], Float(3.14));
  XCTAssertEqual(m["key2"].asArray()[2], Unstructured::empty());
  XCTAssertEqual(m["key2"].asArray()[3], String("yay"));
}

- (void)testInvalidJSON
{
  using namespace diamond;

  std::optional<Unstructured> p1 = parseJSONToUnstructured(R"({\"foo\":12,\"bar\":42} \"something\")");
  XCTAssertFalse(p1.has_value());
  std::optional<Unstructured> p2 = parseJSONToUnstructured("\n[12,\n\nnotvalidjson");
  XCTAssertFalse(p2.has_value());
}

- (void)testNumericJSON
{
  std::optional<Unstructured> p = parseJSONToUnstructured("42");
  XCTAssertTrue(p.has_value());
  const Unstructured parsed = *p;
  XCTAssertEqual(parsed.type(), Unstructured::Type::INTEGER);
  XCTAssertEqual(parsed, (Integer)42);
}

- (void)testStringJSON
{
  std::optional<Unstructured> p = parseJSONToUnstructured("Hello World");
  XCTAssertFalse(p.has_value());
}

- (void)testEmptyJSON
{
  std::optional<Unstructured> p = parseJSONToUnstructured("null");
  XCTAssertTrue(p.has_value());
}

- (void)testNaNJSON
{
  std::optional<Unstructured> p = parseJSONToUnstructured("NaN");
  XCTAssertTrue(p.has_value());
  const Unstructured parsed = *p;
  XCTAssertEqual(parsed.type(), Unstructured::Type::FLOAT);
  XCTAssertTrue(std::isnan(parsed.asFloat()));

  // Now check that case matters
  std::optional<Unstructured> p2 = parseJSONToUnstructured("nan");
  XCTAssertFalse(p2.has_value());
}

@end
