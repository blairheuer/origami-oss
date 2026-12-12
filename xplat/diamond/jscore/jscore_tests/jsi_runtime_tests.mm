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

#include <map>
#include <string>
#include <vector>

#import <XCTest/XCTest.h>

#include <diamond/foundation/IBase64Provider.h>
#include <diamond/foundation/IScriptingPatchEval.h>
#include <diamond/foundation/value.h>
#include <diamond/jscore/jsi_patch.h>
#include <diamond/jscore/jsi_runtime.h>
#include <diamond/network/INetworkRequestManager.h>
#include <hermes/hermes.h>

using namespace diamond::js;
using namespace diamond::engine;
using namespace diamond::network;

#pragma mark - Utils/Mocks

class MockScriptingPatchEval : public IScriptingPatchEval {
 public:
  MockScriptingPatchEval(
      std::map<PortTag, Loop> pInputs,
      std::map<PortTag, Loop> pOutputs) {
    inputs = std::move(pInputs);
    outputs = std::move(pOutputs);
  }

  bool isDirtyAtLoopIndex(const PortTag tag, const LoopIndex loopIndex_)
      const override {
    return true; // Yes, let's say it's always dirty.
  }

  bool inputExistsWithTag(PortTag tag) const override {
    auto it = inputs.find(tag);
    return (it != inputs.end());
  }

  bool outputExistsWithTag(PortTag tag) const override {
    auto it = outputs.find(tag);
    return (it != outputs.end());
  }

  size_t outputCount(void) const override {
    return outputs.size();
  }

  PortTag outputTagAtIndex(const size_t index) const override {
    // Enumerate until the desired index.
    size_t currentIndex = 0;
    for (const auto& [tag, loop] : outputs) {
      if (currentIndex == index) {
        return tag;
      }
      ++currentIndex;
    }
    return (PortTag)0;
  }

  const TypeInfo& inputTypeInfo(PortTag tag) const override {
    static TypeInfo i;
    i = {inputs.at(tag).at(0).type(), static_cast<diamond::engine::Subtype>(0)};
    return i;
  }

  const TypeInfo& outputTypeInfo(PortTag tag) const override {
    static TypeInfo i;
    i = {
        outputs.at(tag).at(0).type(), static_cast<diamond::engine::Subtype>(0)};
    return i;
  }

  void writeLoop(const PortTag tag, Loop loop) override {
    outputs[tag] = std::move(loop);
  }

  const Loop& readLoop(PortTag tag) const override {
    return inputs.at(tag);
  }

  const Loop& readOutputLoop(const PortTag tag) const override {
    return outputs.at(tag);
  }

  Loop copyOutputLoop(const PortTag tag, const LoopCount loopCount)
      const override {
    Loop result = outputs.at(tag);
    if (result.size() != loopCount) {
      const TypeInfo& typeInfo = outputTypeInfo(tag);
      result.resize(loopCount, Value::defaultValue(typeInfo.type));
    }
    return result;
  }

  void consoleLog(const std::string& message, const LogType type) override {
    consoleMesages.emplace_back(message);
  }

  void consoleLogMessages(
      const std::vector<WireConsoleMessage>& logs) override {}

  PatchIndexPath patchIndexPathAtLoopIndex(
      const LoopIndex loopIndex_) const override {
    return diamond::engine::emptyPatchIndexPath();
  }

  const std::shared_ptr<const Resource>& getResource(
      const ID resourceID) const override {
    static const std::shared_ptr<const Resource> nullResource = nullptr;
    return nullResource;
  }

  bool ensureDataInMemoryForResourceFile(
      const std::shared_ptr<ResourceFile>& file) const override {
    return false;
  }

  Value addResource(
      const std::shared_ptr<const Resource>& resource,
      const ID identifier = IDInvalid) override {
    return {};
  }

  FrameNumber frameNumber(void) const override {
    return 1;
  }

  std::map<PortTag, Loop> inputs;

  std::map<PortTag, Loop> outputs;

  std::vector<std::string> consoleMesages;

  LoopIndex loopIndex;
};

/// Mock that captures request callbacks so tests can fire responses on demand.
class MockNetworkRequestManager : public INetworkRequestManager {
 public:
  std::map<ID, NetworkRequestCallback> callbacks;
  std::map<ID, HTTPRequestMethod> methods;
  std::map<ID, std::string> urls;
  std::vector<ID> cancelledIds;
  int nextId_ = 1;

  ID makeRequest(
      const HTTPRequestMethod method,
      const HTTPRequestContentType,
      const std::string& url,
      const Unstructured&,
      const Unstructured&,
      const NetworkRequestFiles&,
      const NetworkRequestFileInfoFn&,
      const NetworkRequestFileExistsFn&,
      const std::string&,
      const Unstructured&,
      const bool,
      const NetworkRequestCallback& callback,
      const bool) override {
    ID id = nextId_++;
    callbacks[id] = callback;
    methods[id] = method;
    urls[id] = url;
    return id;
  }

  bool cancelRequest(const ID requestID) override {
    cancelledIds.push_back(requestID);
    return true;
  }

  void setCachedResponseForRequest(const ID, const ID, const std::string&)
      override {}

  void reset(void) override {}

  void fireSuccess(ID requestId, const std::string& body) {
    auto it = callbacks.find(requestId);
    if (it != callbacks.end()) {
      it->second(
          requestId,
          reinterpret_cast<const unsigned char*>(body.data()),
          body.size(),
          std::nullopt,
          std::nullopt,
          std::nullopt,
          true);
    }
  }

  void fireError(ID requestId, const std::string& errorMsg) {
    auto it = callbacks.find(requestId);
    if (it != callbacks.end()) {
      it->second(
          requestId,
          nullptr,
          0,
          Unstructured(errorMsg),
          std::nullopt,
          std::nullopt,
          true);
    }
  }

  /// Fire a streaming chunk (isEOM=false) for NDJSON/GraphQL streaming.
  void fireChunk(ID requestId, const std::string& chunk) {
    auto it = callbacks.find(requestId);
    if (it != callbacks.end()) {
      it->second(
          requestId,
          reinterpret_cast<const unsigned char*>(chunk.data()),
          chunk.size(),
          std::nullopt,
          std::nullopt,
          std::nullopt,
          false);
    }
  }

  /// Fire end-of-message (isEOM=true) to finalize a streaming request.
  void fireEnd(ID requestId) {
    auto it = callbacks.find(requestId);
    if (it != callbacks.end()) {
      it->second(
          requestId,
          nullptr,
          0,
          std::nullopt,
          std::nullopt,
          std::nullopt,
          true);
    }
  }
};

/// Mock Base64 provider that captures callbacks so tests can fire results.
class MockBase64ProviderForRuntime : public IBase64Provider {
 public:
  std::map<ID, Base64Callback> callbacks;
  std::map<ID, std::vector<uint8_t>> encodeData;
  std::map<ID, std::string> decodeStrings;
  std::map<ID, std::string> targetTypes;
  ID nextId_ = 1;

  ID encode(const std::vector<uint8_t>& data, Base64Callback callback)
      override {
    ID id = nextId_++;
    callbacks[id] = callback;
    encodeData[id] = data;
    return id;
  }

  ID decode(
      const std::string& base64String,
      const std::string& targetType,
      Base64Callback callback) override {
    ID id = nextId_++;
    callbacks[id] = callback;
    decodeStrings[id] = base64String;
    targetTypes[id] = targetType;
    return id;
  }

  void cancelRequest(ID requestId) override {}

  void fireWithString(ID requestId, const std::string& result) {
    auto it = callbacks.find(requestId);
    if (it != callbacks.end()) {
      it->second(requestId, result, std::nullopt, nullptr, std::nullopt);
    }
  }

  void fireWithError(ID requestId, const std::string& error) {
    auto it = callbacks.find(requestId);
    if (it != callbacks.end()) {
      it->second(requestId, std::nullopt, std::nullopt, nullptr, error);
    }
  }
};

@interface JSIRuntimeTests : XCTestCase

@end

@implementation JSIRuntimeTests {
  std::unique_ptr<JSIRuntime> _runtime;
}

#pragma mark - Setup

- (void)setUp {
  _runtime = std::make_unique<JSIRuntime>();
}

- (void)tearDown {
  _runtime.reset();
}

#pragma mark - Load Tests

- (void)testLoadJSIPatch {
  const char* script = R"(
  var patch = new Patch();
  patch.loopAware = true;
  patch.inputs = [
    new PatchInput('height', types.STRING),
      new PatchInput('padding', types.NUMBER),
  ];

  patch.outputs = [
    new PatchOutput('yPos', types.NUMBER),
  ];

  patch.evaluate = function() {
    var heights = patch.inputs[0].values;
    var padding = patch.inputs[1].value;
    var positions = [];
    positions[0] = 0;
    var currentPos = 0;
    for (let i=1; i < heights.length; i++) {
      currentPos = heights[i-1] + padding + currentPos;
      console.log(currentPos);
      positions[i] = currentPos;
    }
    patch.outputs[0].values = positions;
  };
    return patch;
        )";

  std::string err;
  auto patch = _runtime->loadPatchFromScript(script, err);
  if (patch == nullptr) {
    XCTFail("Patch shouldn't be null");
    return;
  }

  XCTAssertTrue(err.empty(), "Errors in the JS Patch loading %s", err.c_str());

  XCTAssertTrue(patch->loopAware());
  XCTAssertFalse(patch->alwaysNeedsToEvaluate());
  XCTAssertEqual(patch->inputs().size(), 2);
  XCTAssertEqual(patch->outputs().size(), 1);

  auto firstInput = patch->inputs().at(0);
  XCTAssertEqual(firstInput.name(), "height");
  XCTAssertEqual(firstInput.typeInfo().type, diamond::engine::Type::STRING);
  XCTAssertEqual(firstInput.tag(), 1000);

  auto secondInput = patch->inputs().at(1);
  XCTAssertEqual(secondInput.name(), "padding");
  XCTAssertEqual(secondInput.typeInfo().type, diamond::engine::Type::FLOAT);
  XCTAssertEqual(secondInput.tag(), 1001);

  auto outputPort = patch->outputs().at(0);
  XCTAssertEqual(outputPort.name(), "yPos");
  XCTAssertEqual(outputPort.typeInfo().type, diamond::engine::Type::FLOAT);
  XCTAssertEqual(outputPort.tag(), 1002);
}

- (void)testLoadWithCompileError {
  const char* script = R"(
  var patch = new Patch();
  patch.loopAware = true;
  patch.inputs = [
    new PatchInput('height', types.STRING),
    new PatchInput('padding', types.NUMBER),
  ];

  patch.outputs = [
    new PatchOutput('yPos', types.NUMBER),
  ];

  patch.evaluate = function() {
  };
    returxn patch;
        )";

  std::string err;
  auto patch = _runtime->loadPatchFromScript(script, err);

  XCTAssertTrue(patch == nullptr);
  XCTAssertFalse(err.empty());
}

- (void)testLoadPatchWithWrongLoopAware {
  const char* script = R"(
  var patch = new Patch();
  patch.loopAware = "true";
  patch.inputs = [
    new PatchInput('height', types.STRING),
    new PatchInput('padding', types.NUMBER),
  ];

  patch.outputs = [
    new PatchOutput('yPos', types.NUMBER),
  ];

  patch.evaluate = function() {
  };
    return patch;
        )";

  std::string err;
  auto patch = _runtime->loadPatchFromScript(script, err);

  XCTAssertTrue(patch == nullptr);
  XCTAssertFalse(err.empty());
}

- (void)testLoadPatchWithWrongTypeInfos {
  const char* script = R"(
  var patch = new Patch();
  patch.loopAware = true;
  patch.inputs = [
    new PatchInput('height', 'STRING'),
    new PatchInput('padding', 'NUMBER'),
  ];

  patch.outputs = [
    new PatchOutput('yPos', types.NUMBER),
  ];

  patch.evaluate = function() {
  };
    return patch;
        )";

  std::string err;
  auto patch = _runtime->loadPatchFromScript(script, err);

  XCTAssertTrue(patch == nullptr);
  XCTAssertFalse(err.empty());
}

- (void)testLoadNotPatch {
  const char* script = R"(
  var patch = "Hello world!";
  return patch;
        )";

  std::string err;
  auto patch = _runtime->loadPatchFromScript(script, err);

  XCTAssertTrue(patch == nullptr);
  XCTAssertFalse(err.empty());
}

- (void)testLoadVariantPatchResolvesDefaultType {
  const char* script = R"(
  var patch = new Patch();
  patch.inputs = [
    new PatchInput('a', types.VARIANT),
  ];
  patch.outputs = [
    new PatchOutput('b', types.VARIANT),
  ];
  patch.variants = [types.STRING, types.NUMBER];
  return patch;
        )";

  std::string err;
  auto patch = _runtime->loadPatchFromScript(script, err);
  if (patch == nullptr) {
    XCTFail("Patch shouldn't be null");
    return;
  }

  XCTAssertTrue(err.empty(), "Errors in the JS Patch loading %s", err.c_str());
  XCTAssertTrue(patch->hasTypeVariance());
  XCTAssertEqual(patch->supportedVariants().size(), 2);
  XCTAssertEqual(patch->selectedVariant()->type, diamond::engine::Type::STRING);
  XCTAssertEqual(
      patch->inputs().at(0).typeInfo().type, diamond::engine::Type::STRING);
  XCTAssertEqual(
      patch->outputs().at(0).typeInfo().type, diamond::engine::Type::STRING);
  XCTAssertTrue(patch->inputs().at(0).isVariant());
  XCTAssertTrue(patch->outputs().at(0).isVariant());
  XCTAssertEqual(patch->warnings().size(), 0);
}

- (void)testLoadVariantPatchResolvesPreferredType {
  const char* script = R"(
  var patch = new Patch();
  patch.inputs = [
    new PatchInput('a', types.VARIANT),
  ];
  patch.outputs = [
    new PatchOutput('b', types.VARIANT),
  ];
  patch.variants = [types.STRING, types.NUMBER];
  return patch;
        )";

  std::string err;
  auto patch = _runtime->loadPatchFromScript(
      script, err, diamond::engine::TypeInfo{diamond::engine::Type::FLOAT});
  if (patch == nullptr) {
    XCTFail("Patch shouldn't be null");
    return;
  }

  XCTAssertTrue(err.empty(), "Errors in the JS Patch loading %s", err.c_str());
  XCTAssertTrue(patch->selectedVariant().has_value());
  XCTAssertEqual(patch->selectedVariant()->type, diamond::engine::Type::FLOAT);
  XCTAssertEqual(
      patch->inputs().at(0).typeInfo().type, diamond::engine::Type::FLOAT);
  XCTAssertEqual(
      patch->outputs().at(0).typeInfo().type, diamond::engine::Type::FLOAT);
}

- (void)testLoadVariantPatchFallsBackToNumberWithWarning {
  const char* script = R"(
  var patch = new Patch();
  patch.inputs = [
    new PatchInput('a', types.VARIANT),
  ];
  patch.outputs = [
    new PatchOutput('b', types.VARIANT),
  ];
  return patch;
        )";

  std::string err;
  auto patch = _runtime->loadPatchFromScript(script, err);
  if (patch == nullptr) {
    XCTFail("Patch shouldn't be null");
    return;
  }

  XCTAssertTrue(err.empty(), "Errors in the JS Patch loading %s", err.c_str());
  XCTAssertFalse(patch->hasTypeVariance());
  XCTAssertTrue(patch->selectedVariant().has_value());
  XCTAssertEqual(patch->selectedVariant()->type, diamond::engine::Type::FLOAT);
  XCTAssertEqual(patch->supportedVariants().size(), 1);
  XCTAssertEqual(patch->warnings().size(), 1);
  XCTAssertEqual(
      patch->inputs().at(0).typeInfo().type, diamond::engine::Type::FLOAT);
}

- (void)testLoadVariantPatchSupportsVariantsNamespaceGroups {
  const char* script = R"(
  var patch = new Patch();
  patch.inputs = [
    new PatchInput('a', types.VARIANT),
  ];
  patch.outputs = [
    new PatchOutput('b', types.VARIANT),
  ];
  patch.variants = variants.PLUSABLE;
  return patch;
        )";

  std::string err;
  auto patch = _runtime->loadPatchFromScript(script, err);
  if (patch == nullptr) {
    XCTFail("Patch shouldn't be null");
    return;
  }

  XCTAssertTrue(err.empty(), "Errors in the JS Patch loading %s", err.c_str());
  XCTAssertTrue(patch->hasTypeVariance());
  XCTAssertGreaterThan(patch->supportedVariants().size(), 1);
}

- (void)testEvalVariantPatchExposesVariantsHelpers {
  const char* script = R"(
  var patch = new Patch();
  patch.inputs = [
    new PatchInput('a', types.VARIANT),
  ];
  patch.outputs = [
    new PatchOutput('result', types.NUMBER),
  ];
  patch.variants = [types.POSITION, types.STRING];
  patch.evaluate = function() {
    patch.outputs[0].value = (variants.isVec2(patch.type) && patch.type[0] === types.POSITION[0]) ? 1 : 0;
  };
  return patch;
        )";

  std::string err;
  auto patch = _runtime->loadPatchFromScript(script, err);
  if (patch == nullptr) {
    XCTFail("Patch shouldn't be null");
    return;
  }

  const std::map<PortTag, Loop> inputs = {
      {1000, {Value(FloatVec2{1.0, 2.0})}},
  };
  const std::map<PortTag, Loop> outputs = {
      {1001, {Value(0.0)}},
  };

  MockScriptingPatchEval ctx(inputs, outputs);
  std::set<std::pair<PortTag, LoopIndex>> pulseEndTags;
  _runtime->evaluate(patch, &ctx, 1, 1, &pulseEndTags);

  XCTAssertEqual(Float(ctx.outputs.at(1001).at(0)), 1.0);
}

- (void)testEvalVariantPatchExposesResolvedPatchType {
  const char* script = R"(
  var patch = new Patch();
  patch.inputs = [
    new PatchInput('a', types.VARIANT),
  ];
  patch.outputs = [
    new PatchOutput('result', types.NUMBER),
  ];
  patch.variants = [types.NUMBER, types.STRING];
  patch.evaluate = function() {
    patch.outputs[0].value = (patch.type == types.STRING) ? 1 : 0;
  };
  return patch;
        )";

  std::string err;
  auto patch = _runtime->loadPatchFromScript(
      script, err, diamond::engine::TypeInfo{diamond::engine::Type::STRING});
  if (patch == nullptr) {
    XCTFail("Patch shouldn't be null");
    return;
  }

  const std::map<PortTag, Loop> inputs = {
      {1000, {Value("hello")}},
  };
  const std::map<PortTag, Loop> outputs = {
      {1001, {Value(0.0)}},
  };

  MockScriptingPatchEval ctx(inputs, outputs);
  std::set<std::pair<PortTag, LoopIndex>> pulseEndTags;
  _runtime->evaluate(patch, &ctx, 1, 1, &pulseEndTags);

  XCTAssertEqual(Float(ctx.outputs.at(1001).at(0)), 1.0);
}

#pragma mark - Eval Tests

- (void)testEvalMathExpression {
  const char* script = R"(
  import {Patch, PatchInput, PatchOutput} from 'core'; import types from 'types'; import _expressionEval from 'expression-eval'; var patch = new Patch();
   patch.loopAware = true; patch.inputs = [new PatchInput("a", [0,0]),new PatchInput("b", [0,0])]; patch.outputs = [new PatchOutput("c", [0,0])]; patch.evaluate = function() { _expressionEval(patch, function(inputValues, outputValues, loopIndex) {outputValues[0][loopIndex] = inputValues[0] + inputValues[1];}); }; export default patch;
  )";

  std::string err;
  auto patch = _runtime->loadPatchFromScript(script, err);
  if (patch == nullptr) {
    XCTFail("Patch shouldn't be null");
    return;
  }
  XCTAssertTrue(err.empty(), "Errors in the JS Patch loading %s", err.c_str());

  const std::map<PortTag, Loop> inputs = {
      {1000, {Value(10.)}},
      {1001, {Value(7.)}},
  };

  const std::map<PortTag, Loop> outputs = {
      {1002, {Value(0.)}},
  };

  const std::map<PortTag, Loop> expectation = {
      {1002, {Value(17.)}},
  };

  auto ctx = MockScriptingPatchEval(inputs, outputs);
  std::set<std::pair<PortTag, LoopIndex>> pulseEndTags;

  _runtime->evaluate(patch, &ctx, 1, 1, &(pulseEndTags));

  XCTAssertEqual(ctx.outputs, expectation);
}

- (void)testEvalMultipleOutputs {
  const char* script = R"(
  var patch = new Patch();
  patch.inputs = [
    new PatchInput("Haystack", types.STRING, ""),
    new PatchInput("Needle", types.STRING, "")
  ];

  patch.outputs = [
    new PatchOutput("Found", types.BOOLEAN, true),
    new PatchOutput("Start Index", types.INTEGER, 0)
  ];

  patch.evaluate = function() {
    patch.outputs[0].value = patch.inputs[0].value.includes(patch.inputs[1].value);
    patch.outputs[1].value = patch.inputs[0].value.indexOf(patch.inputs[1].value);
  }

  return patch;
  )";

  std::string err;
  auto patch = _runtime->loadPatchFromScript(script, err);
  if (patch == nullptr) {
    XCTFail("Patch shouldn't be null");
    return;
  }
  XCTAssertTrue(err.empty(), "Errors in the JS Patch loading %s", err.c_str());

  const std::map<PortTag, Loop> inputs = {
      {1000, {Value("The quick brown fox jumps over the lazy dog")}},
      {1001, {Value("fox")}},
  };

  const std::map<PortTag, Loop> outputs = {
      {1002, {Value(false)}},
      {1003, {Value(Integer(0))}},
  };

  const std::map<PortTag, Loop> expectation = {
      {1002, {Value(true)}},
      {1003, {Value(Integer(16))}},
  };

  auto ctx = MockScriptingPatchEval(inputs, outputs);
  std::set<std::pair<PortTag, LoopIndex>> pulseEndTags;

  _runtime->evaluate(patch, &ctx, 1, 1, &(pulseEndTags));

  XCTAssertEqual(ctx.outputs, expectation);
}

- (void)testNeedsEvaluate {
  const char* script = R"(
  var patch = new Patch();
  patch.inputs = [
    new PatchInput("Email", types.STRING, ""),
  ];

  patch.outputs = [
    new PatchOutput("Valid", types.BOOLEAN, false),
  ];

  function validate(email) {
    if (email.indexOf("@") <= 0) return false;
    var secondpart = email.substring(email.indexOf("@")+1);
    if (secondpart.indexOf(".") <= 0) return false;
    if (secondpart.length < secondpart.indexOf(".") + 2) return false;
    return true;
  }

  patch.evaluate = function() {
    patch.outputs[0].value = validate(patch.inputs[0].value);
    console.log('evaluate');
  }

  patch.needsEvaluate = function() {
    return (patch.inputs[0].value != "janedoe");
  }

  return patch;
  )";

  std::string err;
  auto patch = _runtime->loadPatchFromScript(script, err);
  if (patch == nullptr) {
    XCTFail("Patch shouldn't be null");
    return;
  }
  XCTAssertTrue(err.empty(), "Errors in the JS Patch loading %s", err.c_str());

  XCTAssertTrue(patch->alwaysNeedsToEvaluate());

  const std::map<PortTag, Loop> inputs = {
      {1000, {Value("janedoe")}},
  };

  const std::map<PortTag, Loop> outputs = {
      {1001, {Value(false)}},
  };

  const std::map<PortTag, Loop> expectation = {
      {1001, {Value(false)}},
  };

  auto ctx = MockScriptingPatchEval(inputs, outputs);
  std::set<std::pair<PortTag, LoopIndex>> pulseEndTags;

  _runtime->evaluate(patch, &ctx, 1, 1, &(pulseEndTags));

  XCTAssertTrue(
      ctx.consoleMesages.empty(),
      "We should have 0 console messages because custom needs to evaluate prevented the evaluation of that script.");
  XCTAssertEqual(ctx.outputs, expectation);

  // Set a new input and try to evaluate again.
  ctx.inputs = {
      {1000, {Value("janedoe@example/com")}},
  };

  // Expectation should be the same, but now we actually evaluated the script so
  // we should have 1 message.
  _runtime->evaluate(patch, &ctx, 1, 1, &(pulseEndTags));
  XCTAssertEqual(ctx.outputs, expectation);
  XCTAssertEqual(ctx.consoleMesages.size(), 1);
}

- (void)testEvalLooped_LoopAwareFalse {
  const char* script = R"(
  var patch = new Patch();
  patch.loopAware = false;
  patch.inputs = [];

  patch.outputs = [
    new PatchOutput("Looped", types.INTEGER, 0)
  ];

  var counter = 0;

  patch.evaluate = function() {
    patch.outputs[0].value = ++counter;
  }

  return patch;
  )";

  std::string err;
  auto patch = _runtime->loadPatchFromScript(script, err);
  if (patch == nullptr) {
    XCTFail("Patch shouldn't be null");
    return;
  }
  XCTAssertTrue(err.empty(), "Errors in the JS Patch loading %s", err.c_str());

  const std::map<PortTag, Loop> inputs = {};

  const std::map<PortTag, Loop> outputs = {
      {1000, {Value(Integer(0))}},
  };

  // Not loop aware, so run once per loop.
  const std::map<PortTag, Loop> expectation = {
      {1000, {Value(Integer(1)), Value(Integer(2)), Value(Integer(3))}},
  };

  auto ctx = MockScriptingPatchEval(inputs, outputs);
  std::set<std::pair<PortTag, LoopIndex>> pulseEndTags;

  _runtime->evaluate(
      patch,
      &ctx,
      3, // Looped 3x
      1,
      &(pulseEndTags));

  XCTAssertEqual(ctx.outputs, expectation);
}

- (void)testEvalLooped_LoopAwareTrue {
  const char* script = R"(
  var patch = new Patch();
  patch.loopAware = true;
  patch.inputs = [];

  patch.outputs = [
    new PatchOutput("Looped", types.INTEGER, 0)
  ];

  var counter = 0;

  patch.evaluate = function() {
    patch.outputs[0].value = ++counter;
  }

  return patch;
  )";

  std::string err;
  auto patch = _runtime->loadPatchFromScript(script, err);
  if (patch == nullptr) {
    XCTFail("Patch shouldn't be null");
    return;
  }
  XCTAssertTrue(err.empty(), "Errors in the JS Patch loading %s", err.c_str());

  const std::map<PortTag, Loop> inputs = {};

  const std::map<PortTag, Loop> outputs = {
      {1000, {Value(Integer(0))}},
  };

  // Loop aware, so only run once.
  const std::map<PortTag, Loop> expectation = {
      {1000, {Value(Integer(1))}},
  };

  auto ctx = MockScriptingPatchEval(inputs, outputs);
  std::set<std::pair<PortTag, LoopIndex>> pulseEndTags;

  _runtime->evaluate(
      patch,
      &ctx,
      3, // Looped 3x
      1,
      &(pulseEndTags));

  XCTAssertEqual(ctx.outputs, expectation);
}

#pragma mark - Timer Integration Tests

- (void)testHasPendingTimersInitiallyFalse {
  XCTAssertFalse(_runtime->hasPendingTimers());
}

- (void)testHasPendingTimersAfterSetTimeout {
  const char* script = R"(
  var patch = new Patch();
  patch.inputs = [];
  patch.outputs = [
    new PatchOutput("Result", types.INTEGER, 0)
  ];

  patch.evaluate = function() {
    setTimeout(function(){ patch.outputs[0].value = 42; }, 100);
  }

  return patch;
  )";

  std::string err;
  auto patch = _runtime->loadPatchFromScript(script, err);
  XCTAssertNotEqual(patch, nullptr);
  XCTAssertTrue(err.empty());

  const std::map<PortTag, Loop> inputs = {};
  const std::map<PortTag, Loop> outputs = {{1000, {Value(Integer(0))}}};
  auto ctx = MockScriptingPatchEval(inputs, outputs);
  std::set<std::pair<PortTag, LoopIndex>> pulseEndTags;

  // Before evaluate, no pending timers
  XCTAssertFalse(_runtime->hasPendingTimers());

  // After evaluate (which schedules setTimeout), should have pending timers
  _runtime->evaluate(patch, &ctx, 1, 1, &pulseEndTags);
  XCTAssertTrue(_runtime->hasPendingTimers());
}

- (void)testTickTimersFiresCallback {
  const char* script = R"(
  var patch = new Patch();
  patch.inputs = [];
  patch.outputs = [
    new PatchOutput("Result", types.INTEGER, 0)
  ];

  patch.evaluate = function() {
    setTimeout(function(){ patch.outputs[0].value = 42; }, 50);
  }

  return patch;
  )";

  std::string err;
  auto patch = _runtime->loadPatchFromScript(script, err);
  XCTAssertNotEqual(patch, nullptr);

  const std::map<PortTag, Loop> inputs = {};
  const std::map<PortTag, Loop> outputs = {{1000, {Value(Integer(0))}}};
  auto ctx = MockScriptingPatchEval(inputs, outputs);
  std::set<std::pair<PortTag, LoopIndex>> pulseEndTags;

  // Evaluate schedules the timer
  _runtime->evaluate(patch, &ctx, 1, 1, &pulseEndTags);

  // Output should still be 0 (timer hasn't fired yet)
  XCTAssertEqual(ctx.outputs.at(1000).at(0), Value(0));

  // Tick with less than delay
  _runtime->tickTimers(&ctx, &pulseEndTags, 1, 0.030);
  XCTAssertEqual(ctx.outputs.at(1000).at(0), Value(0));

  // Tick with enough time to fire
  _runtime->tickTimers(&ctx, &pulseEndTags, 1, 0.030);
  XCTAssertEqual(ctx.outputs.at(1000).at(0), Value(42));

  // Timer should be removed after firing
  XCTAssertFalse(_runtime->hasPendingTimers());
}

- (void)testTickTimersDoesNotRerunEvaluate {
  // This test verifies that tickTimers ONLY advances timers, it does NOT
  // re-run the patch's evaluate function (which would schedule new timers).
  const char* script = R"(
  var patch = new Patch();
  patch.inputs = [];
  patch.outputs = [
    new PatchOutput("EvalCount", types.INTEGER, 0),
    new PatchOutput("TimerFired", types.BOOLEAN, false)
  ];

  var evalCount = 0;

  patch.evaluate = function() {
    evalCount++;
    patch.outputs[0].value = evalCount;
    setTimeout(function(){ patch.outputs[1].value = true; }, 50);
  }

  return patch;
  )";

  std::string err;
  auto patch = _runtime->loadPatchFromScript(script, err);
  XCTAssertNotEqual(patch, nullptr);

  const std::map<PortTag, Loop> inputs = {};
  const std::map<PortTag, Loop> outputs = {
      {1000, {Value(Integer(0))}},
      {1001, {Value(false)}},
  };
  auto ctx = MockScriptingPatchEval(inputs, outputs);
  std::set<std::pair<PortTag, LoopIndex>> pulseEndTags;

  // First evaluate - evalCount becomes 1, one timer scheduled
  _runtime->evaluate(patch, &ctx, 1, 1, &pulseEndTags);
  XCTAssertEqual(ctx.outputs.at(1000).at(0), Value(1));
  XCTAssertTrue(_runtime->hasPendingTimers());

  // Multiple tickTimers calls should NOT increment evalCount
  _runtime->tickTimers(&ctx, &pulseEndTags, 1, 0.020);
  _runtime->tickTimers(&ctx, &pulseEndTags, 1, 0.020);
  _runtime->tickTimers(&ctx, &pulseEndTags, 1, 0.020); // This fires the timer

  // evalCount should still be 1 (tickTimers doesn't re-run evaluate)
  XCTAssertEqual(ctx.outputs.at(1000).at(0), Value(1));
  // But timer callback should have fired
  XCTAssertEqual(ctx.outputs.at(1001).at(0), Value(true));
  // No more pending timers
  XCTAssertFalse(_runtime->hasPendingTimers());
}

- (void)testSetIntervalFiresRepeatedlyWithTickTimers {
  const char* script = R"(
  var patch = new Patch();
  patch.inputs = [];
  patch.outputs = [
    new PatchOutput("Count", types.INTEGER, 0)
  ];

  var count = 0;

  patch.evaluate = function() {
    setInterval(function(){ count++; patch.outputs[0].value = count; }, 30);
  }

  return patch;
  )";

  std::string err;
  auto patch = _runtime->loadPatchFromScript(script, err);
  XCTAssertNotEqual(patch, nullptr);

  const std::map<PortTag, Loop> inputs = {};
  const std::map<PortTag, Loop> outputs = {{1000, {Value(Integer(0))}}};
  auto ctx = MockScriptingPatchEval(inputs, outputs);
  std::set<std::pair<PortTag, LoopIndex>> pulseEndTags;

  // Evaluate schedules the interval
  _runtime->evaluate(patch, &ctx, 1, 1, &pulseEndTags);
  XCTAssertEqual(ctx.outputs.at(1000).at(0), Value(0));

  // First tick - fires once
  _runtime->tickTimers(&ctx, &pulseEndTags, 1, 0.040);
  XCTAssertEqual(ctx.outputs.at(1000).at(0), Value(1));
  XCTAssertTrue(_runtime->hasPendingTimers()); // Interval stays pending

  // Second tick - fires again
  _runtime->tickTimers(&ctx, &pulseEndTags, 1, 0.040);
  XCTAssertEqual(ctx.outputs.at(1000).at(0), Value(2));
  XCTAssertTrue(_runtime->hasPendingTimers());

  // Third tick - fires again
  _runtime->tickTimers(&ctx, &pulseEndTags, 1, 0.040);
  XCTAssertEqual(ctx.outputs.at(1000).at(0), Value(3));
  XCTAssertTrue(_runtime->hasPendingTimers());
}

- (void)testTimerCallbackCanWriteToOutput {
  const char* script = R"(
  var patch = new Patch();
  patch.inputs = [];
  patch.outputs = [
    new PatchOutput("Message", types.STRING, "")
  ];

  patch.evaluate = function() {
    setTimeout(function(){
      patch.outputs[0].value = "Hello from timer!";
    }, 10);
  }

  return patch;
  )";

  std::string err;
  auto patch = _runtime->loadPatchFromScript(script, err);
  XCTAssertNotEqual(patch, nullptr);

  const std::map<PortTag, Loop> inputs = {};
  const std::map<PortTag, Loop> outputs = {{1000, {Value("")}}};
  auto ctx = MockScriptingPatchEval(inputs, outputs);
  std::set<std::pair<PortTag, LoopIndex>> pulseEndTags;

  _runtime->evaluate(patch, &ctx, 1, 1, &pulseEndTags);
  _runtime->tickTimers(&ctx, &pulseEndTags, 1, 0.020);

  XCTAssertEqual(std::string(ctx.outputs.at(1000).at(0)), "Hello from timer!");
}

- (void)testSetIntervalClearsItselfAfterConditionMet {
  const char* script = R"(
  var patch = new Patch();
  patch.inputs = [];
  patch.outputs = [
    new PatchOutput("Count", types.INTEGER, 0)
  ];

  var count = 0;
  var intervalId = null;

  patch.evaluate = function() {
    intervalId = setInterval(function(){
      count++;
      patch.outputs[0].value = count;
      if (count >= 3) {
        clearInterval(intervalId);
      }
    }, 30);
  }

  return patch;
  )";

  std::string err;
  auto patch = _runtime->loadPatchFromScript(script, err);
  XCTAssertNotEqual(patch, nullptr);

  const std::map<PortTag, Loop> inputs = {};
  const std::map<PortTag, Loop> outputs = {{1000, {Value(Integer(0))}}};
  auto ctx = MockScriptingPatchEval(inputs, outputs);
  std::set<std::pair<PortTag, LoopIndex>> pulseEndTags;

  // Evaluate schedules the interval
  _runtime->evaluate(patch, &ctx, 1, 1, &pulseEndTags);
  XCTAssertTrue(_runtime->hasPendingTimers());

  // Fire 3 times - interval clears itself on 3rd fire
  _runtime->tickTimers(&ctx, &pulseEndTags, 1, 0.040);
  XCTAssertEqual(ctx.outputs.at(1000).at(0), Value(1)); // Value increased to 1

  _runtime->tickTimers(&ctx, &pulseEndTags, 1, 0.040);
  XCTAssertEqual(ctx.outputs.at(1000).at(0), Value(2)); // Value increased to 2

  _runtime->tickTimers(&ctx, &pulseEndTags, 1, 0.040);
  XCTAssertEqual(ctx.outputs.at(1000).at(0), Value(3)); // Value increased to 3

  XCTAssertFalse(_runtime->hasPendingTimers()); // Cleared itself

  // Tick more - count should NOT increase
  _runtime->tickTimers(&ctx, &pulseEndTags, 1, 0.040);
  _runtime->tickTimers(&ctx, &pulseEndTags, 1, 0.040);

  XCTAssertEqual(ctx.outputs.at(1000).at(0), Value(3)); // Still 3
}

#pragma mark - setImmediate Integration Tests

- (void)testHasPendingTimersAfterSetImmediate {
  const char* script = R"(
  var patch = new Patch();
  patch.inputs = [];
  patch.outputs = [
    new PatchOutput("Result", types.INTEGER, 0)
  ];

  patch.evaluate = function() {
    setImmediate(function(){ patch.outputs[0].value = 42; });
  }

  return patch;
  )";

  std::string err;
  auto patch = _runtime->loadPatchFromScript(script, err);
  XCTAssertNotEqual(patch, nullptr);
  XCTAssertTrue(err.empty());

  const std::map<PortTag, Loop> inputs = {};
  const std::map<PortTag, Loop> outputs = {{1000, {Value(Integer(0))}}};
  auto ctx = MockScriptingPatchEval(inputs, outputs);
  std::set<std::pair<PortTag, LoopIndex>> pulseEndTags;

  XCTAssertFalse(_runtime->hasPendingTimers());

  _runtime->evaluate(patch, &ctx, 1, 1, &pulseEndTags);
  XCTAssertTrue(_runtime->hasPendingTimers());
}

- (void)testTickTimersFiresSetImmediateCallback {
  const char* script = R"(
  var patch = new Patch();
  patch.inputs = [];
  patch.outputs = [
    new PatchOutput("Result", types.INTEGER, 0)
  ];

  patch.evaluate = function() {
    setImmediate(function(){ patch.outputs[0].value = 99; });
  }

  return patch;
  )";

  std::string err;
  auto patch = _runtime->loadPatchFromScript(script, err);
  XCTAssertNotEqual(patch, nullptr);

  const std::map<PortTag, Loop> inputs = {};
  const std::map<PortTag, Loop> outputs = {{1000, {Value(Integer(0))}}};
  auto ctx = MockScriptingPatchEval(inputs, outputs);
  std::set<std::pair<PortTag, LoopIndex>> pulseEndTags;

  _runtime->evaluate(patch, &ctx, 1, 1, &pulseEndTags);
  XCTAssertEqual(ctx.outputs.at(1000).at(0), Value(0));

  // setImmediate should fire on the very first tick
  _runtime->tickTimers(&ctx, &pulseEndTags, 1, 0.001);
  XCTAssertEqual(ctx.outputs.at(1000).at(0), Value(99));

  XCTAssertFalse(_runtime->hasPendingTimers());
}

- (void)testSetImmediateDoesNotRerunEvaluate {
  const char* script = R"(
  var patch = new Patch();
  patch.inputs = [];
  patch.outputs = [
    new PatchOutput("EvalCount", types.INTEGER, 0),
    new PatchOutput("ImmediateFired", types.BOOLEAN, false)
  ];

  var evalCount = 0;

  patch.evaluate = function() {
    evalCount++;
    patch.outputs[0].value = evalCount;
    setImmediate(function(){ patch.outputs[1].value = true; });
  }

  return patch;
  )";

  std::string err;
  auto patch = _runtime->loadPatchFromScript(script, err);
  XCTAssertNotEqual(patch, nullptr);

  const std::map<PortTag, Loop> inputs = {};
  const std::map<PortTag, Loop> outputs = {
      {1000, {Value(Integer(0))}},
      {1001, {Value(false)}},
  };
  auto ctx = MockScriptingPatchEval(inputs, outputs);
  std::set<std::pair<PortTag, LoopIndex>> pulseEndTags;

  _runtime->evaluate(patch, &ctx, 1, 1, &pulseEndTags);
  XCTAssertEqual(ctx.outputs.at(1000).at(0), Value(1));

  // tickTimers should fire the immediate callback without re-running evaluate
  _runtime->tickTimers(&ctx, &pulseEndTags, 1, 0.001);

  XCTAssertEqual(ctx.outputs.at(1000).at(0), Value(1)); // Still 1
  XCTAssertEqual(ctx.outputs.at(1001).at(0), Value(true));
  XCTAssertFalse(_runtime->hasPendingTimers());
}

- (void)testClearImmediatePreventsCallback {
  const char* script = R"(
  var patch = new Patch();
  patch.inputs = [];
  patch.outputs = [
    new PatchOutput("Result", types.INTEGER, 0)
  ];

  patch.evaluate = function() {
    var id = setImmediate(function(){ patch.outputs[0].value = 42; });
    clearImmediate(id);
  }

  return patch;
  )";

  std::string err;
  auto patch = _runtime->loadPatchFromScript(script, err);
  XCTAssertNotEqual(patch, nullptr);

  const std::map<PortTag, Loop> inputs = {};
  const std::map<PortTag, Loop> outputs = {{1000, {Value(Integer(0))}}};
  auto ctx = MockScriptingPatchEval(inputs, outputs);
  std::set<std::pair<PortTag, LoopIndex>> pulseEndTags;

  _runtime->evaluate(patch, &ctx, 1, 1, &pulseEndTags);

  // The immediate was cleared synchronously, so no pending timers
  XCTAssertFalse(_runtime->hasPendingTimers());

  _runtime->tickTimers(&ctx, &pulseEndTags, 1, 0.001);
  XCTAssertEqual(ctx.outputs.at(1000).at(0), Value(0)); // Never fired
}

- (void)testSetImmediateWithExtraArgs {
  const char* script = R"(
  var patch = new Patch();
  patch.inputs = [];
  patch.outputs = [
    new PatchOutput("Sum", types.INTEGER, 0)
  ];

  patch.evaluate = function() {
    setImmediate(function(a, b){ patch.outputs[0].value = a + b; }, 10, 20);
  }

  return patch;
  )";

  std::string err;
  auto patch = _runtime->loadPatchFromScript(script, err);
  XCTAssertNotEqual(patch, nullptr);

  const std::map<PortTag, Loop> inputs = {};
  const std::map<PortTag, Loop> outputs = {{1000, {Value(Integer(0))}}};
  auto ctx = MockScriptingPatchEval(inputs, outputs);
  std::set<std::pair<PortTag, LoopIndex>> pulseEndTags;

  _runtime->evaluate(patch, &ctx, 1, 1, &pulseEndTags);
  _runtime->tickTimers(&ctx, &pulseEndTags, 1, 0.001);

  XCTAssertEqual(ctx.outputs.at(1000).at(0), Value(30));
}

#pragma mark - Async/Await & Promise Tests

- (void)testAsyncAwaitExecutionOrder {
  // Verifies that microtask draining works: the continuation after
  // `await Promise.resolve()` must run before evaluate returns.
  // Expected console order: A, C, B
  const char* script = R"(
  var patch = new Patch();
  patch.inputs = [];
  patch.outputs = [];

  patch.evaluate = function() {
    (async function () {
      console.log("A");
      await Promise.resolve();
      console.log("B");
    })();
    console.log("C");
  }

  return patch;
  )";

  std::string err;
  auto patch = _runtime->loadPatchFromScript(script, err);
  XCTAssertNotEqual(patch, nullptr);
  XCTAssertTrue(err.empty());

  const std::map<PortTag, Loop> inputs = {};
  const std::map<PortTag, Loop> outputs = {};
  auto ctx = MockScriptingPatchEval(inputs, outputs);
  std::set<std::pair<PortTag, LoopIndex>> pulseEndTags;

  _runtime->evaluate(patch, &ctx, 1, 1, &pulseEndTags);

  // A is logged synchronously when the async IIFE starts,
  // C is logged synchronously after the IIFE suspends at await,
  // B is logged when drainMicrotasks processes the Promise continuation.
  XCTAssertEqual(ctx.consoleMesages.size(), 3);
  XCTAssertEqual(ctx.consoleMesages[0], "A");
  XCTAssertEqual(ctx.consoleMesages[1], "C");
  XCTAssertEqual(ctx.consoleMesages[2], "B");
}

- (void)testAsyncAwaitPromiseRejectCatch {
  // Verifies that rejected Promises are properly caught with try/catch
  // inside async functions after microtask draining.
  const char* script = R"(
  var patch = new Patch();
  patch.inputs = [];
  patch.outputs = [];

  patch.evaluate = function() {
    (async function () {
      try {
        await Promise.reject(new Error("boom"));
      } catch (e) {
        console.log("caught " + e.message);
      }
    })();
  }

  return patch;
  )";

  std::string err;
  auto patch = _runtime->loadPatchFromScript(script, err);
  XCTAssertNotEqual(patch, nullptr);
  XCTAssertTrue(err.empty());

  const std::map<PortTag, Loop> inputs = {};
  const std::map<PortTag, Loop> outputs = {};
  auto ctx = MockScriptingPatchEval(inputs, outputs);
  std::set<std::pair<PortTag, LoopIndex>> pulseEndTags;

  _runtime->evaluate(patch, &ctx, 1, 1, &pulseEndTags);

  XCTAssertEqual(ctx.consoleMesages.size(), 1);
  XCTAssertEqual(ctx.consoleMesages[0], "caught boom");
}

- (void)testNestedPromiseThenDrainsAllLayers {
  // Catches hosts that only drain "one layer" of promise jobs.
  // The nested Promise.resolve().then() inside the first .then() must
  // also be drained before evaluate returns.
  // setTimeout fires later during tickTimers.
  // Expected order: start, p1, p2, end
  const char* script = R"(
  var patch = new Patch();
  patch.inputs = [];
  patch.outputs = [];

  patch.evaluate = function() {
    console.log("start");
    Promise.resolve().then(function() {
      console.log("p1");
      Promise.resolve().then(function() { console.log("p2"); });
    });
    setTimeout(function() { console.log("end"); }, 0);
  }

  return patch;
  )";

  std::string err;
  auto patch = _runtime->loadPatchFromScript(script, err);
  XCTAssertNotEqual(patch, nullptr);
  XCTAssertTrue(err.empty());

  const std::map<PortTag, Loop> inputs = {};
  const std::map<PortTag, Loop> outputs = {};
  auto ctx = MockScriptingPatchEval(inputs, outputs);
  std::set<std::pair<PortTag, LoopIndex>> pulseEndTags;

  // evaluate drains microtasks: start, p1, p2
  _runtime->evaluate(patch, &ctx, 1, 1, &pulseEndTags);
  XCTAssertEqual(ctx.consoleMesages.size(), 3);
  XCTAssertEqual(ctx.consoleMesages[0], "start");
  XCTAssertEqual(ctx.consoleMesages[1], "p1");
  XCTAssertEqual(ctx.consoleMesages[2], "p2");

  // tickTimers fires the setTimeout macrotask: end
  _runtime->tickTimers(&ctx, &pulseEndTags, 1, 0.001);
  XCTAssertEqual(ctx.consoleMesages.size(), 4);
  XCTAssertEqual(ctx.consoleMesages[3], "end");
}

- (void)testMicrotasksRunBeforeMacrotasks {
  // Microtasks (Promise.then) must run before macrotasks (setTimeout).
  // If you get sync, timeout, promise1... then Promise jobs are being
  // scheduled as macrotasks or drained too late.
  // Expected: sync, promise1, promise2, timeout
  const char* script = R"(
  var patch = new Patch();
  patch.inputs = [];
  patch.outputs = [];

  patch.evaluate = function() {
    console.log("sync");
    setTimeout(function() { console.log("timeout"); }, 0);
    Promise.resolve()
      .then(function() { console.log("promise1"); })
      .then(function() { console.log("promise2"); });
  }

  return patch;
  )";

  std::string err;
  auto patch = _runtime->loadPatchFromScript(script, err);
  XCTAssertNotEqual(patch, nullptr);
  XCTAssertTrue(err.empty());

  const std::map<PortTag, Loop> inputs = {};
  const std::map<PortTag, Loop> outputs = {};
  auto ctx = MockScriptingPatchEval(inputs, outputs);
  std::set<std::pair<PortTag, LoopIndex>> pulseEndTags;

  // evaluate drains microtasks: sync, promise1, promise2
  _runtime->evaluate(patch, &ctx, 1, 1, &pulseEndTags);
  XCTAssertEqual(ctx.consoleMesages.size(), 3);
  XCTAssertEqual(ctx.consoleMesages[0], "sync");
  XCTAssertEqual(ctx.consoleMesages[1], "promise1");
  XCTAssertEqual(ctx.consoleMesages[2], "promise2");

  // tickTimers fires the setTimeout: timeout
  _runtime->tickTimers(&ctx, &pulseEndTags, 1, 0.001);
  XCTAssertEqual(ctx.consoleMesages.size(), 4);
  XCTAssertEqual(ctx.consoleMesages[3], "timeout");
}

- (void)testStressChainedPromiseThenDrains {
  // Stress test: 10,000 chained .then() calls must all drain in one
  // drainMicrotasks pass. Catches "drain-one-job-only" implementations.
  const char* script = R"(
  var patch = new Patch();
  patch.inputs = [];
  patch.outputs = [
    new PatchOutput("Result", types.INTEGER, 0)
  ];

  patch.evaluate = function() {
    var p = Promise.resolve(0);
    for (var i = 0; i < 10000; i++) {
      p = p.then(function(x) { return x + 1; });
    }
    p.then(function(x) {
      console.log("done " + x);
      patch.outputs[0].value = x;
    });
  }

  return patch;
  )";

  std::string err;
  auto patch = _runtime->loadPatchFromScript(script, err);
  XCTAssertNotEqual(patch, nullptr);
  XCTAssertTrue(err.empty());

  const std::map<PortTag, Loop> inputs = {};
  const std::map<PortTag, Loop> outputs = {{1000, {Value(Integer(0))}}};
  auto ctx = MockScriptingPatchEval(inputs, outputs);
  std::set<std::pair<PortTag, LoopIndex>> pulseEndTags;

  _runtime->evaluate(patch, &ctx, 1, 1, &pulseEndTags);

  XCTAssertEqual(ctx.consoleMesages.size(), 1);
  XCTAssertEqual(ctx.consoleMesages[0], "done 10000");
  XCTAssertEqual(ctx.outputs.at(1000).at(0), Value(Integer(10000)));
}

#pragma mark - HTTP Integration Tests

- (void)testHttpRequestResolvesAndWritesToOutput {
  const char* script = R"(
  var patch = new Patch();
  patch.inputs = [];
  patch.outputs = [
    new PatchOutput("Result", types.STRING, "")
  ];

  patch.evaluate = function() {
    Http.request("GET", "https://example.com/api").then(function(response) {
      patch.outputs[0].value = response.text();
    });
  }

  return patch;
  )";

  std::string err;
  auto patch = _runtime->loadPatchFromScript(script, err);

  // Set mock AFTER loadPatchFromScript so httpManager_ exists
  auto mockNetwork = std::make_shared<MockNetworkRequestManager>();
  _runtime->setNetworkRequestManager(mockNetwork);
  XCTAssertNotEqual(patch, nullptr);
  XCTAssertTrue(err.empty());

  const std::map<PortTag, Loop> inputs = {};
  const std::map<PortTag, Loop> outputs = {{1000, {Value("")}}};
  auto ctx = MockScriptingPatchEval(inputs, outputs);
  std::set<std::pair<PortTag, LoopIndex>> pulseEndTags;

  // First evaluate — dispatches the HTTP request
  _runtime->evaluate(patch, &ctx, 1, 1, &pulseEndTags);

  // Output should still be empty (response hasn't arrived)
  XCTAssertEqual(std::string(ctx.outputs.at(1000).at(0)), "");

  // Simulate network response
  XCTAssertEqual(mockNetwork->urls.size(), 1);
  auto requestId = mockNetwork->urls.begin()->first;
  XCTAssertEqual(mockNetwork->urls[requestId], "https://example.com/api");
  mockNetwork->fireSuccess(requestId, "{\"hello\":\"world\"}");

  // drainHttpRequests resolves the Promise and writes to output
  _runtime->drainHttpRequests(patch, &ctx, &pulseEndTags, 1);

  XCTAssertEqual(
      std::string(ctx.outputs.at(1000).at(0)), "{\"hello\":\"world\"}");
}

- (void)testHttpRequestsPreserveLoopIndexWhenCompletedOutOfOrder {
  const char* script = R"(
  var patch = new Patch();
  patch.inputs = [new PatchInput("URL", types.STRING, "")];
  patch.outputs = [
    new PatchOutput("Result", types.STRING, ""),
    new PatchOutput("Loading", types.BOOLEAN, false)
  ];
  patch.evaluate = function() {
    patch.outputs[1].value = true;
    Http.request("GET", patch.inputs[0].value).then(function(response) {
      patch.outputs[0].value = response.text();
      patch.outputs[1].value = false;
    });
  }
  return patch;
  )";

  std::string err;
  auto patch = _runtime->loadPatchFromScript(script, err);
  auto mockNetwork = std::make_shared<MockNetworkRequestManager>();
  _runtime->setNetworkRequestManager(mockNetwork);
  XCTAssertNotEqual(patch, nullptr);
  XCTAssertTrue(err.empty());

  const std::map<PortTag, Loop> inputs = {
      {1000,
       {Value("url-0"),
        Value("url-1"),
        Value("url-2"),
        Value("url-3"),
        Value("url-4")}},
  };
  const std::map<PortTag, Loop> outputs = {
      {1001, {Value(""), Value(""), Value(""), Value(""), Value("")}},
      {1002,
       {Value(false), Value(false), Value(false), Value(false), Value(false)}},
  };
  auto ctx = MockScriptingPatchEval(inputs, outputs);
  std::set<std::pair<PortTag, LoopIndex>> pulseEndTags;

  _runtime->evaluate(patch, &ctx, 5, 1, &pulseEndTags);
  XCTAssertEqual(mockNetwork->urls.size(), 5);

  std::map<std::string, ID> requestIdsByUrl;
  for (const auto& [requestId, url] : mockNetwork->urls) {
    requestIdsByUrl[url] = requestId;
  }
  for (const int index : {3, 1, 4, 0, 2}) {
    const std::string url = "url-" + std::to_string(index);
    mockNetwork->fireSuccess(
        requestIdsByUrl[url], "result-" + std::to_string(index));
  }

  _runtime->drainHttpRequests(patch, &ctx, &pulseEndTags, 5);

  for (LoopIndex index = 0; index < 5; ++index) {
    XCTAssertEqual(
        std::string(ctx.outputs.at(1001).at(index)),
        "result-" + std::to_string(index));
    XCTAssertEqual(ctx.outputs.at(1002).at(index), Value(false));
  }
}

- (void)testHttpRequestsAreDrainedByOwningPatch {
  const char* script = R"(
  var patch = new Patch();
  patch.inputs = [];
  patch.outputs = [new PatchOutput("Result", types.STRING, "")];
  patch.evaluate = function() {
    Http.request("GET", "https://example.com").then(function(response) {
      patch.outputs[0].value = response.text();
    });
  }
  return patch;
  )";

  std::string err;
  auto patchA = _runtime->loadPatchFromScript(script, err);
  auto patchB = _runtime->loadPatchFromScript(script, err);
  auto mockNetwork = std::make_shared<MockNetworkRequestManager>();
  _runtime->setNetworkRequestManager(mockNetwork);
  XCTAssertNotEqual(patchA, nullptr);
  XCTAssertNotEqual(patchB, nullptr);

  const std::map<PortTag, Loop> inputs = {};
  const std::map<PortTag, Loop> outputs = {{1000, {Value("")}}};
  auto ctxA = MockScriptingPatchEval(inputs, outputs);
  auto ctxB = MockScriptingPatchEval(inputs, outputs);
  std::set<std::pair<PortTag, LoopIndex>> pulseEndTagsA;
  std::set<std::pair<PortTag, LoopIndex>> pulseEndTagsB;

  _runtime->evaluate(patchA, &ctxA, 1, 1, &pulseEndTagsA);
  _runtime->evaluate(patchB, &ctxB, 1, 1, &pulseEndTagsB);
  mockNetwork->fireSuccess(1, "patch-a");
  mockNetwork->fireSuccess(2, "patch-b");

  _runtime->drainHttpRequests(patchA, &ctxA, &pulseEndTagsA, 1);
  XCTAssertEqual(std::string(ctxA.outputs.at(1000).at(0)), "patch-a");
  XCTAssertEqual(std::string(ctxB.outputs.at(1000).at(0)), "");
  XCTAssertTrue(_runtime->hasPendingHttpRequests(patchB));

  _runtime->drainHttpRequests(patchB, &ctxB, &pulseEndTagsB, 1);
  XCTAssertEqual(std::string(ctxB.outputs.at(1000).at(0)), "patch-b");
}

- (void)testHttpStreamingPreservesChunkOrderAcrossForeignPatchDrain {
  const char* streamingScript = R"(
  var patch = new Patch();
  patch.inputs = [];
  patch.outputs = [new PatchOutput("Chunks", types.STRING, "")];
  var chunks = [];
  patch.evaluate = function() {
    Http.request("GET", "url-a", {
      onData: function(chunk) {
        chunks.push(chunk);
        patch.outputs[0].value = chunks.join(",");
      }
    });
  }
  return patch;
  )";
  const char* otherScript = R"(
  var patch = new Patch();
  patch.inputs = [];
  patch.outputs = [];
  patch.evaluate = function() {
    Http.request("GET", "url-b");
  }
  return patch;
  )";

  std::string err;
  auto streamingPatch = _runtime->loadPatchFromScript(streamingScript, err);
  auto otherPatch = _runtime->loadPatchFromScript(otherScript, err);
  auto mockNetwork = std::make_shared<MockNetworkRequestManager>();
  _runtime->setNetworkRequestManager(mockNetwork);
  XCTAssertNotEqual(streamingPatch, nullptr);
  XCTAssertNotEqual(otherPatch, nullptr);

  const std::map<PortTag, Loop> inputs = {};
  auto streamingCtx = MockScriptingPatchEval(inputs, {{1000, {Value("")}}});
  auto otherCtx = MockScriptingPatchEval(inputs, {});
  std::set<std::pair<PortTag, LoopIndex>> streamingPulseEndTags;
  std::set<std::pair<PortTag, LoopIndex>> otherPulseEndTags;

  _runtime->evaluate(
      streamingPatch, &streamingCtx, 1, 1, &streamingPulseEndTags);
  _runtime->evaluate(otherPatch, &otherCtx, 1, 1, &otherPulseEndTags);

  std::map<std::string, ID> requestIdsByUrl;
  for (const auto& [requestId, url] : mockNetwork->urls) {
    requestIdsByUrl[url] = requestId;
  }

  mockNetwork->fireChunk(requestIdsByUrl["url-a"], "first");
  _runtime->drainHttpRequests(otherPatch, &otherCtx, &otherPulseEndTags, 1);
  mockNetwork->fireChunk(requestIdsByUrl["url-a"], "second");
  _runtime->drainHttpRequests(
      streamingPatch, &streamingCtx, &streamingPulseEndTags, 1);

  XCTAssertEqual(
      std::string(streamingCtx.outputs.at(1000).at(0)), "first,second");
}

- (void)testHttpRequestErrorRejectsPromise {
  const char* script = R"(
  var patch = new Patch();
  patch.inputs = [];
  patch.outputs = [];

  patch.evaluate = function() {
    Http.request("GET", "https://example.com/fail").catch(function(err) {
      console.log("caught: " + err);
    });
  }

  return patch;
  )";

  std::string err;
  auto patch = _runtime->loadPatchFromScript(script, err);

  auto mockNetwork = std::make_shared<MockNetworkRequestManager>();
  _runtime->setNetworkRequestManager(mockNetwork);
  XCTAssertNotEqual(patch, nullptr);

  const std::map<PortTag, Loop> inputs = {};
  const std::map<PortTag, Loop> outputs = {};
  auto ctx = MockScriptingPatchEval(inputs, outputs);
  std::set<std::pair<PortTag, LoopIndex>> pulseEndTags;

  _runtime->evaluate(patch, &ctx, 1, 1, &pulseEndTags);

  auto requestId = mockNetwork->urls.begin()->first;
  mockNetwork->fireError(requestId, "Connection refused");

  _runtime->drainHttpRequests(patch, &ctx, &pulseEndTags, 1);

  XCTAssertEqual(ctx.consoleMesages.size(), 1);
  XCTAssertEqual(ctx.consoleMesages[0], "caught: Connection refused");
}

- (void)testHttpRequestWithAsyncAwait {
  const char* script = R"(
  var patch = new Patch();
  patch.inputs = [];
  patch.outputs = [
    new PatchOutput("Result", types.STRING, "")
  ];

  patch.evaluate = function() {
    (async function() {
      try {
        var response = await Http.request("POST", "https://api.example.com/data");
        patch.outputs[0].value = response.text();
      } catch(e) {
        console.log("caught: " + e);
      }
    })();
  }

  return patch;
  )";

  std::string err;
  auto patch = _runtime->loadPatchFromScript(script, err);

  auto mockNetwork = std::make_shared<MockNetworkRequestManager>();
  _runtime->setNetworkRequestManager(mockNetwork);
  XCTAssertNotEqual(patch, nullptr);

  const std::map<PortTag, Loop> inputs = {};
  const std::map<PortTag, Loop> outputs = {{1000, {Value("")}}};
  auto ctx = MockScriptingPatchEval(inputs, outputs);
  std::set<std::pair<PortTag, LoopIndex>> pulseEndTags;

  _runtime->evaluate(patch, &ctx, 1, 1, &pulseEndTags);

  // Verify POST method was used
  auto requestId = mockNetwork->urls.begin()->first;
  XCTAssertEqual(mockNetwork->methods[requestId], HTTPRequestMethod::POST);

  mockNetwork->fireSuccess(requestId, "async-result");
  _runtime->drainHttpRequests(patch, &ctx, &pulseEndTags, 1);

  XCTAssertEqual(std::string(ctx.outputs.at(1000).at(0)), "async-result");
}

- (void)testHttpDrainWithoutEvaluateResolvesPromise {
  // This tests the first-frame bug fix: the Promise must resolve via
  // drainHttpRequests() without needing to re-run evaluate().
  const char* script = R"(
  var patch = new Patch();
  patch.inputs = [];
  patch.outputs = [
    new PatchOutput("Done", types.BOOLEAN, false)
  ];

  patch.evaluate = function() {
    Http.request("GET", "https://example.com").then(function(response) {
      patch.outputs[0].value = response.ok;
    });
  }

  return patch;
  )";

  std::string err;
  auto patch = _runtime->loadPatchFromScript(script, err);

  auto mockNetwork = std::make_shared<MockNetworkRequestManager>();
  _runtime->setNetworkRequestManager(mockNetwork);
  XCTAssertNotEqual(patch, nullptr);

  const std::map<PortTag, Loop> inputs = {};
  const std::map<PortTag, Loop> outputs = {{1000, {Value(false)}}};
  auto ctx = MockScriptingPatchEval(inputs, outputs);
  std::set<std::pair<PortTag, LoopIndex>> pulseEndTags;

  // Frame 1: evaluate dispatches the request
  _runtime->evaluate(patch, &ctx, 1, 1, &pulseEndTags);
  XCTAssertEqual(ctx.outputs.at(1000).at(0), Value(false));
  XCTAssertTrue(_runtime->hasPendingHttpRequests(patch));

  // Response arrives between frames
  auto requestId = mockNetwork->urls.begin()->first;
  mockNetwork->fireSuccess(requestId, "ok");

  // Frame 2: only drainHttpRequests (NOT evaluate) — simulates the real
  // JavascriptPatch flow where shouldEvaluate is false but HTTP is pending.
  _runtime->drainHttpRequests(patch, &ctx, &pulseEndTags, 1);

  XCTAssertEqual(ctx.outputs.at(1000).at(0), Value(true));
  XCTAssertFalse(_runtime->hasPendingHttpRequests(patch));
}

#pragma mark - Base64 Integration Tests

- (void)testBase64EncodeStringResolvesPromise {
  const char* script = R"(
  var patch = new Patch();
  patch.inputs = [];
  patch.outputs = [
    new PatchOutput("Result", types.STRING, "")
  ];

  patch.evaluate = function() {
    Base64.encode("hello world").then(function(encoded) {
      patch.outputs[0].value = encoded;
    });
  }

  return patch;
  )";

  std::string err;
  auto patch = _runtime->loadPatchFromScript(script, err);

  auto mockBase64 = std::make_shared<MockBase64ProviderForRuntime>();
  _runtime->setBase64Provider(mockBase64);
  XCTAssertNotEqual(patch, nullptr);
  XCTAssertTrue(err.empty());

  const std::map<PortTag, Loop> inputs = {};
  const std::map<PortTag, Loop> outputs = {{1000, {Value("")}}};
  auto ctx = MockScriptingPatchEval(inputs, outputs);
  std::set<std::pair<PortTag, LoopIndex>> pulseEndTags;

  // Evaluate dispatches the encode request
  _runtime->evaluate(patch, &ctx, 1, 1, &pulseEndTags);

  // Output should still be empty (result hasn't arrived)
  XCTAssertEqual(std::string(ctx.outputs.at(1000).at(0)), "");
  XCTAssertTrue(_runtime->hasPendingBase64Requests(patch));

  // Verify the provider received the encode data
  XCTAssertEqual(mockBase64->encodeData.size(), 1);
  auto requestId = mockBase64->encodeData.begin()->first;
  auto& data = mockBase64->encodeData[requestId];
  std::string sentString(data.begin(), data.end());
  XCTAssertEqual(sentString, "hello world");

  // Simulate the provider completing with the encoded result
  mockBase64->fireWithString(requestId, "aGVsbG8gd29ybGQ=");

  // Drain resolves the Promise and writes to output
  _runtime->drainBase64Requests(patch, &ctx, &pulseEndTags, 1);

  XCTAssertEqual(std::string(ctx.outputs.at(1000).at(0)), "aGVsbG8gd29ybGQ=");
  XCTAssertFalse(_runtime->hasPendingBase64Requests(patch));
}

- (void)testBase64DecodeTextResolvesPromise {
  const char* script = R"(
  var patch = new Patch();
  patch.inputs = [];
  patch.outputs = [
    new PatchOutput("Result", types.STRING, "")
  ];

  patch.evaluate = function() {
    Base64.decode("aGVsbG8gd29ybGQ=").then(function(decoded) {
      patch.outputs[0].value = decoded;
    });
  }

  return patch;
  )";

  std::string err;
  auto patch = _runtime->loadPatchFromScript(script, err);

  auto mockBase64 = std::make_shared<MockBase64ProviderForRuntime>();
  _runtime->setBase64Provider(mockBase64);
  XCTAssertNotEqual(patch, nullptr);
  XCTAssertTrue(err.empty());

  const std::map<PortTag, Loop> inputs = {};
  const std::map<PortTag, Loop> outputs = {{1000, {Value("")}}};
  auto ctx = MockScriptingPatchEval(inputs, outputs);
  std::set<std::pair<PortTag, LoopIndex>> pulseEndTags;

  // Evaluate dispatches the decode request
  _runtime->evaluate(patch, &ctx, 1, 1, &pulseEndTags);

  XCTAssertEqual(std::string(ctx.outputs.at(1000).at(0)), "");
  XCTAssertTrue(_runtime->hasPendingBase64Requests(patch));

  // Verify the provider received the correct base64 string and target type
  XCTAssertEqual(mockBase64->decodeStrings.size(), 1);
  auto requestId = mockBase64->decodeStrings.begin()->first;
  XCTAssertEqual(mockBase64->decodeStrings[requestId], "aGVsbG8gd29ybGQ=");
  XCTAssertEqual(mockBase64->targetTypes[requestId], "text");

  // Simulate the provider completing with decoded text
  mockBase64->fireWithString(requestId, "hello world");

  // Drain resolves the Promise
  _runtime->drainBase64Requests(patch, &ctx, &pulseEndTags, 1);

  XCTAssertEqual(std::string(ctx.outputs.at(1000).at(0)), "hello world");
  XCTAssertFalse(_runtime->hasPendingBase64Requests(patch));
}

- (void)testBase64EncodeErrorRejectsPromise {
  const char* script = R"(
  var patch = new Patch();
  patch.inputs = [];
  patch.outputs = [];

  patch.evaluate = function() {
    Base64.encode("test").catch(function(err) {
      console.log("caught: " + err);
    });
  }

  return patch;
  )";

  std::string err;
  auto patch = _runtime->loadPatchFromScript(script, err);

  auto mockBase64 = std::make_shared<MockBase64ProviderForRuntime>();
  _runtime->setBase64Provider(mockBase64);
  XCTAssertNotEqual(patch, nullptr);

  const std::map<PortTag, Loop> inputs = {};
  const std::map<PortTag, Loop> outputs = {};
  auto ctx = MockScriptingPatchEval(inputs, outputs);
  std::set<std::pair<PortTag, LoopIndex>> pulseEndTags;

  _runtime->evaluate(patch, &ctx, 1, 1, &pulseEndTags);

  auto requestId = mockBase64->encodeData.begin()->first;
  mockBase64->fireWithError(requestId, "Encoding failed");

  _runtime->drainBase64Requests(patch, &ctx, &pulseEndTags, 1);

  XCTAssertEqual(ctx.consoleMesages.size(), 1);
  XCTAssertEqual(ctx.consoleMesages[0], "caught: Encoding failed");
}

- (void)testBase64DrainWithoutEvaluateResolvesPromise {
  const char* script = R"(
  var patch = new Patch();
  patch.inputs = [];
  patch.outputs = [
    new PatchOutput("Done", types.STRING, "")
  ];

  patch.evaluate = function() {
    Base64.encode("abc").then(function(result) {
      patch.outputs[0].value = result;
    });
  }

  return patch;
  )";

  std::string err;
  auto patch = _runtime->loadPatchFromScript(script, err);

  auto mockBase64 = std::make_shared<MockBase64ProviderForRuntime>();
  _runtime->setBase64Provider(mockBase64);
  XCTAssertNotEqual(patch, nullptr);

  const std::map<PortTag, Loop> inputs = {};
  const std::map<PortTag, Loop> outputs = {{1000, {Value("")}}};
  auto ctx = MockScriptingPatchEval(inputs, outputs);
  std::set<std::pair<PortTag, LoopIndex>> pulseEndTags;

  // Frame 1: evaluate dispatches the request
  _runtime->evaluate(patch, &ctx, 1, 1, &pulseEndTags);
  XCTAssertEqual(std::string(ctx.outputs.at(1000).at(0)), "");
  XCTAssertTrue(_runtime->hasPendingBase64Requests(patch));

  // Response arrives between frames
  auto requestId = mockBase64->encodeData.begin()->first;
  mockBase64->fireWithString(requestId, "YWJj");

  // Frame 2: only drainBase64Requests (NOT evaluate)
  _runtime->drainBase64Requests(patch, &ctx, &pulseEndTags, 1);

  XCTAssertEqual(std::string(ctx.outputs.at(1000).at(0)), "YWJj");
  XCTAssertFalse(_runtime->hasPendingBase64Requests(patch));
}

- (void)testBase64RequestsPreserveLoopIndexWhenCompletedOutOfOrder {
  const char* script = R"(
  var patch = new Patch();
  patch.inputs = [new PatchInput("Value", types.STRING, "")];
  patch.outputs = [new PatchOutput("Result", types.STRING, "")];
  patch.evaluate = function() {
    Base64.encode(patch.inputs[0].value).then(function(result) {
      patch.outputs[0].value = result;
    });
  }
  return patch;
  )";

  std::string err;
  auto patch = _runtime->loadPatchFromScript(script, err);
  auto mockBase64 = std::make_shared<MockBase64ProviderForRuntime>();
  _runtime->setBase64Provider(mockBase64);
  XCTAssertNotEqual(patch, nullptr);
  XCTAssertTrue(err.empty());

  const std::map<PortTag, Loop> inputs = {
      {1000,
       {Value("value-0"),
        Value("value-1"),
        Value("value-2"),
        Value("value-3"),
        Value("value-4")}},
  };
  const std::map<PortTag, Loop> outputs = {
      {1001, {Value(""), Value(""), Value(""), Value(""), Value("")}},
  };
  auto ctx = MockScriptingPatchEval(inputs, outputs);
  std::set<std::pair<PortTag, LoopIndex>> pulseEndTags;

  _runtime->evaluate(patch, &ctx, 5, 1, &pulseEndTags);
  XCTAssertEqual(mockBase64->encodeData.size(), 5);

  std::map<std::string, ID> requestIdsByValue;
  for (const auto& [requestId, data] : mockBase64->encodeData) {
    requestIdsByValue[std::string(data.begin(), data.end())] = requestId;
  }
  for (const int index : {3, 1, 4, 0, 2}) {
    const std::string value = "value-" + std::to_string(index);
    mockBase64->fireWithString(
        requestIdsByValue[value], "encoded-" + std::to_string(index));
  }

  _runtime->drainBase64Requests(patch, &ctx, &pulseEndTags, 5);

  for (LoopIndex index = 0; index < 5; ++index) {
    XCTAssertEqual(
        std::string(ctx.outputs.at(1001).at(index)),
        "encoded-" + std::to_string(index));
  }
}

- (void)testBase64RequestsAreDrainedByOwningPatchWhenRequestIdsCollide {
  const char* script = R"(
  var patch = new Patch();
  patch.inputs = [];
  patch.outputs = [new PatchOutput("Result", types.STRING, "")];
  patch.evaluate = function() {
    Base64.encode("value").then(function(result) {
      patch.outputs[0].value = result;
    });
  }
  return patch;
  )";

  std::string err;
  auto patchA = _runtime->loadPatchFromScript(script, err);
  auto patchB = _runtime->loadPatchFromScript(script, err);
  auto providerA = std::make_shared<MockBase64ProviderForRuntime>();
  auto providerB = std::make_shared<MockBase64ProviderForRuntime>();
  XCTAssertNotEqual(patchA, nullptr);
  XCTAssertNotEqual(patchB, nullptr);

  const std::map<PortTag, Loop> inputs = {};
  const std::map<PortTag, Loop> outputs = {{1000, {Value("")}}};
  auto ctxA = MockScriptingPatchEval(inputs, outputs);
  auto ctxB = MockScriptingPatchEval(inputs, outputs);
  std::set<std::pair<PortTag, LoopIndex>> pulseEndTagsA;
  std::set<std::pair<PortTag, LoopIndex>> pulseEndTagsB;

  _runtime->setBase64Provider(providerA);
  _runtime->evaluate(patchA, &ctxA, 1, 1, &pulseEndTagsA);
  _runtime->setBase64Provider(providerB);
  _runtime->evaluate(patchB, &ctxB, 1, 1, &pulseEndTagsB);
  XCTAssertEqual(providerA->encodeData.begin()->first, 1);
  XCTAssertEqual(providerB->encodeData.begin()->first, 1);

  providerA->fireWithString(1, "patch-a");
  providerB->fireWithString(1, "patch-b");

  _runtime->drainBase64Requests(patchA, &ctxA, &pulseEndTagsA, 1);
  XCTAssertEqual(std::string(ctxA.outputs.at(1000).at(0)), "patch-a");
  XCTAssertEqual(std::string(ctxB.outputs.at(1000).at(0)), "");
  XCTAssertTrue(_runtime->hasPendingBase64Requests(patchB));

  _runtime->drainBase64Requests(patchB, &ctxB, &pulseEndTagsB, 1);
  XCTAssertEqual(std::string(ctxB.outputs.at(1000).at(0)), "patch-b");
}

- (void)testBase64PreservesCompletionOrderAcrossForeignPatchDrain {
  const char* orderedScript = R"(
  var patch = new Patch();
  patch.inputs = [];
  patch.outputs = [new PatchOutput("Results", types.STRING, "")];
  var results = [];
  patch.evaluate = function() {
    Base64.encode("first").then(function(result) {
      results.push(result);
      patch.outputs[0].value = results.join(",");
    });
    Base64.encode("second").then(function(result) {
      results.push(result);
      patch.outputs[0].value = results.join(",");
    });
  }
  return patch;
  )";
  const char* otherScript = R"(
  var patch = new Patch();
  patch.inputs = [];
  patch.outputs = [];
  patch.evaluate = function() {
    Base64.encode("other");
  }
  return patch;
  )";

  std::string err;
  auto orderedPatch = _runtime->loadPatchFromScript(orderedScript, err);
  auto otherPatch = _runtime->loadPatchFromScript(otherScript, err);
  auto orderedProvider = std::make_shared<MockBase64ProviderForRuntime>();
  auto otherProvider = std::make_shared<MockBase64ProviderForRuntime>();
  XCTAssertNotEqual(orderedPatch, nullptr);
  XCTAssertNotEqual(otherPatch, nullptr);

  const std::map<PortTag, Loop> inputs = {};
  auto orderedCtx = MockScriptingPatchEval(inputs, {{1000, {Value("")}}});
  auto otherCtx = MockScriptingPatchEval(inputs, {});
  std::set<std::pair<PortTag, LoopIndex>> orderedPulseEndTags;
  std::set<std::pair<PortTag, LoopIndex>> otherPulseEndTags;

  _runtime->setBase64Provider(orderedProvider);
  _runtime->evaluate(orderedPatch, &orderedCtx, 1, 1, &orderedPulseEndTags);
  _runtime->setBase64Provider(otherProvider);
  _runtime->evaluate(otherPatch, &otherCtx, 1, 1, &otherPulseEndTags);

  orderedProvider->fireWithString(1, "first");
  _runtime->drainBase64Requests(otherPatch, &otherCtx, &otherPulseEndTags, 1);
  orderedProvider->fireWithString(2, "second");
  _runtime->drainBase64Requests(
      orderedPatch, &orderedCtx, &orderedPulseEndTags, 1);

  XCTAssertEqual(
      std::string(orderedCtx.outputs.at(1000).at(0)), "first,second");
}

#pragma mark - HTTP Streaming Integration Tests

- (void)testHttpStreamingOnDataReceivesChunks {
  const char* script = R"(
  var patch = new Patch();
  patch.inputs = [];
  patch.outputs = [
    new PatchOutput("Chunks", types.STRING, ""),
    new PatchOutput("Done", types.BOOLEAN, false)
  ];

  var chunks = [];

  patch.evaluate = function() {
    Http.request("GET", "https://example.com/stream", {
      onData: function(data) {
        chunks.push(JSON.stringify(data));
        patch.outputs[0].value = chunks.join("|");
      }
    }).then(function() {
      patch.outputs[1].value = true;
    });
  }

  return patch;
  )";

  std::string err;
  auto patch = _runtime->loadPatchFromScript(script, err);

  auto mockNetwork = std::make_shared<MockNetworkRequestManager>();
  _runtime->setNetworkRequestManager(mockNetwork);
  XCTAssertNotEqual(patch, nullptr);
  XCTAssertTrue(err.empty());

  const std::map<PortTag, Loop> inputs = {};
  const std::map<PortTag, Loop> outputs = {
      {1000, {Value("")}},
      {1001, {Value(false)}},
  };
  auto ctx = MockScriptingPatchEval(inputs, outputs);
  std::set<std::pair<PortTag, LoopIndex>> pulseEndTags;

  // Evaluate dispatches the HTTP request
  _runtime->evaluate(patch, &ctx, 1, 1, &pulseEndTags);

  XCTAssertEqual(mockNetwork->urls.size(), 1);
  auto requestId = mockNetwork->urls.begin()->first;
  XCTAssertEqual(mockNetwork->urls[requestId], "https://example.com/stream");

  // Send first NDJSON chunk (isEOM=false)
  mockNetwork->fireChunk(requestId, "{\"id\":1,\"value\":\"first\"}");
  _runtime->drainHttpRequests(patch, &ctx, &pulseEndTags, 1);

  // onData should have been called with parsed JSON
  std::string chunksAfterFirst = std::string(ctx.outputs.at(1000).at(0));
  XCTAssertTrue(
      chunksAfterFirst.find("first") != std::string::npos,
      "First chunk should contain 'first': %s",
      chunksAfterFirst.c_str());
  // Promise not yet resolved
  XCTAssertEqual(ctx.outputs.at(1001).at(0), Value(false));

  // Send second NDJSON chunk (isEOM=false)
  mockNetwork->fireChunk(requestId, "{\"id\":2,\"value\":\"second\"}");
  _runtime->drainHttpRequests(patch, &ctx, &pulseEndTags, 1);

  std::string chunksAfterSecond = std::string(ctx.outputs.at(1000).at(0));
  XCTAssertTrue(
      chunksAfterSecond.find("second") != std::string::npos,
      "Second chunk should contain 'second': %s",
      chunksAfterSecond.c_str());
  // Still not done
  XCTAssertEqual(ctx.outputs.at(1001).at(0), Value(false));
  XCTAssertTrue(_runtime->hasPendingHttpRequests(patch));

  // Send end-of-message (isEOM=true) to finalize
  mockNetwork->fireEnd(requestId);
  _runtime->drainHttpRequests(patch, &ctx, &pulseEndTags, 1);

  // Promise should now be resolved
  XCTAssertEqual(ctx.outputs.at(1001).at(0), Value(true));
  XCTAssertFalse(_runtime->hasPendingHttpRequests(patch));
}

- (void)testHttpStreamingOnDataWithPlainText {
  // Verifies that onData falls back to raw string when chunk is not valid JSON.
  const char* script = R"(
  var patch = new Patch();
  patch.inputs = [];
  patch.outputs = [
    new PatchOutput("LastChunk", types.STRING, "")
  ];

  patch.evaluate = function() {
    Http.request("GET", "https://example.com/text-stream", {
      onData: function(data) {
        patch.outputs[0].value = "" + data;
      }
    });
  }

  return patch;
  )";

  std::string err;
  auto patch = _runtime->loadPatchFromScript(script, err);

  auto mockNetwork = std::make_shared<MockNetworkRequestManager>();
  _runtime->setNetworkRequestManager(mockNetwork);
  XCTAssertNotEqual(patch, nullptr);

  const std::map<PortTag, Loop> inputs = {};
  const std::map<PortTag, Loop> outputs = {{1000, {Value("")}}};
  auto ctx = MockScriptingPatchEval(inputs, outputs);
  std::set<std::pair<PortTag, LoopIndex>> pulseEndTags;

  _runtime->evaluate(patch, &ctx, 1, 1, &pulseEndTags);

  auto requestId = mockNetwork->urls.begin()->first;

  // Send a non-JSON text chunk
  mockNetwork->fireChunk(requestId, "line one of plain text");
  _runtime->drainHttpRequests(patch, &ctx, &pulseEndTags, 1);

  XCTAssertEqual(
      std::string(ctx.outputs.at(1000).at(0)), "line one of plain text");

  // Send another chunk
  mockNetwork->fireChunk(requestId, "line two");
  _runtime->drainHttpRequests(patch, &ctx, &pulseEndTags, 1);

  XCTAssertEqual(std::string(ctx.outputs.at(1000).at(0)), "line two");

  // Finalize
  mockNetwork->fireEnd(requestId);
  _runtime->drainHttpRequests(patch, &ctx, &pulseEndTags, 1);
  XCTAssertFalse(_runtime->hasPendingHttpRequests(patch));
}

@end
