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

#include "jsi_runtime.h"

#include <diamond/DEReport/DEReport.h>
#include <diamond/jsiconsole/IJSLogger.h>
#include <hermes/CompileJS.h>

#include "jsi_base64.h"
#include "jsi_http.h"
#include "jsi_image.h"
#include "jsi_origami_defines.h"
#include "jsi_patch.h"
#include "jsi_port_commands.h"
#include "jsi_time_manager.h"
#include "script_utils.h"

using namespace facebook::jsi;
using namespace facebook::hermes;

namespace diamond::js {
#pragma mark - JSPatchContextLogger

class JSPatchContextLogger final : public IJSLogger {
 public:
  void log(const std::string& message) override;
  void warn(const std::string& message) override;
  void error(const std::string& message) override;
  void watch(const std::string& key, const std::string& message) override;
  engine::IScriptingPatchEval* currentScriptingEvalContext_ = nullptr;
};

void JSPatchContextLogger::log(const std::string& message) {
  if (!currentScriptingEvalContext_) {
    return;
  }

  this->currentScriptingEvalContext_->consoleLog(
      message, diamond::engine::LogType::INFO);
}

void JSPatchContextLogger::warn(const std::string& message) {
  if (!currentScriptingEvalContext_) {
    return;
  }

  this->currentScriptingEvalContext_->consoleLog(
      message, diamond::engine::LogType::WARNING);
}

void JSPatchContextLogger::error(const std::string& message) {
  if (!currentScriptingEvalContext_) {
    return;
  }

  this->currentScriptingEvalContext_->consoleLog(
      message, diamond::engine::LogType::ERROR);
}

void JSPatchContextLogger::watch(
    const std::string& key,
    const std::string& message) {
  if (!currentScriptingEvalContext_) {
    return;
  }

  this->currentScriptingEvalContext_->consoleLogMessages(
      {(diamond::engine::WireConsoleMessage){
          .patchPath =
              this->currentScriptingEvalContext_->patchIndexPathAtLoopIndex(0),
          .message = message,
          .type = diamond::engine::LogType::WATCH,
          .value = key,
      }});
}

// This method removes the unneeded imports/exports. Wraps the script into an
// IIFE and compiles it to be ready for Hermes runtime.
static std::string _prepareAndCompileScript(
    const std::string& s,
    std::string& error_out) {
  const std::string preScript = prepareScript(s, error_out);
  if (!error_out.empty()) {
    return "";
  }

  const auto script = wrapInIIFE(preScript);

  std::string bytecode;
  const bool success = hermes::compileJS(script, bytecode);
  if (!success) {
    error_out = "could not compile script";
    return "";
  }

  return bytecode;
}

static facebook::jsi::Value _typeInfoToJSIValue(
    const std::optional<diamond::engine::TypeInfo>& typeInfo,
    facebook::jsi::Runtime& rt) {
  if (!typeInfo.has_value()) {
    return facebook::jsi::Value::null();
  }

  facebook::jsi::Array arr(rt, 2);
  arr.setValueAtIndex(
      rt, 0, facebook::jsi::Value(static_cast<double>(typeInfo->type)));
  arr.setValueAtIndex(
      rt, 1, facebook::jsi::Value(static_cast<double>(typeInfo->subtype)));
  return facebook::jsi::Value(rt, arr);
}

#pragma mark - JSIRuntime

JSIRuntime::JSIRuntime(uint32_t maxTimeOutInMs)
    : maxTimeOutInMs_(maxTimeOutInMs) {}

bool JSIRuntime::initialize() {
  // Create Hermes runtime with microtask queue enabled so that Promises
  // and async/await continuations are processed when we call
  // drainMicrotasks().
  auto config =
      ::hermes::vm::RuntimeConfig::Builder().withMicrotaskQueue(true).build();
  runtime_ = facebook::hermes::makeHermesRuntime(config);
  // TODO: This seems to be causing a crash when releasing the
  // runtime even after calling unwatchTimeLimit
  // runtime_->watchTimeLimit(maxTimeOutInMs_);
  (void)maxTimeOutInMs_;

  // Load the core script.
  try {
    // Install the Image Ctor
    Image::installAsGlobalCtor(*runtime_);

    runtime_->evaluateJavaScript(
        std::make_unique<StringBuffer>(coreScript()), "");

    auto veryfyFn =
        runtime_->global().getPropertyAsFunction(*runtime_, "__de_verifyPatch");
    veryfyFn_ = std::make_unique<Function>(std::move(veryfyFn));

    auto evaluateFn =
        runtime_->global().getPropertyAsFunction(*runtime_, "__de_eval");
    evaluateFn_ = std::make_unique<Function>(std::move(evaluateFn));

    // Install the logger
    logger_ = std::make_shared<JSPatchContextLogger>();
    logger_->installOnRuntime(*runtime_);

    // Hook the callback to communicate back from JS
    Function objcPortCommandFn = Function::createFromHostFunction(
        *runtime_,
        PropNameID::forAscii(*runtime_, "_objc_portCommand"),
        3,
        [this](
            Runtime& rt,
            const Value& thisVal,
            const Value* args,
            size_t count) {
          return this->portCommandCallback(rt, thisVal, args, count);
        });

    runtime_->global().setProperty(
        *runtime_, "_objc_portCommand", objcPortCommandFn);
  } catch (JSError& e) {
    DEReportMustFix(
        "Error loading the core script. Please Fix ASAP\n%s:%s",
        e.getMessage().c_str(),
        e.getStack().c_str());
    return false;
  } catch (JSINativeException& j) {
    DEReportMustFix(
        "JSI Native Error while loading the core script\n%s", j.what());
    return false;
  }

  // Install frame-driven timer support (setTimeout, setInterval, etc.)
  timeManager_ = std::make_unique<JSTimeManager>();
  timeManager_->installOnRuntime(*runtime_);

  // Install HTTP manager for Http.request()
  httpManager_ = std::make_unique<JSHttpManager>();
  httpManager_->installOnRuntime(*runtime_);

  // Install Base64 manager for Base64.encode()/decode()
  base64Manager_ = std::make_unique<JSBase64Manager>();
  base64Manager_->installOnRuntime(*runtime_);

  currentScriptingEvalContext_ = nullptr;
  return true;
}

facebook::jsi::Value JSIRuntime::portCommandCallback(
    Runtime& rt,
    const facebook::jsi::Value&,
    const facebook::jsi::Value* args,
    size_t count) {
  if (count < 2) {
    DEReportMustFix(
        "Error the JS callback function should have at least 2 parameters (command and portTag), check the core script. This is not a user error.");
    return facebook::jsi::Value::null();
  }

  const auto portCommand = portCommandFromJSValue(args[0]);

  if ((count < 3) &&
      (portCommand == PortCommand::SET ||
       portCommand == PortCommand::SET_LOOP)) {
    DEReportMustFix(
        "Error the JS callback function missing value parameter. This is not a user error.");
    return facebook::jsi::Value::null();
  }

  const auto tag = portTagFromJSValue(args[1]);

  switch (portCommand) {
    case PortCommand::GET:
      return getValueFromPort(
          this->currentScriptingEvalContext_, tag, this->currentLoopIndex_, rt);

    case PortCommand::GET_LOOP:
      return getLoopFromPort(this->currentScriptingEvalContext_, tag, rt);

    case PortCommand::SET:
      setValueForPort(
          this->currentScriptingEvalContext_,
          tag,
          args[2],
          this->currentLoopIndex_,
          this->currentLoopCount_,
          this->pendingOutputLoops_,
          rt);
      break;

    case PortCommand::SET_LOOP:
      setLoopForPort(this->currentScriptingEvalContext_, tag, args[2], rt);
      break;

    case PortCommand::IS_DIRTY:
      return isPortDirty(
          this->currentScriptingEvalContext_, tag, this->currentLoopIndex_, rt);

    case PortCommand::PULSE:
      pulsePort(
          this->currentScriptingEvalContext_,
          tag,
          this->currentLoopIndex_,
          this->currentLoopCount_,
          this->pendingOutputLoops_,
          this->currentPulseEndTags_);
      break;

    case PortCommand::UNDEFINED:
      DEReportMustFix("Undefined port command");
      break;
  }

  return facebook::jsi::Value::null();
}

std::shared_ptr<JSIPatch> JSIRuntime::loadPatchFromScript(
    const std::string& string,
    std::string& error_out,
    const std::optional<engine::TypeInfo>& preferredVariant) {
  std::lock_guard<std::mutex> l(mutex_);
  const std::string bytecode = _prepareAndCompileScript(string, error_out);
  if (!error_out.empty()) {
    return nullptr;
  }

  std::shared_ptr<JSIPatch> jsiPatch = nullptr;

  // Check if we haven't been initialized yet
  if (nullptr == runtime_) {
    if (!initialize()) {
      error_out = "Unable to create Javascript runtime.";
      return nullptr;
    }
  }

  try {
    auto value = runtime_->evaluateJavaScript(
        std::make_unique<StringBuffer>(bytecode), "");

    if (!value.isObject()) {
      error_out = "The script must return a Patch Object";
      return nullptr;
    }

    auto object = value.getObject(*runtime_);

    runtime_->global().setProperty(
        *runtime_,
        "__de_preferredVariantType",
        _typeInfoToJSIValue(preferredVariant, *runtime_));

    // We call this verifier funtion in JS that checks we have a valid JS Patch
    // object.
    auto verifyResult = veryfyFn_->call(*runtime_, object);
    runtime_->global().setProperty(
        *runtime_, "__de_preferredVariantType", facebook::jsi::Value::null());
    if (!verifyResult.isUndefined()) {
      if (verifyResult.isString()) {
        error_out = verifyResult.getString(*runtime_).utf8(*runtime_);
      }
      return nullptr;
    }

    const auto identifier = DIdentifierCreate();
    jsiPatch = std::make_shared<JSIPatch>(identifier, object, *runtime_);
    objectMap_.emplace(identifier, std::move(object));
  } catch (JSError& e) {
    runtime_->global().setProperty(
        *runtime_, "__de_preferredVariantType", facebook::jsi::Value::null());
    error_out = "JS Error: " + e.getMessage() + ":" + e.getStack();
  } catch (JSINativeException& j) {
    runtime_->global().setProperty(
        *runtime_, "__de_preferredVariantType", facebook::jsi::Value::null());
    error_out = "JSI Native Error: " + std::string(j.what());
  }

  return jsiPatch;
}

void JSIRuntime::evaluate(
    const std::shared_ptr<JSIPatch>& patch,
    engine::IScriptingPatchEval* const ctx,
    const engine::LoopCount loopCount,
    const engine::LoopCount previousLoopCount,
    std::set<std::pair<engine::PortTag, engine::LoopIndex>>* pulseEndTags)
    const {
  std::lock_guard<std::mutex> l(mutex_);

  if (ctx == nullptr) {
    DEReportMustFix("Scripting Eval Context should not be null.");
    return;
  }

#if DEBUG
  if (!pendingOutputLoops_.empty()) {
    DEReportMustFix(
        "pendingOutputLoops_ must be empty when calling JSIRuntime::evaluate. Something is wrong.");
    pendingOutputLoops_.clear();
  }
#endif

  // Setup context
  currentScriptingEvalContext_ = ctx;
  logger_->currentScriptingEvalContext_ = ctx;
  currentPulseEndTags_ = pulseEndTags;
  currentLoopIndex_ = 0;
  currentLoopCount_ = patch->loopAware() ? 1 : loopCount;
  httpManager_->setCurrentExecutionContext(patch->identifier_, 0);
  base64Manager_->setCurrentExecutionContext(patch->identifier_, 0);

  if (!patch->loopAware() && currentLoopCount_ != previousLoopCount) {
    // If the patch is not loop aware and the loop count has changed, then we
    // have to adjust the size of all the outputs to match the new size. Store
    // these in the pending outputs so that they will be updated in evaluation
    // and flushed.
    const size_t outputCount = ctx->outputCount();
    for (size_t outputIdx = 0; outputIdx < outputCount; ++outputIdx) {
      const engine::PortTag outputTag = ctx->outputTagAtIndex(outputIdx);
      pendingOutputLoops_[outputTag] =
          ctx->copyOutputLoop(outputTag, currentLoopCount_);
    }
  }

  // Clear any pulses.
  if (!currentPulseEndTags_->empty()) {
    for (const auto& [tag, loopIndex] : *currentPulseEndTags_) {
      storePendingOutputValue(
          currentScriptingEvalContext_,
          tag,
          engine::Value(false),
          loopIndex,
          currentLoopCount_,
          pendingOutputLoops_);
    }
    currentPulseEndTags_->clear();
  }

  // Drain completed HTTP requests so their JS Promises resolve
  // before we run the patch's evaluate function.
  if (httpManager_) {
    try {
      httpManager_->drain(
          *runtime_, patch->identifier_, [this](const engine::LoopIndex index) {
            currentLoopIndex_ = index;
          });
    } catch (JSError& e) {
      currentScriptingEvalContext_->consoleLog(
          "HTTP Drain Error: " + e.getMessage() + ":" + e.getStack(),
          diamond::engine::LogType::ERROR);
    }
  }

  // Drain completed Base64 operations.
  if (base64Manager_) {
    try {
      base64Manager_->drain(
          *runtime_, patch->identifier_, [this](const engine::LoopIndex index) {
            currentLoopIndex_ = index;
          });
    } catch (JSError& e) {
      currentScriptingEvalContext_->consoleLog(
          "Base64 Drain Error: " + e.getMessage() + ":" + e.getStack(),
          diamond::engine::LogType::ERROR);
    }
  }

  auto patchIt = objectMap_.find(patch->identifier_);
  if (patchIt == objectMap_.end()) {
    DEReportMustFix(
        "Trying to evaluate a patch that doesn't exist in this Runtime.");
    return;
  }

  try {
    // Evaluate
    if (patch->loopAware()) {
      // Loop aware so only call once.
      httpManager_->setCurrentExecutionContext(patch->identifier_, 0);
      base64Manager_->setCurrentExecutionContext(patch->identifier_, 0);
      evaluateFn_->call(*runtime_, patchIt->second);
    } else {
      // Not loop aware, so we have to simulate the loop for this.
      for (engine::LoopIndex loopIdx = 0; loopIdx < currentLoopCount_;
           ++loopIdx) {
        currentLoopIndex_ = loopIdx;
        httpManager_->setCurrentExecutionContext(patch->identifier_, loopIdx);
        base64Manager_->setCurrentExecutionContext(patch->identifier_, loopIdx);
        evaluateFn_->call(*runtime_, patchIt->second);
      }
    }
  } catch (JSError& e) {
    currentScriptingEvalContext_->consoleLog(
        "JavaScript Evaluation Error: " + e.getMessage() + ":" + e.getStack(),
        diamond::engine::LogType::ERROR);
  } catch (JSINativeException& j) {
    currentScriptingEvalContext_->consoleLog(
        "JSI Native Error: " + std::string(j.what()),
        diamond::engine::LogType::ERROR);
  }

  // Drain the microtask queue so that Promise continuations and
  // async/await resumptions execute before we flush outputs.
  try {
    runtime_->drainMicrotasks();
  } catch (JSError& e) {
    currentScriptingEvalContext_->consoleLog(
        "Microtask Error: " + e.getMessage() + ":" + e.getStack(),
        diamond::engine::LogType::ERROR);
  } catch (JSINativeException& j) {
    currentScriptingEvalContext_->consoleLog(
        "Microtask JSI Native Error: " + std::string(j.what()),
        diamond::engine::LogType::ERROR);
  }

  // Flush any pending output loops.
  if (!pendingOutputLoops_.empty()) {
    for (auto& [portTag, loop] : pendingOutputLoops_) {
      currentScriptingEvalContext_->writeLoop(portTag, std::move(loop));
    }
    pendingOutputLoops_.clear();
  }

  // Teardown context
  currentScriptingEvalContext_ = nullptr;
  logger_->currentScriptingEvalContext_ = nullptr;
  currentPulseEndTags_ = nullptr;
  currentLoopIndex_ = 0;
  currentLoopCount_ = 0;
}
void JSIRuntime::tickTimers(
    engine::IScriptingPatchEval* const ctx,
    std::set<std::pair<engine::PortTag, engine::LoopIndex>>* pulseEndTags,
    engine::LoopCount loopCount,
    double frameDeltaTime) const {
  if (!timeManager_ || !timeManager_->hasPendingTimers()) {
    return;
  }

  std::lock_guard<std::mutex> l(mutex_);

  // Setup context so timer callbacks can use _objc_portCommand
  currentScriptingEvalContext_ = ctx;
  logger_->currentScriptingEvalContext_ = ctx;
  currentPulseEndTags_ = pulseEndTags;
  currentLoopIndex_ = 0;
  currentLoopCount_ = loopCount;

  try {
    timeManager_->tick(*runtime_, frameDeltaTime);
  } catch (JSError& e) {
    currentScriptingEvalContext_->consoleLog(
        "Timer Callback Error: " + e.getMessage() + ":" + e.getStack(),
        diamond::engine::LogType::ERROR);
  } catch (JSINativeException& j) {
    currentScriptingEvalContext_->consoleLog(
        "Timer JSI Native Error: " + std::string(j.what()),
        diamond::engine::LogType::ERROR);
  }

  // Drain microtasks so that Promise continuations from timer callbacks
  // are processed before flushing outputs.
  try {
    runtime_->drainMicrotasks();
  } catch (JSError& e) {
    currentScriptingEvalContext_->consoleLog(
        "Timer Microtask Error: " + e.getMessage() + ":" + e.getStack(),
        diamond::engine::LogType::ERROR);
  } catch (JSINativeException& j) {
    currentScriptingEvalContext_->consoleLog(
        "Timer Microtask JSI Native Error: " + std::string(j.what()),
        diamond::engine::LogType::ERROR);
  }

  // Flush pending outputs from timer callbacks
  if (!pendingOutputLoops_.empty()) {
    for (auto& [portTag, loop] : pendingOutputLoops_) {
      currentScriptingEvalContext_->writeLoop(portTag, std::move(loop));
    }
    pendingOutputLoops_.clear();
  }

  // Teardown context
  currentScriptingEvalContext_ = nullptr;
  logger_->currentScriptingEvalContext_ = nullptr;
  currentPulseEndTags_ = nullptr;
  currentLoopIndex_ = 0;
  currentLoopCount_ = 0;
}

bool JSIRuntime::hasPendingTimers() const {
  return timeManager_ && timeManager_->hasPendingTimers();
}

bool JSIRuntime::hasPendingHttpRequests(
    const std::shared_ptr<JSIPatch>& patch) const {
  return httpManager_ && httpManager_->hasPendingRequests(patch->identifier_);
}

bool JSIRuntime::hasPendingBase64Requests(
    const std::shared_ptr<JSIPatch>& patch) const {
  return base64Manager_ &&
      base64Manager_->hasPendingRequests(patch->identifier_);
}

void JSIRuntime::drainHttpRequests(
    const std::shared_ptr<JSIPatch>& patch,
    engine::IScriptingPatchEval* const ctx,
    std::set<std::pair<engine::PortTag, engine::LoopIndex>>* pulseEndTags,
    engine::LoopCount loopCount) const {
  if (!httpManager_ || !httpManager_->hasPendingRequests(patch->identifier_)) {
    return;
  }

  std::lock_guard<std::mutex> l(mutex_);

  // Setup context so HTTP callbacks can use _objc_portCommand
  currentScriptingEvalContext_ = ctx;
  logger_->currentScriptingEvalContext_ = ctx;
  currentPulseEndTags_ = pulseEndTags;
  currentLoopIndex_ = 0;
  currentLoopCount_ = loopCount;

  try {
    httpManager_->drain(
        *runtime_, patch->identifier_, [this](const engine::LoopIndex index) {
          currentLoopIndex_ = index;
        });
  } catch (JSError& e) {
    currentScriptingEvalContext_->consoleLog(
        "HTTP Callback Error: " + e.getMessage() + ":" + e.getStack(),
        diamond::engine::LogType::ERROR);
  } catch (JSINativeException& j) {
    currentScriptingEvalContext_->consoleLog(
        "HTTP JSI Native Error: " + std::string(j.what()),
        diamond::engine::LogType::ERROR);
  }

  // Drain microtasks so that Promise continuations from HTTP callbacks
  // are processed before flushing outputs.
  try {
    runtime_->drainMicrotasks();
  } catch (JSError& e) {
    currentScriptingEvalContext_->consoleLog(
        "HTTP Microtask Error: " + e.getMessage() + ":" + e.getStack(),
        diamond::engine::LogType::ERROR);
  } catch (JSINativeException& j) {
    currentScriptingEvalContext_->consoleLog(
        "HTTP Microtask JSI Native Error: " + std::string(j.what()),
        diamond::engine::LogType::ERROR);
  }

  // Flush pending outputs from HTTP callbacks
  if (!pendingOutputLoops_.empty()) {
    for (auto& [portTag, loop] : pendingOutputLoops_) {
      currentScriptingEvalContext_->writeLoop(portTag, std::move(loop));
    }
    pendingOutputLoops_.clear();
  }

  // Teardown context
  currentScriptingEvalContext_ = nullptr;
  logger_->currentScriptingEvalContext_ = nullptr;
  currentPulseEndTags_ = nullptr;
  currentLoopIndex_ = 0;
  currentLoopCount_ = 0;
}

void JSIRuntime::drainBase64Requests(
    const std::shared_ptr<JSIPatch>& patch,
    engine::IScriptingPatchEval* const ctx,
    std::set<std::pair<engine::PortTag, engine::LoopIndex>>* pulseEndTags,
    engine::LoopCount loopCount) const {
  if (!base64Manager_ ||
      !base64Manager_->hasPendingRequests(patch->identifier_)) {
    return;
  }

  std::lock_guard<std::mutex> l(mutex_);

  // Setup context so Base64 callbacks can use _objc_portCommand
  currentScriptingEvalContext_ = ctx;
  logger_->currentScriptingEvalContext_ = ctx;
  currentPulseEndTags_ = pulseEndTags;
  currentLoopIndex_ = 0;
  currentLoopCount_ = loopCount;

  try {
    base64Manager_->drain(
        *runtime_, patch->identifier_, [this](const engine::LoopIndex index) {
          currentLoopIndex_ = index;
        });
  } catch (JSError& e) {
    currentScriptingEvalContext_->consoleLog(
        "Base64 Callback Error: " + e.getMessage() + ":" + e.getStack(),
        diamond::engine::LogType::ERROR);
  } catch (JSINativeException& j) {
    currentScriptingEvalContext_->consoleLog(
        "Base64 JSI Native Error: " + std::string(j.what()),
        diamond::engine::LogType::ERROR);
  }

  // Drain microtasks so that Promise continuations from Base64 callbacks
  // are processed before flushing outputs.
  try {
    runtime_->drainMicrotasks();
  } catch (JSError& e) {
    currentScriptingEvalContext_->consoleLog(
        "Base64 Microtask Error: " + e.getMessage() + ":" + e.getStack(),
        diamond::engine::LogType::ERROR);
  } catch (JSINativeException& j) {
    currentScriptingEvalContext_->consoleLog(
        "Base64 Microtask JSI Native Error: " + std::string(j.what()),
        diamond::engine::LogType::ERROR);
  }

  // Flush pending outputs from Base64 callbacks
  if (!pendingOutputLoops_.empty()) {
    for (auto& [portTag, loop] : pendingOutputLoops_) {
      currentScriptingEvalContext_->writeLoop(portTag, std::move(loop));
    }
    pendingOutputLoops_.clear();
  }

  // Teardown context
  currentScriptingEvalContext_ = nullptr;
  logger_->currentScriptingEvalContext_ = nullptr;
  currentPulseEndTags_ = nullptr;
  currentLoopIndex_ = 0;
  currentLoopCount_ = 0;
}

void JSIRuntime::setNetworkRequestManager(
    std::shared_ptr<diamond::network::INetworkRequestManager> manager) {
  networkRequestManager_ = manager;
  if (httpManager_) {
    httpManager_->setNetworkRequestManager(std::move(manager));
  }
}

void JSIRuntime::setResourceManager(
    std::shared_ptr<diamond::engine::IPatchEvaluationContextResourceManager>
        manager) {
  resourceManager_ = std::move(manager);
}

void JSIRuntime::setBase64Provider(
    std::shared_ptr<diamond::engine::IBase64Provider> provider) {
  if (base64Manager_) {
    base64Manager_->setBase64Provider(std::move(provider));
  }
}

void JSIRuntime::setUrlCacheDirectory(const std::string& dir) {
  if (httpManager_) {
    httpManager_->setUrlCacheDirectory(dir);
  }
}

} // namespace diamond::js
