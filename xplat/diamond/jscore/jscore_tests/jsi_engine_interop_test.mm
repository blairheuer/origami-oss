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

#include <string>
#include <vector>

#import <XCTest/XCTest.h>

#include <diamond/foundation/unstructured.h>
#include <diamond/foundation/value.h>
#include <diamond/jscore/jsi_engine_interop.h>
#include <hermes/hermes.h>

using namespace diamond::engine;
using namespace diamond::js;
using namespace facebook;
using namespace facebook::hermes;

@interface JSIEngineInteropTests : XCTestCase

- (facebook::jsi::Value)evaluateWithIIFE:(const char*)expression;

@end

@implementation JSIEngineInteropTests {
  std::unique_ptr<HermesRuntime> _runtime;
}

#pragma mark - Utils

- (facebook::jsi::Value)evaluateWithIIFE:(const char*)expression {
  const std::string script =
      "(function() {\n" + std::string(expression) + "\n})();\n";
  return _runtime->evaluateJavaScript(
      std::make_unique<jsi::StringBuffer>(script), "");
}

- (facebook::jsi::Value)callMethod:(const char*)method
                         withParam:(const facebook::jsi::Value&)param {
  const std::string script =
      "var fn = " + std::string(method) + "\nreturn fn;\n";
  auto val = [self evaluateWithIIFE:script.c_str()];
  auto fn = val.asObject(*_runtime).asFunction(*_runtime);
  return fn.call(*_runtime, param);
}

- (void)setUp {
  _runtime = facebook::hermes::makeHermesRuntime();
}

- (void)tearDown {
  _runtime.reset();
}

#pragma mark - Tests

#pragma mark - FromJSValue

- (void)testBooleanConversion {
  const char* expression = R"(
      return true;
      )";
  auto response = [self evaluateWithIIFE:expression];
  std::string err;
  auto value =
      jsiValueToEngineValue(response, *_runtime, Type::BOOLEAN, NULL, err);
  XCTAssertTrue(err.empty());
  XCTAssertEqual(value.type(), Type::BOOLEAN, "Wrong value type");
  XCTAssertEqual(Bool(value), true);
}

- (void)testStringConversion {
  const char* expression = R"(
      return "Hello World!";
      )";
  auto response = [self evaluateWithIIFE:expression];
  std::string err;
  auto value =
      jsiValueToEngineValue(response, *_runtime, Type::STRING, NULL, err);
  XCTAssertTrue(err.empty());
  XCTAssertEqual(value.type(), Type::STRING, "Wrong value type");
  XCTAssertEqual(std::string(value), "Hello World!");
}

- (void)testIntegerConversion {
  const char* expression = R"(
      return 5;
      )";
  auto response = [self evaluateWithIIFE:expression];
  std::string err;
  auto value =
      jsiValueToEngineValue(response, *_runtime, Type::INTEGER, NULL, err);
  XCTAssertTrue(err.empty());
  XCTAssertEqual(value.type(), Type::INTEGER, "Wrong value type");
  XCTAssertEqual(Integer(value), 5);
}

- (void)testFloatConversion {
  const char* expression = R"(
      return 3.14;
      )";
  auto response = [self evaluateWithIIFE:expression];
  std::string err;
  auto value =
      jsiValueToEngineValue(response, *_runtime, Type::FLOAT, NULL, err);
  XCTAssertTrue(err.empty());
  XCTAssertEqual(value.type(), Type::FLOAT, "Wrong value type");
  XCTAssertEqual(Float(value), 3.14);
}

- (void)testValidPoint {
  const char* expression = R"(
      return {x: 10, y: 7};
      )";
  const FloatVec2 expected{10, 7};
  auto response = [self evaluateWithIIFE:expression];
  std::string err;
  auto value =
      jsiValueToEngineValue(response, *_runtime, Type::VEC2, NULL, err);
  XCTAssertTrue(err.empty());
  XCTAssertEqual(value.type(), Type::VEC2, "Wrong value type");
  XCTAssertEqual(FloatVec2(value), expected);
}

- (void)testValidPointSwitchedOrder {
  // The order here shouldn't matter, and it is equivalent to {x: 10, y: 7}
  const char* expression = R"(
      return {y: 7, x: 10};
      )";
  const FloatVec2 expected{10, 7};
  auto response = [self evaluateWithIIFE:expression];
  std::string err;
  auto value =
      jsiValueToEngineValue(response, *_runtime, Type::VEC2, NULL, err);
  XCTAssertTrue(err.empty());
  XCTAssertEqual(value.type(), Type::VEC2, "Wrong value type");
  XCTAssertEqual(FloatVec2(value), expected);
}

- (void)testValidSize {
  const char* expression = R"(
      return {width: 100, height: 100};
      )";
  const FloatVec2 expected{100, 100};
  auto response = [self evaluateWithIIFE:expression];
  std::string err;
  auto value =
      jsiValueToEngineValue(response, *_runtime, Type::VEC2, NULL, err);
  XCTAssertTrue(err.empty());
  XCTAssertEqual(value.type(), Type::VEC2, "Wrong value type");
  XCTAssertEqual(FloatVec2(value), expected);
}

- (void)testInvalidVec2DifferentNomenclature {
  const char* expression = R"(
      return {width: 100, h: 100};
      )";
  const FloatVec2 expected;
  auto response = [self evaluateWithIIFE:expression];
  std::string err;
  auto value =
      jsiValueToEngineValue(response, *_runtime, Type::VEC2, NULL, err);
  XCTAssertFalse(err.empty());
  XCTAssertEqual(value.type(), Type::VEC2, "Wrong value type");
  XCTAssertEqual(FloatVec2(value), expected);
}

- (void)testInvalidVec {
  // It has to have more than one component.
  const char* expression = R"(
      return {x: 10};
      )";
  const FloatVec2 expected;
  auto response = [self evaluateWithIIFE:expression];
  std::string err;
  auto value =
      jsiValueToEngineValue(response, *_runtime, Type::VEC2, NULL, err);
  XCTAssertFalse(err.empty());
  XCTAssertEqual(value.type(), Type::VEC2, "Wrong value type");
  XCTAssertEqual(FloatVec2(value), expected);
}

- (void)testInvalidVecType {
  const char* expression = R"(
      return {x: 1, y: "2"};
      )";
  const FloatVec3 expected;
  auto response = [self evaluateWithIIFE:expression];
  std::string err;
  auto value =
      jsiValueToEngineValue(response, *_runtime, Type::VEC2, NULL, err);
  XCTAssertFalse(err.empty());
  XCTAssertEqual(value.type(), Type::VEC2, "Wrong value type");
  XCTAssertEqual(FloatVec3(value), expected);
}

- (void)testValidVec3 {
  const char* expression = R"(
      return {x: 1, y: 2, z: 3};
      )";
  const FloatVec3 expected{1, 2, 3};
  auto response = [self evaluateWithIIFE:expression];
  std::string err;
  auto value =
      jsiValueToEngineValue(response, *_runtime, Type::VEC3, NULL, err);
  XCTAssertTrue(err.empty());
  XCTAssertEqual(value.type(), Type::VEC3, "Wrong value type");
  XCTAssertEqual(FloatVec3(value), expected);
}

- (void)testValidColor {
  const char* expression = R"(
      return {R: .5, G: .5, B: .5, A:1.};
      )";
  const FloatVec4 expected{.5, .5, .5, 1.};
  auto response = [self evaluateWithIIFE:expression];
  std::string err;
  auto value =
      jsiValueToEngineValue(response, *_runtime, Type::VEC4, NULL, err);
  XCTAssertTrue(err.empty());
  XCTAssertEqual(value.type(), Type::VEC4, "Wrong value type");
  XCTAssertEqual(FloatVec4(value), expected);
}

- (void)testArrayToValue {
  // Arrays are currently not recognized as valid single types. Maybe in the
  // future we can convert to vec types
  const char* expression = R"(
      return [1, 2, 3, 4];
      )";
  const FloatVec4 expected;
  auto response = [self evaluateWithIIFE:expression];
  std::string err;
  auto value =
      jsiValueToEngineValue(response, *_runtime, Type::VEC4, NULL, err);
  XCTAssertFalse(err.empty());
  XCTAssertEqual(value.type(), Type::VEC4, "Wrong value type");
  XCTAssertEqual(FloatVec4(value), expected);
}

- (void)testArrayToUnstructured {
  // Arrays can be converted to Unstructured arrays
  const char* expression = R"(
      return ["a", "b", "c", "d"];
      )";
  const Unstructured::Array expected = {
      Unstructured("a"),
      Unstructured("b"),
      Unstructured("c"),
      Unstructured("d")};
  auto response = [self evaluateWithIIFE:expression];
  auto unstructured = jsiValueToUnstructured(response, *_runtime);
  XCTAssertEqual(unstructured.type(), Unstructured::Type::ARRAY, "Wrong type");
  auto array = unstructured.asArray();
  XCTAssertEqual(array, expected);
}

- (void)testObjectToUnstructured {
  const char* expression = R"(
      return {"key":12,"key2":[false, 3.14, null, "yay"]};
      )";
  auto response = [self evaluateWithIIFE:expression];
  auto unstructured = jsiValueToUnstructured(response, *_runtime);
  XCTAssertEqual(unstructured.type(), Unstructured::Type::MAP, "Wrong type");
  Unstructured::Map m = unstructured.asMap();

  XCTAssertEqual(m["key"], Float(12));
  XCTAssertEqual(m["key2"].asArray()[0], false);
  XCTAssertEqual(m["key2"].asArray()[1], Float(3.14));
  XCTAssertEqual(m["key2"].asArray()[2], Unstructured::empty());
  XCTAssertEqual(m["key2"].asArray()[3], String("yay"));
}

- (void)testRawDataConversion {
  const char* expression = R"(
      var arr = new Uint8Array([72, 101, 108, 108, 111]);
      return arr.buffer;
      )";
  auto response = [self evaluateWithIIFE:expression];
  std::string err;
  auto value =
      jsiValueToEngineValue(response, *_runtime, Type::RAW_DATA, NULL, err);
  XCTAssertTrue(err.empty());
  XCTAssertEqual(value.type(), Type::RAW_DATA, "Wrong value type");
  auto rawData = RawData(value);
  XCTAssertEqual(rawData.getLength(), 5);
  XCTAssertEqual(rawData.toString(), "Hello");
}

#pragma mark - ToJSValue

- (void)testStringToJS {
  const char* method = R"(
      function validate(val) {
        return ((typeof val === 'string') && (val === 'Hola mundo!'));
      }
      )";

  std::string err;
  auto jsVal = engineValueToJSIValue(
      Value("Hola mundo!"),
      diamond::engine::Type::STRING,
      *_runtime,
      nullptr,
      err);
  auto response = [self callMethod:method withParam:jsVal];
  XCTAssertTrue(err.empty());
  auto validate =
      jsiValueToEngineValue(response, *_runtime, Type::BOOLEAN, NULL, err);
  XCTAssertTrue(err.empty());
  XCTAssertTrue(Bool(validate));
}

- (void)testBooleanToJS {
  const char* method = R"(
      function validate(val) {
        return ((typeof val === 'boolean') && (val === false));
      }
      )";

  std::string err;
  auto jsVal = engineValueToJSIValue(
      Value(false), diamond::engine::Type::BOOLEAN, *_runtime, nullptr, err);
  auto response = [self callMethod:method withParam:jsVal];
  XCTAssertTrue(err.empty());
  auto validate =
      jsiValueToEngineValue(response, *_runtime, Type::BOOLEAN, NULL, err);
  XCTAssertTrue(err.empty());
  XCTAssertTrue(Bool(validate));
}

- (void)testIntToJS {
  const char* method = R"(
      function validate(val) {
        return ((typeof val === 'number') && (val === 5));
      }
      )";

  std::string err;
  auto jsVal = engineValueToJSIValue(
      Value(Integer(5)),
      diamond::engine::Type::INTEGER,
      *_runtime,
      nullptr,
      err);
  auto response = [self callMethod:method withParam:jsVal];
  XCTAssertTrue(err.empty());
  auto validate =
      jsiValueToEngineValue(response, *_runtime, Type::BOOLEAN, NULL, err);
  XCTAssertTrue(err.empty());
  XCTAssertTrue(Bool(validate));
}

- (void)testFloatToJS {
  const char* method = R"(
      function validate(val) {
        return ((typeof val === 'number') && (val === 2.7));
      }
      )";

  std::string err;
  auto jsVal = engineValueToJSIValue(
      Value(Float(2.7)), diamond::engine::Type::FLOAT, *_runtime, nullptr, err);
  auto response = [self callMethod:method withParam:jsVal];
  XCTAssertTrue(err.empty());
  auto validate =
      jsiValueToEngineValue(response, *_runtime, Type::BOOLEAN, NULL, err);
  XCTAssertTrue(err.empty());
  XCTAssertTrue(Bool(validate));
}

- (void)testVecToJS {
  const char* method = R"(
      function validate(val) {
        return ((typeof val === 'object') && (val.x === 100 && val.y === 50 && val.z === 1));
      }
      )";

  std::string err;
  auto jsVal = engineValueToJSIValue(
      Value(FloatVec3{100, 50, 1}),
      diamond::engine::Type::VEC3,
      *_runtime,
      nullptr,
      err);
  auto response = [self callMethod:method withParam:jsVal];
  XCTAssertTrue(err.empty());
  auto validate =
      jsiValueToEngineValue(response, *_runtime, Type::BOOLEAN, NULL, err);
  XCTAssertTrue(err.empty());
  XCTAssertTrue(Bool(validate));
}

- (void)testUnstructuredToJS {
  const char* method = R"(
      function validate(val) {
        return ((val[0] === "a" && val[2] === "c") && (typeof val[1] === 'object' && val[1]["b"] === 7));
      }
      )";

  std::string err;
  const Unstructured::Map map = {{"b", Unstructured(Integer(7))}};
  const Unstructured::Array array = {
      Unstructured("a"), Unstructured(map), Unstructured("c")};
  auto jsVal = engineValueToJSIValue(
      Value(array),
      diamond::engine::Type::UNSTRUCTURED,
      *_runtime,
      nullptr,
      err);
  auto response = [self callMethod:method withParam:jsVal];
  XCTAssertTrue(err.empty());
  auto validate =
      jsiValueToEngineValue(response, *_runtime, Type::BOOLEAN, NULL, err);
  XCTAssertTrue(err.empty());
  XCTAssertTrue(Bool(validate));
}

- (void)testRawDataToJS {
  const char* method = R"(
      function validate(val) {
        if ((val instanceof ArrayBuffer) && (val.byteLength == 5)) {
          const uint8Array = new Uint8Array(val);
          return (uint8Array[0] == 72 &&
                  uint8Array[1] == 101 &&
                  uint8Array[2] == 108 &&
                  uint8Array[3] == 108 &&
                  uint8Array[4] == 111);
        }
        return false;
      }
      )";

  std::string s = "Hello";
  Value rawValue = Value(RawData(folly::IOBuf::copyBuffer(s)));
  std::string err;
  auto jsVal = engineValueToJSIValue(
      rawValue, diamond::engine::Type::RAW_DATA, *_runtime, nullptr, err);
  auto response = [self callMethod:method withParam:jsVal];
  XCTAssertTrue(err.empty());
  auto validate =
      jsiValueToEngineValue(response, *_runtime, Type::BOOLEAN, NULL, err);
  XCTAssertTrue(err.empty());
  XCTAssertTrue(Bool(validate));
}

@end
