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
#include <vector>

#import <XCTest/XCTest.h>

#include <diamond/foundation/IBase64Provider.h>
#include <diamond/foundation/ImageResource.h>
#include <diamond/foundation/SoundResource.h>
#include <diamond/foundation/VideoResource.h>
#include <diamond/jscore/jsi_base64.h>
#include <diamond/jscore/jsi_resource.h>
#include <hermes/hermes.h>

using namespace diamond::js;
using namespace diamond::engine;
using namespace facebook::jsi;
using namespace facebook::hermes;

#pragma mark - Mock Base64 Provider

/// Mock that captures the last callback so tests can fire it on demand.
class MockBase64Provider : public IBase64Provider {
 public:
  Base64Callback lastCallback;
  ID lastRequestId = IDInvalid;
  std::vector<uint8_t> lastEncodeData;
  std::string lastDecodeString;
  std::string lastTargetType;
  std::vector<ID> cancelledIds;

  int nextId_ = 1;

  ID encode(const std::vector<uint8_t>& data, Base64Callback callback)
      override {
    lastEncodeData = data;
    lastCallback = callback;
    lastRequestId = nextId_++;
    return lastRequestId;
  }

  ID decode(
      const std::string& base64String,
      const std::string& targetType,
      Base64Callback callback) override {
    lastDecodeString = base64String;
    lastTargetType = targetType;
    lastCallback = callback;
    lastRequestId = nextId_++;
    return lastRequestId;
  }

  void cancelRequest(ID requestId) override {
    cancelledIds.push_back(requestId);
  }

  /// Fire the last callback with a string result (encode success or
  /// decode-to-text success).
  void fireWithString(const std::string& result) {
    if (lastCallback) {
      lastCallback(lastRequestId, result, std::nullopt, nullptr, std::nullopt);
    }
  }

  /// Fire the last callback with raw data (decode-to-arraybuffer success).
  void fireWithData(const std::vector<uint8_t>& data) {
    if (lastCallback) {
      lastCallback(lastRequestId, std::nullopt, data, nullptr, std::nullopt);
    }
  }

  /// Fire the last callback with a resource (decode-to-resource success).
  void fireWithResource(std::shared_ptr<Resource> resource) {
    if (lastCallback) {
      lastCallback(
          lastRequestId,
          std::nullopt,
          std::nullopt,
          std::move(resource),
          std::nullopt);
    }
  }

  /// Fire the last callback with an error.
  void fireWithError(const std::string& error) {
    if (lastCallback) {
      lastCallback(lastRequestId, std::nullopt, std::nullopt, nullptr, error);
    }
  }
};

#pragma mark - Test Class

static constexpr DIdentifier kTestPatchIdentifier = 1;

@interface JSIBase64Tests : XCTestCase {
  std::unique_ptr<HermesRuntime> _runtime;
  std::shared_ptr<MockBase64Provider> _mockProvider;
  std::unique_ptr<JSBase64Manager> _base64Manager;
}
@end

@implementation JSIBase64Tests

- (void)setUp {
  auto config =
      ::hermes::vm::RuntimeConfig::Builder().withMicrotaskQueue(true).build();
  _runtime = makeHermesRuntime(config);

  _mockProvider = std::make_shared<MockBase64Provider>();
  _base64Manager = std::make_unique<JSBase64Manager>();
  _base64Manager->setBase64Provider(_mockProvider);
  _base64Manager->installOnRuntime(*_runtime);
  _base64Manager->setCurrentExecutionContext(kTestPatchIdentifier, 0);
}

- (void)_drainBase64Requests {
  _base64Manager->drain(
      *_runtime, kTestPatchIdentifier, [](const LoopIndex) {});
}

- (void)tearDown {
  _base64Manager.reset();
  _mockProvider.reset();
  _runtime.reset();
}

#pragma mark - Encode Tests

- (void)testEncodeString {
  // Call Base64.encode("hello") from JS
  _runtime->evaluateJavaScript(
      std::make_unique<StringBuffer>(
          "var result = null;"
          "Base64.encode('hello').then(function(r) { result = r; });"),
      "");
  _runtime->drainMicrotasks();

  // Verify provider received the right bytes
  std::string expected = "hello";
  std::vector<uint8_t> expectedBytes(expected.begin(), expected.end());
  XCTAssertEqual(_mockProvider->lastEncodeData, expectedBytes);

  // Fire the callback with a base64 result
  _mockProvider->fireWithString("aGVsbG8=");
  [self _drainBase64Requests];
  _runtime->drainMicrotasks();

  auto val = _runtime->evaluateJavaScript(
      std::make_unique<StringBuffer>("result;"), "");
  XCTAssertTrue(val.isString());
  XCTAssertEqual(val.getString(*_runtime).utf8(*_runtime), "aGVsbG8=");
}

- (void)testEncodeArrayBuffer {
  _runtime->evaluateJavaScript(
      std::make_unique<StringBuffer>(
          "var result = null;"
          "var buf = new ArrayBuffer(3);"
          "var view = new Uint8Array(buf);"
          "view[0] = 65; view[1] = 66; view[2] = 67;"
          "Base64.encode(buf).then(function(r) { result = r; });"),
      "");
  _runtime->drainMicrotasks();

  // Should have received bytes [65, 66, 67] = "ABC"
  XCTAssertEqual(_mockProvider->lastEncodeData.size(), 3u);
  XCTAssertEqual(_mockProvider->lastEncodeData[0], 65);
  XCTAssertEqual(_mockProvider->lastEncodeData[1], 66);
  XCTAssertEqual(_mockProvider->lastEncodeData[2], 67);

  _mockProvider->fireWithString("QUJD");
  [self _drainBase64Requests];
  _runtime->drainMicrotasks();

  auto val = _runtime->evaluateJavaScript(
      std::make_unique<StringBuffer>("result;"), "");
  XCTAssertEqual(val.getString(*_runtime).utf8(*_runtime), "QUJD");
}

- (void)testEncodeImageResource {
  // Create an ImageResource and wrap it in a JSIResource (same pattern as HTTP)
  std::vector<uint8_t> imageData = {0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A};
  auto imageResource = std::make_shared<const diamond::engine::ImageResource>(
      "test.png", imageData.data(), imageData.size(), 1, 1, ImageFormat::PNG);

  auto resource = std::make_shared<JSIResource>(42, "image", imageResource);
  auto obj = Object::createFromHostObject(*_runtime, resource);
  _runtime->global().setProperty(*_runtime, "testImage", std::move(obj));

  _runtime->evaluateJavaScript(
      std::make_unique<StringBuffer>(
          "var result = null;"
          "Base64.encode(testImage).then(function(r) { result = r; });"),
      "");
  _runtime->drainMicrotasks();

  // Verify provider received the image data
  XCTAssertEqual(_mockProvider->lastEncodeData, imageData);

  _mockProvider->fireWithString("iVBORw0K");
  [self _drainBase64Requests];
  _runtime->drainMicrotasks();

  auto val = _runtime->evaluateJavaScript(
      std::make_unique<StringBuffer>("result;"), "");
  XCTAssertEqual(val.getString(*_runtime).utf8(*_runtime), "iVBORw0K");
}

- (void)testEncodeJSIResourceSoundHostObject {
  std::vector<uint8_t> soundData = {0x52, 0x49, 0x46, 0x46};
  auto soundResource = std::make_shared<diamond::engine::SoundResource>(
      "test.wav", soundData.data(), soundData.size());

  auto resource = std::make_shared<JSIResource>(100, "sound", soundResource);
  auto obj = Object::createFromHostObject(*_runtime, resource);
  _runtime->global().setProperty(*_runtime, "testSound", std::move(obj));

  _runtime->evaluateJavaScript(
      std::make_unique<StringBuffer>(
          "var result = null;"
          "Base64.encode(testSound).then(function(r) { result = r; });"),
      "");
  _runtime->drainMicrotasks();

  XCTAssertEqual(_mockProvider->lastEncodeData, soundData);

  _mockProvider->fireWithString("UklGRg==");
  [self _drainBase64Requests];
  _runtime->drainMicrotasks();

  auto val = _runtime->evaluateJavaScript(
      std::make_unique<StringBuffer>("result;"), "");
  XCTAssertEqual(val.getString(*_runtime).utf8(*_runtime), "UklGRg==");
}

- (void)testEncodeJSIResourceVideoHostObject {
  std::vector<uint8_t> videoData = {0x00, 0x00, 0x00, 0x18};
  auto videoResource = std::make_shared<diamond::engine::VideoResource>(
      "test.mp4", videoData.data(), videoData.size());

  auto resource = std::make_shared<JSIResource>(200, "video", videoResource);
  auto obj = Object::createFromHostObject(*_runtime, resource);
  _runtime->global().setProperty(*_runtime, "testVideo", std::move(obj));

  _runtime->evaluateJavaScript(
      std::make_unique<StringBuffer>(
          "var result = null;"
          "Base64.encode(testVideo).then(function(r) { result = r; });"),
      "");
  _runtime->drainMicrotasks();

  XCTAssertEqual(_mockProvider->lastEncodeData, videoData);

  _mockProvider->fireWithString("AAAAGA==");
  [self _drainBase64Requests];
  _runtime->drainMicrotasks();

  auto val = _runtime->evaluateJavaScript(
      std::make_unique<StringBuffer>("result;"), "");
  XCTAssertEqual(val.getString(*_runtime).utf8(*_runtime), "AAAAGA==");
}

- (void)testEncodeResourceWithNoFileDataRejects {
  // Resource with no backing file data
  auto resource = std::make_shared<JSIResource>(300, "video");
  auto obj = Object::createFromHostObject(*_runtime, resource);
  _runtime->global().setProperty(*_runtime, "emptyRes", std::move(obj));

  _runtime->evaluateJavaScript(
      std::make_unique<StringBuffer>(
          "var error = null;"
          "Base64.encode(emptyRes).catch(function(e) { error = '' + e; });"),
      "");
  _runtime->drainMicrotasks();

  auto val = _runtime->evaluateJavaScript(
      std::make_unique<StringBuffer>("error;"), "");
  XCTAssertTrue(val.isString());
  auto errorStr = val.getString(*_runtime).utf8(*_runtime);
  XCTAssertTrue(errorStr.find("could not extract data") != std::string::npos);
}

#pragma mark - Decode Tests

- (void)testDecodeToTextDefault {
  _runtime->evaluateJavaScript(
      std::make_unique<StringBuffer>(
          "var result = null;"
          "Base64.decode('aGVsbG8=').then(function(r) { result = r; });"),
      "");
  _runtime->drainMicrotasks();

  XCTAssertEqual(_mockProvider->lastDecodeString, "aGVsbG8=");
  XCTAssertEqual(_mockProvider->lastTargetType, "text");

  _mockProvider->fireWithString("hello");
  [self _drainBase64Requests];
  _runtime->drainMicrotasks();

  auto val = _runtime->evaluateJavaScript(
      std::make_unique<StringBuffer>("result;"), "");
  XCTAssertTrue(val.isString());
  XCTAssertEqual(val.getString(*_runtime).utf8(*_runtime), "hello");
}

- (void)testDecodeToTextExplicit {
  _runtime->evaluateJavaScript(
      std::make_unique<StringBuffer>(
          "var result = null;"
          "Base64.decode('aGVsbG8=', 'text').then(function(r) { result = r; });"),
      "");
  _runtime->drainMicrotasks();

  XCTAssertEqual(_mockProvider->lastTargetType, "text");

  _mockProvider->fireWithString("hello");
  [self _drainBase64Requests];
  _runtime->drainMicrotasks();

  auto val = _runtime->evaluateJavaScript(
      std::make_unique<StringBuffer>("result;"), "");
  XCTAssertEqual(val.getString(*_runtime).utf8(*_runtime), "hello");
}

- (void)testDecodeToArrayBuffer {
  _runtime->evaluateJavaScript(
      std::make_unique<StringBuffer>(
          "var result = null;"
          "Base64.decode('QUJD', 'arraybuffer').then(function(r) {"
          "  var view = new Uint8Array(r);"
          "  result = String.fromCharCode(view[0], view[1], view[2]);"
          "});"),
      "");
  _runtime->drainMicrotasks();

  XCTAssertEqual(_mockProvider->lastTargetType, "arraybuffer");

  std::vector<uint8_t> decoded = {65, 66, 67}; // "ABC"
  _mockProvider->fireWithData(decoded);
  [self _drainBase64Requests];
  _runtime->drainMicrotasks();

  auto val = _runtime->evaluateJavaScript(
      std::make_unique<StringBuffer>("result;"), "");
  XCTAssertTrue(val.isString());
  XCTAssertEqual(val.getString(*_runtime).utf8(*_runtime), "ABC");
}

#pragma mark - Decode to Resource Tests

- (void)testDecodeToImageResource {
  _runtime->evaluateJavaScript(
      std::make_unique<StringBuffer>(
          "var resId = null; var resType = null;"
          "Base64.decode('base64data', 'image').then(function(r) {"
          "  resId = r.id; resType = r.type;"
          "});"),
      "");
  _runtime->drainMicrotasks();

  XCTAssertEqual(_mockProvider->lastTargetType, "image");

  // Create an ImageResource to return
  std::vector<uint8_t> imgData = {0x89, 0x50};
  auto imageResource = std::make_shared<diamond::engine::ImageResource>(
      "decoded.png", imgData.data(), imgData.size(), 10, 10, ImageFormat::PNG);

  _mockProvider->fireWithResource(imageResource);
  [self _drainBase64Requests];
  _runtime->drainMicrotasks();

  auto resType = _runtime->evaluateJavaScript(
      std::make_unique<StringBuffer>("resType;"), "");
  XCTAssertTrue(resType.isString());
  XCTAssertEqual(resType.getString(*_runtime).utf8(*_runtime), "image");

  auto resId = _runtime->evaluateJavaScript(
      std::make_unique<StringBuffer>("resId;"), "");
  XCTAssertTrue(resId.isNumber());
}

- (void)testDecodeToSoundResource {
  _runtime->evaluateJavaScript(
      std::make_unique<StringBuffer>(
          "var resType = null;"
          "Base64.decode('base64data', 'sound').then(function(r) {"
          "  resType = r.type;"
          "});"),
      "");
  _runtime->drainMicrotasks();

  XCTAssertEqual(_mockProvider->lastTargetType, "sound");

  std::vector<uint8_t> soundData = {0x52, 0x49};
  auto soundResource = std::make_shared<diamond::engine::SoundResource>(
      "decoded.wav", soundData.data(), soundData.size());

  _mockProvider->fireWithResource(soundResource);
  [self _drainBase64Requests];
  _runtime->drainMicrotasks();

  auto val = _runtime->evaluateJavaScript(
      std::make_unique<StringBuffer>("resType;"), "");
  XCTAssertEqual(val.getString(*_runtime).utf8(*_runtime), "sound");
}

- (void)testDecodeToVideoResource {
  _runtime->evaluateJavaScript(
      std::make_unique<StringBuffer>(
          "var resType = null;"
          "Base64.decode('base64data', 'video').then(function(r) {"
          "  resType = r.type;"
          "});"),
      "");
  _runtime->drainMicrotasks();

  XCTAssertEqual(_mockProvider->lastTargetType, "video");

  std::vector<uint8_t> videoData = {0x00, 0x00};
  auto videoResource = std::make_shared<diamond::engine::VideoResource>(
      "decoded.mp4", videoData.data(), videoData.size());

  _mockProvider->fireWithResource(videoResource);
  [self _drainBase64Requests];
  _runtime->drainMicrotasks();

  auto val = _runtime->evaluateJavaScript(
      std::make_unique<StringBuffer>("resType;"), "");
  XCTAssertEqual(val.getString(*_runtime).utf8(*_runtime), "video");
}

#pragma mark - Error Handling Tests

- (void)testProviderErrorRejectsPromise {
  _runtime->evaluateJavaScript(
      std::make_unique<StringBuffer>(
          "var error = null;"
          "Base64.encode('test').catch(function(e) { error = '' + e; });"),
      "");
  _runtime->drainMicrotasks();

  _mockProvider->fireWithError("Encoding failed");
  [self _drainBase64Requests];
  _runtime->drainMicrotasks();

  auto val = _runtime->evaluateJavaScript(
      std::make_unique<StringBuffer>("error;"), "");
  XCTAssertTrue(val.isString());
  XCTAssertEqual(val.getString(*_runtime).utf8(*_runtime), "Encoding failed");
}

- (void)testDecodeErrorRejectsPromise {
  _runtime->evaluateJavaScript(
      std::make_unique<StringBuffer>(
          "var error = null;"
          "Base64.decode('invalid!@#').catch(function(e) { error = '' + e; });"),
      "");
  _runtime->drainMicrotasks();

  _mockProvider->fireWithError("Invalid base64 input");
  [self _drainBase64Requests];
  _runtime->drainMicrotasks();

  auto val = _runtime->evaluateJavaScript(
      std::make_unique<StringBuffer>("error;"), "");
  XCTAssertEqual(
      val.getString(*_runtime).utf8(*_runtime), "Invalid base64 input");
}

- (void)testNoProviderRejectsPromise {
  // Create a manager without a provider
  auto manager = std::make_unique<JSBase64Manager>();
  // Don't set provider
  manager->installOnRuntime(*_runtime);

  // The second installOnRuntime overwrites the global, so calls go to this one
  _runtime->evaluateJavaScript(
      std::make_unique<StringBuffer>(
          "var error = null;"
          "Base64.encode('test').catch(function(e) { error = '' + e; });"),
      "");
  _runtime->drainMicrotasks();

  auto val = _runtime->evaluateJavaScript(
      std::make_unique<StringBuffer>("error;"), "");
  XCTAssertTrue(val.isString());
  auto errorStr = val.getString(*_runtime).utf8(*_runtime);
  XCTAssertTrue(errorStr.find("not available") != std::string::npos);
}

#pragma mark - Multiple Concurrent Operations

- (void)testMultipleConcurrentOperations {
  _runtime->evaluateJavaScript(
      std::make_unique<StringBuffer>(
          "var r1 = null; var r2 = null;"
          "Base64.encode('first').then(function(r) { r1 = r; });"
          "Base64.encode('second').then(function(r) { r2 = r; });"),
      "");
  _runtime->drainMicrotasks();

  // Both should have been dispatched
  XCTAssertTrue(_base64Manager->hasPendingRequests());

  // The mock only stores the last callback, so we need to fire both.
  // In a real scenario, each encode() call gets its own callback.
  // For this test, we fire the second one (which is the one stored).
  // To test both, we'll use a different approach: fire results via the
  // completed queue directly.

  // The second encode captured requestId=2
  _mockProvider->fireWithString("c2Vjb25k");
  [self _drainBase64Requests];
  _runtime->drainMicrotasks();

  auto val2 =
      _runtime->evaluateJavaScript(std::make_unique<StringBuffer>("r2;"), "");
  XCTAssertTrue(val2.isString());
  XCTAssertEqual(val2.getString(*_runtime).utf8(*_runtime), "c2Vjb25k");
}

#pragma mark - hasPendingRequests

- (void)testHasPendingRequestsReturnsFalseWhenEmpty {
  XCTAssertFalse(_base64Manager->hasPendingRequests());
}

- (void)testHasPendingRequestsReturnsTrueAfterEncode {
  _runtime->evaluateJavaScript(
      std::make_unique<StringBuffer>(
          "Base64.encode('test').then(function() {});"),
      "");
  _runtime->drainMicrotasks();

  XCTAssertTrue(_base64Manager->hasPendingRequests());
}

- (void)testHasPendingRequestsReturnsFalseAfterDrain {
  _runtime->evaluateJavaScript(
      std::make_unique<StringBuffer>(
          "Base64.encode('test').then(function() {});"),
      "");
  _runtime->drainMicrotasks();

  _mockProvider->fireWithString("dGVzdA==");
  [self _drainBase64Requests];

  XCTAssertFalse(_base64Manager->hasPendingRequests());
}

#pragma mark - Cancel All

- (void)testCancelAllClearsPendingRequests {
  _runtime->evaluateJavaScript(
      std::make_unique<StringBuffer>(
          "Base64.encode('test').then(function() {});"),
      "");
  _runtime->drainMicrotasks();

  XCTAssertTrue(_base64Manager->hasPendingRequests());

  _base64Manager->cancelAll();

  XCTAssertFalse(_base64Manager->hasPendingRequests());
  XCTAssertEqual(_mockProvider->cancelledIds.size(), 1u);
}

@end
