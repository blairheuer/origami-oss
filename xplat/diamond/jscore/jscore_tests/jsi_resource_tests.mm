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

#include <memory>
#include <string>

#import <XCTest/XCTest.h>

#include <diamond/jscore/jsi_resource.h>
#include <hermes/hermes.h>

using namespace diamond::js;
using namespace diamond::engine;
using namespace facebook::jsi;
using namespace facebook::hermes;

@interface JSIResourceTests : XCTestCase {
  std::unique_ptr<HermesRuntime> _runtime;
}
@end

@implementation JSIResourceTests

- (void)setUp {
  auto config =
      ::hermes::vm::RuntimeConfig::Builder().withMicrotaskQueue(true).build();
  _runtime = makeHermesRuntime(config);
}

- (void)tearDown {
  _runtime.reset();
}

#pragma mark - Not Constructable from JS

- (void)testResourceIsNotAvailableAsGlobal {
  auto result = _runtime->evaluateJavaScript(
      std::make_unique<StringBuffer>("typeof Resource;"), "");
  XCTAssertEqual(result.getString(*_runtime).utf8(*_runtime), "undefined");
}

#pragma mark - C++ Created Resources Accessible in JS

- (void)testVideoResourceProperties {
  auto resource = std::make_shared<JSIResource>(42, "video");
  auto obj = Object::createFromHostObject(*_runtime, resource);
  _runtime->global().setProperty(*_runtime, "res", std::move(obj));

  auto id = _runtime->evaluateJavaScript(
      std::make_unique<StringBuffer>("res.id;"), "");
  XCTAssertTrue(id.isNumber());
  XCTAssertEqual(id.asNumber(), 42);

  auto type = _runtime->evaluateJavaScript(
      std::make_unique<StringBuffer>("res.type;"), "");
  XCTAssertTrue(type.isString());
  XCTAssertEqual(type.getString(*_runtime).utf8(*_runtime), "video");
}

- (void)testSoundResourceProperties {
  auto resource = std::make_shared<JSIResource>(100, "sound");
  auto obj = Object::createFromHostObject(*_runtime, resource);
  _runtime->global().setProperty(*_runtime, "res", std::move(obj));

  auto id = _runtime->evaluateJavaScript(
      std::make_unique<StringBuffer>("res.id;"), "");
  XCTAssertEqual(id.asNumber(), 100);

  auto type = _runtime->evaluateJavaScript(
      std::make_unique<StringBuffer>("res.type;"), "");
  XCTAssertEqual(type.getString(*_runtime).utf8(*_runtime), "sound");
}

- (void)test3DModelResourceProperties {
  auto resource = std::make_shared<JSIResource>(999, "3dmodel");
  auto obj = Object::createFromHostObject(*_runtime, resource);
  _runtime->global().setProperty(*_runtime, "res", std::move(obj));

  auto id = _runtime->evaluateJavaScript(
      std::make_unique<StringBuffer>("res.id;"), "");
  XCTAssertEqual(id.asNumber(), 999);

  auto type = _runtime->evaluateJavaScript(
      std::make_unique<StringBuffer>("res.type;"), "");
  XCTAssertEqual(type.getString(*_runtime).utf8(*_runtime), "3dmodel");
}

#pragma mark - Host Object Round-Trip

- (void)testCppToJsToCppRoundTrip {
  auto resource = std::make_shared<JSIResource>(12345, "video");
  auto obj = Object::createFromHostObject(*_runtime, resource);
  _runtime->global().setProperty(*_runtime, "res", std::move(obj));

  // Read it back from JS global as a host object
  auto rVal =
      _runtime->global().getProperty(*_runtime, "res").getObject(*_runtime);
  XCTAssertTrue(rVal.isHostObject(*_runtime));

  auto hostObj = rVal.asHostObject(*_runtime);
  auto retrieved = std::dynamic_pointer_cast<JSIResource>(hostObj);
  XCTAssertTrue(retrieved != nullptr);
  XCTAssertEqual(retrieved->resourceID(), 12345u);
  XCTAssertEqual(retrieved->type(), "video");
}

- (void)testResourcePassedThroughJsFunction {
  // Create resource from C++ and set on global
  auto resource = std::make_shared<JSIResource>(77, "sound");
  auto obj = Object::createFromHostObject(*_runtime, resource);
  _runtime->global().setProperty(*_runtime, "myResource", std::move(obj));

  // JS function that reads properties and returns them
  _runtime->evaluateJavaScript(
      std::make_unique<StringBuffer>("var capturedId = myResource.id;"
                                     "var capturedType = myResource.type;"),
      "");

  auto capturedId = _runtime->evaluateJavaScript(
      std::make_unique<StringBuffer>("capturedId;"), "");
  XCTAssertEqual(capturedId.asNumber(), 77);

  auto capturedType = _runtime->evaluateJavaScript(
      std::make_unique<StringBuffer>("capturedType;"), "");
  XCTAssertEqual(capturedType.getString(*_runtime).utf8(*_runtime), "sound");
}

- (void)testResourcePropertiesAreReadOnly {
  auto resource = std::make_shared<JSIResource>(50, "video");
  auto obj = Object::createFromHostObject(*_runtime, resource);
  _runtime->global().setProperty(*_runtime, "res", std::move(obj));

  // Attempting to set id should not change the underlying value
  _runtime->evaluateJavaScript(
      std::make_unique<StringBuffer>("res.id = 999; res.type = 'hacked';"), "");

  // Original values should be preserved
  XCTAssertEqual(resource->resourceID(), 50u);
  XCTAssertEqual(resource->type(), "video");

  auto id = _runtime->evaluateJavaScript(
      std::make_unique<StringBuffer>("res.id;"), "");
  XCTAssertEqual(id.asNumber(), 50);

  auto type = _runtime->evaluateJavaScript(
      std::make_unique<StringBuffer>("res.type;"), "");
  XCTAssertEqual(type.getString(*_runtime).utf8(*_runtime), "video");
}

@end
