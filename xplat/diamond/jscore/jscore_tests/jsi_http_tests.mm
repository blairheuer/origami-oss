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

#include <diamond/foundation/ImageResource.h>
#include <diamond/foundation/Model3DResource.h>
#include <diamond/foundation/SoundResource.h>
#include <diamond/foundation/VideoResource.h>
#include <diamond/image/Image.h>
#include <diamond/jscore/jsi_http.h>
#include <diamond/jscore/jsi_image.h>
#include <diamond/jscore/jsi_resource.h>
#include <diamond/network/INetworkRequestManager.h>
#include <hermes/hermes.h>

using namespace diamond::js;
using namespace diamond::engine;
using namespace diamond::network;
using namespace facebook::jsi;
using namespace facebook::hermes;

#pragma mark - Mock Network Request Manager

/// Mock that captures the last request callback so tests can fire it on demand.
/// Also stores what was requested for assertions.
class MockNetworkRequestManagerUnit : public INetworkRequestManager {
 public:
  // Captured from last makeRequest call
  NetworkRequestCallback lastCallback;
  ID lastRequestId = IDInvalid;
  HTTPRequestMethod lastMethod = HTTPRequestMethod::GET;
  HTTPRequestContentType lastContentType = HTTPRequestContentType::AUTO;
  std::string lastUrl;
  Unstructured lastHeaders{Unstructured::Map()};
  Unstructured lastUrlParameters{Unstructured::Map()};
  Unstructured lastBody{Unstructured::Map()};
  bool lastDisableTimeout = false;
  bool lastGraphqlStream = false;

  // Captured files for multipart
  NetworkRequestFiles lastFiles;
  NetworkRequestFileInfoFn lastFileInfoFn;
  NetworkRequestFileExistsFn lastFileExistsFn;

  // Track cancellations
  std::vector<ID> cancelledIds;

  int nextId_ = 1;

  ID makeRequest(
      const HTTPRequestMethod method,
      const HTTPRequestContentType contentType,
      const std::string& url,
      const Unstructured& getParams,
      const Unstructured& body,
      const NetworkRequestFiles& files,
      const NetworkRequestFileInfoFn& fileInfoFn,
      const NetworkRequestFileExistsFn& fileExistsFn,
      const std::string&,
      const Unstructured& requestHeaders,
      const bool disableTimeout,
      const NetworkRequestCallback& callback,
      const bool ExpectGraphQLStreamResponse) override {
    lastMethod = method;
    lastContentType = contentType;
    lastUrl = url;
    lastUrlParameters = getParams;
    lastBody = body;
    lastFiles = files;
    lastFileInfoFn = fileInfoFn;
    lastFileExistsFn = fileExistsFn;
    lastHeaders = requestHeaders;
    lastDisableTimeout = disableTimeout;
    lastGraphqlStream = ExpectGraphQLStreamResponse;
    lastCallback = callback;
    lastRequestId = nextId_++;
    return lastRequestId;
  }

  bool cancelRequest(const ID requestID) override {
    cancelledIds.push_back(requestID);
    return true;
  }

  void setCachedResponseForRequest(const ID, const ID, const std::string&)
      override {}

  void reset(void) override {}

  // Test helpers

  /// Simulate a successful response with text body.
  void fireSuccess(const std::string& body) {
    if (lastCallback) {
      lastCallback(
          lastRequestId,
          reinterpret_cast<const unsigned char*>(body.data()),
          body.size(),
          std::nullopt,
          std::nullopt,
          std::nullopt,
          true);
    }
  }

  /// Simulate a streaming chunk (isEOM=false).
  void fireChunk(const std::string& chunk) {
    if (lastCallback) {
      lastCallback(
          lastRequestId,
          reinterpret_cast<const unsigned char*>(chunk.data()),
          chunk.size(),
          std::nullopt,
          std::nullopt,
          std::nullopt,
          false);
    }
  }

  /// Simulate end-of-stream (isEOM=true, empty body).
  void fireEnd() {
    if (lastCallback) {
      lastCallback(
          lastRequestId,
          nullptr,
          0,
          std::nullopt,
          std::nullopt,
          std::nullopt,
          true);
    }
  }

  /// Simulate a network error.
  void fireError(const std::string& errorMsg) {
    if (lastCallback) {
      lastCallback(
          lastRequestId,
          nullptr,
          0,
          Unstructured(errorMsg),
          std::nullopt,
          std::nullopt,
          true);
    }
  }
};

#pragma mark - Test Interface

static constexpr DIdentifier kTestPatchIdentifier = 1;

@interface JSIHttpManagerTests : XCTestCase
@end

@implementation JSIHttpManagerTests {
  std::unique_ptr<HermesRuntime> _runtime;
  std::unique_ptr<JSHttpManager> _httpManager;
  std::shared_ptr<MockNetworkRequestManagerUnit> _mockNetwork;
}

#pragma mark - Setup

- (void)setUp {
  [super setUp];
  auto config =
      ::hermes::vm::RuntimeConfig::Builder().withMicrotaskQueue(true).build();
  _runtime = makeHermesRuntime(config);
  _httpManager = std::make_unique<JSHttpManager>();
  _mockNetwork = std::make_shared<MockNetworkRequestManagerUnit>();
  _httpManager->setNetworkRequestManager(_mockNetwork);
  _httpManager->installOnRuntime(*_runtime);
  _httpManager->setCurrentExecutionContext(kTestPatchIdentifier, 0);
}

- (void)_drainHttpRequests {
  _httpManager->drain(*_runtime, kTestPatchIdentifier, [](const LoopIndex) {});
}

- (void)tearDown {
  _httpManager.reset();
  _mockNetwork.reset();
  _runtime.reset();
  [super tearDown];
}

#pragma mark - Basic State Tests

- (void)testInitiallyHasNoPendingRequests {
  XCTAssertFalse(_httpManager->hasPendingRequests());
}

- (void)testDrainWithNoPendingRequestsIsNoOp {
  [self _drainHttpRequests];
  XCTAssertFalse(_httpManager->hasPendingRequests());
}

#pragma mark - Request Dispatch Tests

- (void)testRequestDispatchesToNetworkManager {
  _runtime->evaluateJavaScript(
      std::make_unique<StringBuffer>(
          "Http.request('GET', 'https://example.com/api');"),
      "");

  XCTAssertTrue(_httpManager->hasPendingRequests());
  XCTAssertEqual(_mockNetwork->lastUrl, "https://example.com/api");
  XCTAssertEqual(_mockNetwork->lastMethod, HTTPRequestMethod::GET);
}

- (void)testRequestReturnsUndefinedWithMissingArgs {
  auto result = _runtime->evaluateJavaScript(
      std::make_unique<StringBuffer>("Http.request();"), "");

  XCTAssertTrue(result.isUndefined());
  XCTAssertFalse(_httpManager->hasPendingRequests());
}

- (void)testRequestReturnsUndefinedWithOneArg {
  auto result = _runtime->evaluateJavaScript(
      std::make_unique<StringBuffer>("Http.request('GET');"), "");

  XCTAssertTrue(result.isUndefined());
  XCTAssertFalse(_httpManager->hasPendingRequests());
}

- (void)testRequestReturnsPromise {
  _runtime->evaluateJavaScript(
      std::make_unique<StringBuffer>(
          "var result = Http.request('GET', 'https://example.com');"),
      "");

  auto result = _runtime->global().getProperty(*_runtime, "result");
  XCTAssertTrue(result.isObject());

  auto obj = result.getObject(*_runtime);
  auto thenProp = obj.getProperty(*_runtime, "then");
  XCTAssertTrue(thenProp.isObject());
}

#pragma mark - HTTP Method Mapping Tests

- (void)testGetMethod {
  _runtime->evaluateJavaScript(
      std::make_unique<StringBuffer>(
          "Http.request('GET', 'https://example.com');"),
      "");
  XCTAssertEqual(_mockNetwork->lastMethod, HTTPRequestMethod::GET);
}

- (void)testPostMethod {
  _runtime->evaluateJavaScript(
      std::make_unique<StringBuffer>(
          "Http.request('POST', 'https://example.com');"),
      "");
  XCTAssertEqual(_mockNetwork->lastMethod, HTTPRequestMethod::POST);
}

- (void)testPutMethod {
  _runtime->evaluateJavaScript(
      std::make_unique<StringBuffer>(
          "Http.request('PUT', 'https://example.com');"),
      "");
  XCTAssertEqual(_mockNetwork->lastMethod, HTTPRequestMethod::PUT);
}

- (void)testDeleteMethod {
  _runtime->evaluateJavaScript(
      std::make_unique<StringBuffer>(
          "Http.request('DELETE', 'https://example.com');"),
      "");
  XCTAssertEqual(_mockNetwork->lastMethod, HTTPRequestMethod::DELETE);
}

- (void)testPatchMethod {
  _runtime->evaluateJavaScript(
      std::make_unique<StringBuffer>(
          "Http.request('PATCH', 'https://example.com');"),
      "");
  XCTAssertEqual(_mockNetwork->lastMethod, HTTPRequestMethod::PATCH);
}

- (void)testHeadMethod {
  _runtime->evaluateJavaScript(
      std::make_unique<StringBuffer>(
          "Http.request('HEAD', 'https://example.com');"),
      "");
  XCTAssertEqual(_mockNetwork->lastMethod, HTTPRequestMethod::HEAD);
}

- (void)testOptionsMethod {
  _runtime->evaluateJavaScript(
      std::make_unique<StringBuffer>(
          "Http.request('OPTIONS', 'https://example.com');"),
      "");
  XCTAssertEqual(_mockNetwork->lastMethod, HTTPRequestMethod::OPTIONS);
}

- (void)testUnknownMethodDefaultsToGet {
  _runtime->evaluateJavaScript(
      std::make_unique<StringBuffer>(
          "Http.request('BOGUS', 'https://example.com');"),
      "");
  XCTAssertEqual(_mockNetwork->lastMethod, HTTPRequestMethod::GET);
}

#pragma mark - Promise Resolution Tests

- (void)testSuccessfulResponseResolvesWithHttpResponse {
  _runtime->evaluateJavaScript(
      std::make_unique<StringBuffer>(
          "var resolved = '';"
          "Http.request('GET', 'https://example.com').then(function(response) {"
          "  resolved = response.text();"
          "});"),
      "");

  _mockNetwork->fireSuccess("{\"status\": \"ok\"}");

  [self _drainHttpRequests];
  _runtime->drainMicrotasks();

  auto resolved = _runtime->global()
                      .getProperty(*_runtime, "resolved")
                      .getString(*_runtime)
                      .utf8(*_runtime);
  XCTAssertEqual(resolved, "{\"status\": \"ok\"}");
}

- (void)testHttpResponseOkIsTrue {
  _runtime->evaluateJavaScript(
      std::make_unique<StringBuffer>(
          "var isOk = false;"
          "Http.request('GET', 'https://example.com').then(function(response) {"
          "  isOk = response.ok;"
          "});"),
      "");

  _mockNetwork->fireSuccess("ok");

  [self _drainHttpRequests];
  _runtime->drainMicrotasks();

  auto isOk = _runtime->global().getProperty(*_runtime, "isOk").getBool();
  XCTAssertTrue(isOk);
}

- (void)testNetworkErrorRejectsPromise {
  _runtime->evaluateJavaScript(
      std::make_unique<StringBuffer>(
          "var errorMsg = '';"
          "Http.request('GET', 'https://example.com')"
          "  .then(function() {})"
          "  .catch(function(err) { errorMsg = err; });"),
      "");

  _mockNetwork->fireError("Connection timeout");

  [self _drainHttpRequests];
  _runtime->drainMicrotasks();

  auto errorMsg = _runtime->global()
                      .getProperty(*_runtime, "errorMsg")
                      .getString(*_runtime)
                      .utf8(*_runtime);
  XCTAssertEqual(errorMsg, "Connection timeout");
}

- (void)testPendingRequestClearedAfterResolve {
  _runtime->evaluateJavaScript(
      std::make_unique<StringBuffer>(
          "Http.request('GET', 'https://example.com');"),
      "");

  XCTAssertTrue(_httpManager->hasPendingRequests());

  _mockNetwork->fireSuccess("ok");
  [self _drainHttpRequests];

  XCTAssertFalse(_httpManager->hasPendingRequests());
}

- (void)testPendingRequestClearedAfterReject {
  _runtime->evaluateJavaScript(
      std::make_unique<StringBuffer>(
          "Http.request('GET', 'https://example.com')"
          "  .catch(function() {});"),
      "");

  XCTAssertTrue(_httpManager->hasPendingRequests());

  _mockNetwork->fireError("fail");
  [self _drainHttpRequests];

  XCTAssertFalse(_httpManager->hasPendingRequests());
}

#pragma mark - Drain Timing Tests

- (void)testDrainResolvesWithoutEvaluate {
  _runtime->evaluateJavaScript(
      std::make_unique<StringBuffer>(
          "var resolved = false;"
          "Http.request('GET', 'https://example.com').then(function(response) {"
          "  resolved = response.ok;"
          "});"),
      "");

  _mockNetwork->fireSuccess("ok");

  [self _drainHttpRequests];
  _runtime->drainMicrotasks();

  auto resolved =
      _runtime->global().getProperty(*_runtime, "resolved").getBool();
  XCTAssertTrue(resolved);
}

- (void)testDrainBeforeResponseIsNoOp {
  _runtime->evaluateJavaScript(
      std::make_unique<StringBuffer>(
          "var resolved = false;"
          "Http.request('GET', 'https://example.com').then(function() {"
          "  resolved = true;"
          "});"),
      "");

  [self _drainHttpRequests];
  _runtime->drainMicrotasks();

  auto resolved =
      _runtime->global().getProperty(*_runtime, "resolved").getBool();
  XCTAssertFalse(resolved);
  XCTAssertTrue(_httpManager->hasPendingRequests());
}

#pragma mark - Cancellation Tests

- (void)testCancelAllCancelsPendingRequests {
  _runtime->evaluateJavaScript(
      std::make_unique<StringBuffer>(
          "Http.request('GET', 'https://example.com/a');"
          "Http.request('GET', 'https://example.com/b');"),
      "");

  XCTAssertTrue(_httpManager->hasPendingRequests());

  _httpManager->cancelAll();

  XCTAssertFalse(_httpManager->hasPendingRequests());
  XCTAssertEqual(_mockNetwork->cancelledIds.size(), 2);
}

#pragma mark - Async/Await Pattern Tests

- (void)testAsyncAwaitWithHttpRequest {
  _runtime->evaluateJavaScript(
      std::make_unique<StringBuffer>(
          "var result = '';"
          "(async function() {"
          "  var response = await Http.request('GET', 'https://example.com');"
          "  result = response.text();"
          "})();"),
      "");

  _mockNetwork->fireSuccess("async-result");
  [self _drainHttpRequests];
  _runtime->drainMicrotasks();

  auto result = _runtime->global()
                    .getProperty(*_runtime, "result")
                    .getString(*_runtime)
                    .utf8(*_runtime);
  XCTAssertEqual(result, "async-result");
}

- (void)testAsyncAwaitWithTryCatch {
  _runtime->evaluateJavaScript(
      std::make_unique<StringBuffer>(
          "var caught = '';"
          "(async function() {"
          "  try {"
          "    await Http.request('GET', 'https://example.com');"
          "  } catch(e) {"
          "    caught = e;"
          "  }"
          "})();"),
      "");

  _mockNetwork->fireError("network down");
  [self _drainHttpRequests];
  _runtime->drainMicrotasks();

  auto caught = _runtime->global()
                    .getProperty(*_runtime, "caught")
                    .getString(*_runtime)
                    .utf8(*_runtime);
  XCTAssertEqual(caught, "network down");
}

#pragma mark - No Network Manager Edge Case

- (void)testRequestWithNoNetworkManagerReturnsUndefined {
  auto noNetworkManager = std::make_unique<JSHttpManager>();
  auto runtime = makeHermesRuntime(
      ::hermes::vm::RuntimeConfig::Builder().withMicrotaskQueue(true).build());
  noNetworkManager->installOnRuntime(*runtime);

  auto result = runtime->evaluateJavaScript(
      std::make_unique<StringBuffer>(
          "Http.request('GET', 'https://example.com');"),
      "");

  XCTAssertTrue(result.isUndefined());
  XCTAssertFalse(noNetworkManager->hasPendingRequests());
}

#pragma mark - Request Options Tests

- (void)testCustomHeadersPassedToNetworkManager {
  _runtime->evaluateJavaScript(
      std::make_unique<StringBuffer>(
          "Http.request('GET', 'https://example.com', {"
          "  headers: { 'Authorization': 'Bearer abc123', 'X-Custom': 'test' }"
          "});"),
      "");

  const auto& headers = _mockNetwork->lastHeaders.asMap();
  XCTAssertEqual(headers.size(), 2);
  XCTAssertEqual(headers.at("Authorization").asString(), "Bearer abc123");
  XCTAssertEqual(headers.at("X-Custom").asString(), "test");
}

- (void)testUrlParametersPassedToNetworkManager {
  _runtime->evaluateJavaScript(
      std::make_unique<StringBuffer>(
          "Http.request('GET', 'https://example.com', {"
          "  urlParameters: { page: 1, limit: 10 }"
          "});"),
      "");

  const auto& params = _mockNetwork->lastUrlParameters.asMap();
  XCTAssertEqual(params.size(), 2);
}

- (void)testBodyObjectPassedToNetworkManager {
  _runtime->evaluateJavaScript(
      std::make_unique<StringBuffer>(
          "Http.request('POST', 'https://example.com', {"
          "  body: { name: 'John', age: 30 }"
          "});"),
      "");

  const auto& body = _mockNetwork->lastBody.asMap();
  XCTAssertEqual(body.size(), 2);
  XCTAssertEqual(body.at("name").asString(), "John");
}

- (void)testContentTypeJsonMapsCorrectly {
  _runtime->evaluateJavaScript(
      std::make_unique<StringBuffer>(
          "Http.request('POST', 'https://example.com', {"
          "  contentType: 'json'"
          "});"),
      "");

  XCTAssertEqual(
      _mockNetwork->lastContentType, HTTPRequestContentType::APPLICATION_JSON);
}

- (void)testContentTypeFormDataMapsCorrectly {
  _runtime->evaluateJavaScript(
      std::make_unique<StringBuffer>(
          "Http.request('POST', 'https://example.com', {"
          "  contentType: 'formData'"
          "});"),
      "");

  XCTAssertEqual(
      _mockNetwork->lastContentType,
      HTTPRequestContentType::MULTIPART_FORM_DATA);
}

- (void)testContentTypeDefaultsToAuto {
  _runtime->evaluateJavaScript(
      std::make_unique<StringBuffer>(
          "Http.request('GET', 'https://example.com');"),
      "");

  XCTAssertEqual(_mockNetwork->lastContentType, HTTPRequestContentType::AUTO);
}

- (void)testDisableTimeoutPassedToNetworkManager {
  _runtime->evaluateJavaScript(
      std::make_unique<StringBuffer>(
          "Http.request('GET', 'https://example.com', {"
          "  disableTimeout: true"
          "});"),
      "");

  XCTAssertTrue(_mockNetwork->lastDisableTimeout);
}

- (void)testDisableTimeoutDefaultsToFalse {
  _runtime->evaluateJavaScript(
      std::make_unique<StringBuffer>(
          "Http.request('GET', 'https://example.com');"),
      "");

  XCTAssertFalse(_mockNetwork->lastDisableTimeout);
}

- (void)testGraphqlStreamPassedToNetworkManager {
  _runtime->evaluateJavaScript(
      std::make_unique<StringBuffer>(
          "Http.request('POST', 'https://graph.facebook.com/graphql', {"
          "  graphqlStream: true"
          "});"),
      "");

  XCTAssertTrue(_mockNetwork->lastGraphqlStream);
}

- (void)testNoOptsStillWorks {
  _runtime->evaluateJavaScript(
      std::make_unique<StringBuffer>(
          "Http.request('GET', 'https://example.com');"),
      "");

  XCTAssertTrue(_httpManager->hasPendingRequests());
  XCTAssertEqual(_mockNetwork->lastUrl, "https://example.com");
  XCTAssertFalse(_mockNetwork->lastDisableTimeout);
  XCTAssertFalse(_mockNetwork->lastGraphqlStream);
}

#pragma mark - Convenience Method Tests

- (void)testGetSendsGetRequest {
  _runtime->evaluateJavaScript(
      std::make_unique<StringBuffer>("Http.get('https://example.com/data');"),
      "");

  XCTAssertTrue(_httpManager->hasPendingRequests());
  XCTAssertEqual(_mockNetwork->lastMethod, HTTPRequestMethod::GET);
  XCTAssertEqual(_mockNetwork->lastUrl, "https://example.com/data");
}

- (void)testGetPassesOptions {
  _runtime->evaluateJavaScript(
      std::make_unique<StringBuffer>("Http.get('https://example.com', {"
                                     "  headers: { 'X-Test': 'hello' }"
                                     "});"),
      "");

  const auto& headers = _mockNetwork->lastHeaders.asMap();
  XCTAssertEqual(headers.at("X-Test").asString(), "hello");
}

- (void)testPostSendsPostRequest {
  _runtime->evaluateJavaScript(
      std::make_unique<StringBuffer>("Http.post('https://example.com/data');"),
      "");

  XCTAssertEqual(_mockNetwork->lastMethod, HTTPRequestMethod::POST);
}

- (void)testPostPassesOptions {
  _runtime->evaluateJavaScript(
      std::make_unique<StringBuffer>("Http.post('https://example.com', {"
                                     "  body: { name: 'test' },"
                                     "  contentType: 'json'"
                                     "});"),
      "");

  XCTAssertEqual(_mockNetwork->lastMethod, HTTPRequestMethod::POST);
  XCTAssertEqual(
      _mockNetwork->lastContentType, HTTPRequestContentType::APPLICATION_JSON);
}

- (void)testGetJsonReturnsPromiseWithParsedJson {
  _runtime->evaluateJavaScript(
      std::make_unique<StringBuffer>(
          "var result = null;"
          "Http.getJson('https://example.com/api').then(function(data) {"
          "  result = data;"
          "});"),
      "");

  _mockNetwork->fireSuccess("{\"name\":\"John\",\"age\":30}");
  [self _drainHttpRequests];
  _runtime->drainMicrotasks();

  // getJson returns parsed JSON directly (not HttpResponse)
  auto resultName = _runtime->evaluateJavaScript(
      std::make_unique<StringBuffer>("result.name;"), "");
  XCTAssertTrue(resultName.isString());
  XCTAssertEqual(resultName.getString(*_runtime).utf8(*_runtime), "John");

  auto resultAge = _runtime->evaluateJavaScript(
      std::make_unique<StringBuffer>("result.age;"), "");
  XCTAssertTrue(resultAge.isNumber());
  XCTAssertEqual(resultAge.asNumber(), 30);
}

- (void)testPostJsonSendsJsonBodyAndReturnsParsedJson {
  _runtime->evaluateJavaScript(
      std::make_unique<StringBuffer>(
          "var result = null;"
          "Http.postJson('https://example.com/api', { action: 'create' })"
          "  .then(function(data) { result = data; });"),
      "");

  // Verify it sends as POST with json content type
  XCTAssertEqual(_mockNetwork->lastMethod, HTTPRequestMethod::POST);
  XCTAssertEqual(
      _mockNetwork->lastContentType, HTTPRequestContentType::APPLICATION_JSON);

  // Verify body was passed
  const auto& body = _mockNetwork->lastBody.asMap();
  XCTAssertEqual(body.at("action").asString(), "create");

  // Simulate response and verify parsed JSON is returned
  _mockNetwork->fireSuccess("{\"status\":\"ok\"}");
  [self _drainHttpRequests];
  _runtime->drainMicrotasks();

  auto resultStatus = _runtime->evaluateJavaScript(
      std::make_unique<StringBuffer>("result.status;"), "");
  XCTAssertEqual(resultStatus.getString(*_runtime).utf8(*_runtime), "ok");
}

- (void)testGetJsonReturnsPromise {
  _runtime->evaluateJavaScript(
      std::make_unique<StringBuffer>(
          "var p = Http.getJson('https://example.com');"),
      "");

  // Should return a Promise (has .then)
  auto result = _runtime->global().getProperty(*_runtime, "p");
  XCTAssertTrue(result.isObject());
  auto thenProp = result.getObject(*_runtime).getProperty(*_runtime, "then");
  XCTAssertTrue(thenProp.isObject());
}

#pragma mark - Response Type Tests

- (void)testResponseTypeRawResolvesWithArrayBuffer {
  _runtime->evaluateJavaScript(
      std::make_unique<StringBuffer>(
          "var result = null;"
          "Http.request('GET', 'https://example.com', {"
          "  responseType: 'raw'"
          "}).then(function(r) { result = r; });"),
      "");

  _mockNetwork->fireSuccess("hello bytes");
  [self _drainHttpRequests];
  _runtime->drainMicrotasks();

  // result should be an ArrayBuffer
  auto isArrayBuffer = _runtime->evaluateJavaScript(
      std::make_unique<StringBuffer>("result instanceof ArrayBuffer;"), "");
  XCTAssertTrue(isArrayBuffer.getBool());

  auto length = _runtime->evaluateJavaScript(
      std::make_unique<StringBuffer>("result.byteLength;"), "");
  XCTAssertEqual(length.asNumber(), 11); // "hello bytes" is 11 bytes
}

- (void)testResponseTypeRawPreservesBytes {
  _runtime->evaluateJavaScript(
      std::make_unique<StringBuffer>(
          "var result = null;"
          "Http.request('GET', 'https://example.com', {"
          "  responseType: 'raw'"
          "}).then(function(r) { result = r; });"),
      "");

  _mockNetwork->fireSuccess("ABC");
  [self _drainHttpRequests];
  _runtime->drainMicrotasks();

  // Read bytes via Uint8Array view
  auto byte0 = _runtime->evaluateJavaScript(
      std::make_unique<StringBuffer>("new Uint8Array(result)[0];"), "");
  XCTAssertEqual(byte0.asNumber(), 65); // 'A'

  auto byte1 = _runtime->evaluateJavaScript(
      std::make_unique<StringBuffer>("new Uint8Array(result)[1];"), "");
  XCTAssertEqual(byte1.asNumber(), 66); // 'B'
}

- (void)testResponseTypeVideoResolvesWithResource {
  _runtime->evaluateJavaScript(
      std::make_unique<StringBuffer>(
          "var result = null;"
          "Http.request('GET', 'https://example.com/vid.mp4', {"
          "  responseType: 'video'"
          "}).then(function(r) { result = r; });"),
      "");

  _mockNetwork->fireSuccess("fake video data");
  [self _drainHttpRequests];
  _runtime->drainMicrotasks();

  // result should be a Resource host object with type "video"
  auto type = _runtime->evaluateJavaScript(
      std::make_unique<StringBuffer>("result.type;"), "");
  XCTAssertEqual(type.getString(*_runtime).utf8(*_runtime), "video");

  auto id = _runtime->evaluateJavaScript(
      std::make_unique<StringBuffer>("result.id;"), "");
  XCTAssertTrue(id.isNumber());
  XCTAssertTrue(id.asNumber() > 0);
}

- (void)testResponseTypeSoundResolvesWithResource {
  _runtime->evaluateJavaScript(
      std::make_unique<StringBuffer>(
          "var result = null;"
          "Http.request('GET', 'https://example.com/audio.wav', {"
          "  responseType: 'sound'"
          "}).then(function(r) { result = r; });"),
      "");

  _mockNetwork->fireSuccess("fake sound data");
  [self _drainHttpRequests];
  _runtime->drainMicrotasks();

  auto type = _runtime->evaluateJavaScript(
      std::make_unique<StringBuffer>("result.type;"), "");
  XCTAssertEqual(type.getString(*_runtime).utf8(*_runtime), "sound");
}

- (void)testResponseType3DModelResolvesWithUSDZResource {
  _runtime->evaluateJavaScript(
      std::make_unique<StringBuffer>(
          "var result = null;"
          "Http.request('GET', 'https://example.com/model.usdz', {"
          "  responseType: '3dmodel'"
          "}).then(function(r) { result = r; });"),
      "");

  _mockNetwork->fireSuccess("fake 3d model data");
  [self _drainHttpRequests];
  _runtime->drainMicrotasks();

  auto type = _runtime->evaluateJavaScript(
      std::make_unique<StringBuffer>("result.type;"), "");
  XCTAssertEqual(type.getString(*_runtime).utf8(*_runtime), "3dmodel");

  auto result =
      _runtime->global().getProperty(*_runtime, "result").getObject(*_runtime);
  auto hostObject = result.asHostObject(*_runtime);
  auto resource = std::dynamic_pointer_cast<JSIResource>(hostObject);
  XCTAssertTrue(resource != nullptr);
  auto modelResource = resourceAsModel3D(resource->resource());
  XCTAssertTrue(modelResource != nullptr);
  XCTAssertEqual(modelResource->format(), Model3DFileFormat::USDZ);
}

- (void)testResponseType3DModelResolvesWithDAEResource {
  _runtime->evaluateJavaScript(
      std::make_unique<StringBuffer>(
          "var result = null;"
          "Http.request('GET', 'https://example.com/model.dae', {"
          "  responseType: '3dmodel'"
          "}).then(function(r) { result = r; });"),
      "");

  _mockNetwork->fireSuccess("fake 3d model data");
  [self _drainHttpRequests];
  _runtime->drainMicrotasks();

  auto result =
      _runtime->global().getProperty(*_runtime, "result").getObject(*_runtime);
  auto hostObject = result.asHostObject(*_runtime);
  auto resource = std::dynamic_pointer_cast<JSIResource>(hostObject);
  XCTAssertTrue(resource != nullptr);
  auto modelResource = resourceAsModel3D(resource->resource());
  XCTAssertTrue(modelResource != nullptr);
  XCTAssertEqual(modelResource->format(), Model3DFileFormat::DAE);
}

- (void)testResponseType3DModelRejectsGLBResource {
  _runtime->evaluateJavaScript(
      std::make_unique<StringBuffer>(
          "var error = null;"
          "Http.request('GET', 'https://example.com/model.glb', {"
          "  responseType: '3dmodel'"
          "}).catch(function(e) { error = e; });"),
      "");

  _mockNetwork->fireSuccess("fake 3d model data");
  [self _drainHttpRequests];
  _runtime->drainMicrotasks();

  auto error = _runtime->evaluateJavaScript(
      std::make_unique<StringBuffer>("error;"), "");
  XCTAssertEqual(
      error.getString(*_runtime).utf8(*_runtime),
      "Unsupported 3D model format.");
}

- (void)testResponseTypeVideoHasBackingResource {
  _runtime->evaluateJavaScript(
      std::make_unique<StringBuffer>(
          "var result = null;"
          "Http.request('GET', 'https://example.com/vid.mp4', {"
          "  responseType: 'video'"
          "}).then(function(r) { result = r; });"),
      "");

  _mockNetwork->fireSuccess("fake video data");
  [self _drainHttpRequests];
  _runtime->drainMicrotasks();

  // Verify C++ side has the backing resource
  auto rVal =
      _runtime->global().getProperty(*_runtime, "result").getObject(*_runtime);
  auto hostObj = rVal.asHostObject(*_runtime);
  auto resource = std::dynamic_pointer_cast<JSIResource>(hostObj);
  XCTAssertTrue(resource != nullptr);
  XCTAssertEqual(resource->type(), "video");
  XCTAssertTrue(resource->resource() != nullptr);
}

- (void)testDefaultResponseTypeResolvesWithHttpResponse {
  _runtime->evaluateJavaScript(
      std::make_unique<StringBuffer>(
          "var result = null;"
          "Http.request('GET', 'https://example.com')"
          "  .then(function(r) { result = r; });"),
      "");

  _mockNetwork->fireSuccess("hello");
  [self _drainHttpRequests];
  _runtime->drainMicrotasks();

  // Default response should have .text() method (HttpResponse)
  auto text = _runtime->evaluateJavaScript(
      std::make_unique<StringBuffer>("result.text();"), "");
  XCTAssertEqual(text.getString(*_runtime).utf8(*_runtime), "hello");
}

- (void)testResponseTypeImageRejectsInvalidImage {
  _runtime->evaluateJavaScript(
      std::make_unique<StringBuffer>(
          "var error = null;"
          "Http.request('GET', 'https://example.com/img.png', {"
          "  responseType: 'image'"
          "}).catch(function(e) { error = e; });"),
      "");

  // Send non-image data — should fail image parsing
  _mockNetwork->fireSuccess("not an image");
  [self _drainHttpRequests];
  _runtime->drainMicrotasks();

  auto error = _runtime->evaluateJavaScript(
      std::make_unique<StringBuffer>("error;"), "");
  XCTAssertTrue(error.isString());
}

#pragma mark - Per-Request Cancellation Tests

- (void)testPromiseHasCancelMethod {
  _runtime->evaluateJavaScript(
      std::make_unique<StringBuffer>(
          "var p = Http.request('GET', 'https://example.com');"
          "var hasCancelFn = typeof p.cancel === 'function';"),
      "");

  auto hasCancel =
      _runtime->global().getProperty(*_runtime, "hasCancelFn").getBool();
  XCTAssertTrue(hasCancel);
}

- (void)testCancelRejectsPromise {
  _runtime->evaluateJavaScript(
      std::make_unique<StringBuffer>(
          "var error = null;"
          "var p = Http.request('GET', 'https://example.com');"
          "p.catch(function(e) { error = e; });"
          "p.cancel();"),
      "");

  _runtime->drainMicrotasks();

  auto error = _runtime->global()
                   .getProperty(*_runtime, "error")
                   .getString(*_runtime)
                   .utf8(*_runtime);
  XCTAssertEqual(error, "Request cancelled");
}

- (void)testCancelCallsNetworkManagerCancel {
  _runtime->evaluateJavaScript(
      std::make_unique<StringBuffer>(
          "var p = Http.request('GET', 'https://example.com');"
          "p.catch(function() {});"
          "p.cancel();"),
      "");

  XCTAssertEqual(_mockNetwork->cancelledIds.size(), 1);
  XCTAssertEqual(_mockNetwork->cancelledIds[0], _mockNetwork->lastRequestId);
}

- (void)testCancelRemovesPendingRequest {
  _runtime->evaluateJavaScript(
      std::make_unique<StringBuffer>(
          "var p = Http.request('GET', 'https://example.com');"
          "p.catch(function() {});"
          "p.cancel();"),
      "");

  XCTAssertFalse(_httpManager->hasPendingRequests());
}

- (void)testCancelOnlyAffectsTargetedRequest {
  _runtime->evaluateJavaScript(
      std::make_unique<StringBuffer>(
          "var p1 = Http.request('GET', 'https://example.com/a');"
          "var p2 = Http.request('GET', 'https://example.com/b');"
          "p1.catch(function() {});"
          "p1.cancel();"),
      "");

  // p2 should still be pending
  XCTAssertTrue(_httpManager->hasPendingRequests());
  XCTAssertEqual(_mockNetwork->cancelledIds.size(), 1);
}

#pragma mark - Multipart/Form-Data Resource Extraction Tests

- (void)testFormDataExtractsJSIResourceFiles {
  // Create a JSIResource and set it on a body field
  auto videoData = std::vector<uint8_t>{'v', 'i', 'd'};
  auto videoResource = std::make_shared<const diamond::engine::VideoResource>(
      "test.mp4", videoData.data(), videoData.size());
  auto resource = std::make_shared<JSIResource>(42, "video", videoResource);
  auto obj = Object::createFromHostObject(*_runtime, resource);
  _runtime->global().setProperty(*_runtime, "myVideo", std::move(obj));

  _runtime->evaluateJavaScript(
      std::make_unique<StringBuffer>(
          "Http.request('POST', 'https://example.com/upload', {"
          "  contentType: 'formData',"
          "  body: { title: 'My Video', attachment: myVideo }"
          "});"),
      "");

  // Verify the files map has the resource
  XCTAssertEqual(_mockNetwork->lastFiles.size(), 1);
  auto it = _mockNetwork->lastFiles.find("attachment");
  XCTAssertTrue(it != _mockNetwork->lastFiles.end());
  XCTAssertEqual(it->second, 42u);

  // Verify fileInfoFn returns the correct data
  auto fileInfo = _mockNetwork->lastFileInfoFn(42);
  XCTAssertEqual(fileInfo.fileName, "test.mp4");
  XCTAssertEqual(fileInfo.data.size(), 3);

  // Verify fileExistsFn returns true for extracted resource
  XCTAssertTrue(_mockNetwork->lastFileExistsFn(42));
  XCTAssertFalse(_mockNetwork->lastFileExistsFn(999));
}

- (void)testFormDataWithNoResourcesHasEmptyFiles {
  _runtime->evaluateJavaScript(
      std::make_unique<StringBuffer>(
          "Http.request('POST', 'https://example.com/upload', {"
          "  contentType: 'formData',"
          "  body: { title: 'Just text', count: 5 }"
          "});"),
      "");

  XCTAssertEqual(_mockNetwork->lastFiles.size(), 0);
}

- (void)testNonFormDataContentTypeDoesNotExtractResources {
  auto videoData = std::vector<uint8_t>{'v', 'i', 'd'};
  auto videoResource = std::make_shared<const diamond::engine::VideoResource>(
      "test.mp4", videoData.data(), videoData.size());
  auto resource = std::make_shared<JSIResource>(42, "video", videoResource);
  auto obj = Object::createFromHostObject(*_runtime, resource);
  _runtime->global().setProperty(*_runtime, "myVideo", std::move(obj));

  // Without formData content type, resources should NOT be extracted
  _runtime->evaluateJavaScript(
      std::make_unique<StringBuffer>(
          "Http.request('POST', 'https://example.com/upload', {"
          "  contentType: 'json',"
          "  body: { attachment: myVideo }"
          "});"),
      "");

  XCTAssertEqual(_mockNetwork->lastFiles.size(), 0);
}

- (void)testFormDataExtractsMultipleResources {
  auto videoData = std::vector<uint8_t>{'v', 'i', 'd'};
  auto videoResource = std::make_shared<const diamond::engine::VideoResource>(
      "clip.mp4", videoData.data(), videoData.size());
  auto vidRes = std::make_shared<JSIResource>(10, "video", videoResource);
  _runtime->global().setProperty(
      *_runtime, "vid", Object::createFromHostObject(*_runtime, vidRes));

  auto soundData = std::vector<uint8_t>{'s', 'n', 'd'};
  auto soundResource = std::make_shared<const diamond::engine::SoundResource>(
      "beep.wav", soundData.data(), soundData.size());
  auto sndRes = std::make_shared<JSIResource>(20, "sound", soundResource);
  _runtime->global().setProperty(
      *_runtime, "snd", Object::createFromHostObject(*_runtime, sndRes));

  _runtime->evaluateJavaScript(
      std::make_unique<StringBuffer>(
          "Http.request('POST', 'https://example.com/upload', {"
          "  contentType: 'formData',"
          "  body: { video: vid, audio: snd, title: 'test' }"
          "});"),
      "");

  XCTAssertEqual(_mockNetwork->lastFiles.size(), 2);
  XCTAssertTrue(
      _mockNetwork->lastFiles.find("video") != _mockNetwork->lastFiles.end());
  XCTAssertTrue(
      _mockNetwork->lastFiles.find("audio") != _mockNetwork->lastFiles.end());
}

#pragma mark - Streaming (onData) Tests

- (void)testOnDataCalledForEachChunk {
  _runtime->evaluateJavaScript(
      std::make_unique<StringBuffer>(
          "var chunks = [];"
          "Http.request('GET', 'https://example.com/stream', {"
          "  onData: function(data) { chunks.push(data); }"
          "});"),
      "");

  // Send two streaming chunks then end
  _mockNetwork->fireChunk("{\"event\":\"a\"}");
  _mockNetwork->fireChunk("{\"event\":\"b\"}");
  _mockNetwork->fireEnd();

  [self _drainHttpRequests];
  _runtime->drainMicrotasks();

  auto length = _runtime->evaluateJavaScript(
      std::make_unique<StringBuffer>("chunks.length;"), "");
  XCTAssertEqual(length.asNumber(), 2);

  auto first = _runtime->evaluateJavaScript(
      std::make_unique<StringBuffer>("chunks[0].event;"), "");
  XCTAssertEqual(first.getString(*_runtime).utf8(*_runtime), "a");

  auto second = _runtime->evaluateJavaScript(
      std::make_unique<StringBuffer>("chunks[1].event;"), "");
  XCTAssertEqual(second.getString(*_runtime).utf8(*_runtime), "b");
}

- (void)testOnDataParsesJsonChunks {
  _runtime->evaluateJavaScript(
      std::make_unique<StringBuffer>(
          "var received = null;"
          "Http.request('GET', 'https://example.com/stream', {"
          "  onData: function(data) { received = data; }"
          "});"),
      "");

  _mockNetwork->fireChunk("{\"count\":42}");
  [self _drainHttpRequests];

  auto count = _runtime->evaluateJavaScript(
      std::make_unique<StringBuffer>("received.count;"), "");
  XCTAssertEqual(count.asNumber(), 42);
}

- (void)testOnDataFallsBackToStringForNonJson {
  _runtime->evaluateJavaScript(
      std::make_unique<StringBuffer>(
          "var received = null;"
          "Http.request('GET', 'https://example.com/stream', {"
          "  onData: function(data) { received = data; }"
          "});"),
      "");

  _mockNetwork->fireChunk("plain text chunk");
  [self _drainHttpRequests];

  auto received = _runtime->evaluateJavaScript(
      std::make_unique<StringBuffer>("received;"), "");
  XCTAssertTrue(received.isString());
  XCTAssertEqual(
      received.getString(*_runtime).utf8(*_runtime), "plain text chunk");
}

- (void)testStreamingPromiseResolvesAtEnd {
  _runtime->evaluateJavaScript(
      std::make_unique<StringBuffer>(
          "var resolved = false;"
          "Http.request('GET', 'https://example.com/stream', {"
          "  onData: function(data) {}"
          "}).then(function(r) { resolved = true; });"),
      "");

  _mockNetwork->fireChunk("chunk1");
  [self _drainHttpRequests];
  _runtime->drainMicrotasks();

  // Not resolved yet — stream still open
  auto resolvedAfterChunk =
      _runtime->global().getProperty(*_runtime, "resolved").getBool();
  XCTAssertFalse(resolvedAfterChunk);
  XCTAssertTrue(_httpManager->hasPendingRequests());

  // End the stream
  _mockNetwork->fireEnd();
  [self _drainHttpRequests];
  _runtime->drainMicrotasks();

  auto resolvedAtEnd =
      _runtime->global().getProperty(*_runtime, "resolved").getBool();
  XCTAssertTrue(resolvedAtEnd);
  XCTAssertFalse(_httpManager->hasPendingRequests());
}

- (void)testNoOnDataDiscardChunks {
  _runtime->evaluateJavaScript(
      std::make_unique<StringBuffer>(
          "var resolved = false;"
          "Http.request('GET', 'https://example.com/stream')"
          "  .then(function(r) { resolved = true; });"),
      "");

  // Chunks without onData should be discarded silently
  _mockNetwork->fireChunk("chunk1");
  _mockNetwork->fireChunk("chunk2");
  [self _drainHttpRequests];
  _runtime->drainMicrotasks();

  // Still pending
  XCTAssertTrue(_httpManager->hasPendingRequests());

  // Final response resolves
  _mockNetwork->fireEnd();
  [self _drainHttpRequests];
  _runtime->drainMicrotasks();

  auto resolved =
      _runtime->global().getProperty(*_runtime, "resolved").getBool();
  XCTAssertTrue(resolved);
}

- (void)testGraphqlStreamFlagPassedToNetwork {
  _runtime->evaluateJavaScript(
      std::make_unique<StringBuffer>(
          "Http.request('POST', 'https://graph.facebook.com/graphql', {"
          "  graphqlStream: true,"
          "  onData: function(data) {}"
          "});"),
      "");

  XCTAssertTrue(_mockNetwork->lastGraphqlStream);
}

@end
