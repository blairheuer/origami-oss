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

#include "jsi_base64.h"

#include <algorithm>
#include <iterator>

#include <cstring>

#include <diamond/core/didentifier.h>
#include <diamond/foundation/IBase64Provider.h>
#include "jsi_image.h"
#include "jsi_resource.h"

using namespace facebook::jsi;

namespace diamond::js {
using diamond::engine::ID;

void JSBase64Manager::installOnRuntime(Runtime& rt) {
  auto self = this;

  // Base64.encode(data) -> Promise<string>
  auto encodeFn = Function::createFromHostFunction(
      rt,
      PropNameID::forAscii(rt, "encode"),
      1,
      [self](
          Runtime& rt, const Value&, const Value* args, size_t count) -> Value {
        if (count < 1) {
          // Reject: no argument provided.
          std::optional<Function> resolve;
          std::optional<Function> reject;
          auto executor = Function::createFromHostFunction(
              rt,
              PropNameID::forAscii(rt, ""),
              2,
              [&resolve, &reject](
                  Runtime& rt, const Value&, const Value* args, size_t)
                  -> Value {
                resolve = args[0].getObject(rt).getFunction(rt);
                reject = args[1].getObject(rt).getFunction(rt);
                return Value::undefined();
              });
          auto promiseCtor = rt.global().getPropertyAsFunction(rt, "Promise");
          auto promise = promiseCtor.callAsConstructor(rt, executor);
          reject->call(
              rt,
              String::createFromUtf8(
                  rt, "Base64.encode requires at least 1 argument"));
          return promise;
        }

        if (!self->provider_) {
          // Reject: no provider set.
          std::optional<Function> resolve;
          std::optional<Function> reject;
          auto executor = Function::createFromHostFunction(
              rt,
              PropNameID::forAscii(rt, ""),
              2,
              [&resolve, &reject](
                  Runtime& rt, const Value&, const Value* args, size_t)
                  -> Value {
                resolve = args[0].getObject(rt).getFunction(rt);
                reject = args[1].getObject(rt).getFunction(rt);
                return Value::undefined();
              });
          auto promiseCtor = rt.global().getPropertyAsFunction(rt, "Promise");
          auto promise = promiseCtor.callAsConstructor(rt, executor);
          reject->call(
              rt, String::createFromUtf8(rt, "Base64 provider not available"));
          return promise;
        }

        // Extract bytes from the JS argument.
        std::vector<uint8_t> data;

        if (args[0].isString()) {
          auto str = args[0].getString(rt).utf8(rt);
          data.assign(str.begin(), str.end());
        } else if (args[0].isObject()) {
          auto obj = args[0].getObject(rt);
          if (obj.isArrayBuffer(rt)) {
            auto arrayBuff = obj.getArrayBuffer(rt);
            auto ptr = arrayBuff.data(rt);
            auto len = arrayBuff.length(rt);
            data.assign(ptr, ptr + len);
          } else if (obj.isHostObject(rt)) {
            auto hostObj = obj.asHostObject(rt);

            // Check for js::Image host object.
            auto img = std::dynamic_pointer_cast<js::Image>(hostObj);
            if (img && img->imageResource()) {
              const auto& file = img->imageResource()->file();
              if (file && !file->data.empty()) {
                data = file->data;
              }
            }

            // Check for JSIResource host object.
            if (data.empty()) {
              auto res = std::dynamic_pointer_cast<JSIResource>(hostObj);
              if (res && res->resource()) {
                const auto& file = res->resource()->file();
                if (file && !file->data.empty()) {
                  data = file->data;
                }
              }
            }
          }
        }

        if (data.empty()) {
          // Reject: could not extract data.
          std::optional<Function> resolve;
          std::optional<Function> reject;
          auto executor = Function::createFromHostFunction(
              rt,
              PropNameID::forAscii(rt, ""),
              2,
              [&resolve, &reject](
                  Runtime& rt, const Value&, const Value* args, size_t)
                  -> Value {
                resolve = args[0].getObject(rt).getFunction(rt);
                reject = args[1].getObject(rt).getFunction(rt);
                return Value::undefined();
              });
          auto promiseCtor = rt.global().getPropertyAsFunction(rt, "Promise");
          auto promise = promiseCtor.callAsConstructor(rt, executor);
          reject->call(
              rt,
              String::createFromUtf8(
                  rt, "Base64.encode: could not extract data from argument"));
          return promise;
        }

        // Create the JS Promise.
        std::optional<Function> resolve;
        std::optional<Function> reject;
        auto executor = Function::createFromHostFunction(
            rt,
            PropNameID::forAscii(rt, ""),
            2,
            [&resolve, &reject](
                Runtime& rt, const Value&, const Value* args, size_t) -> Value {
              resolve = args[0].getObject(rt).getFunction(rt);
              reject = args[1].getObject(rt).getFunction(rt);
              return Value::undefined();
            });
        auto promiseCtor = rt.global().getPropertyAsFunction(rt, "Promise");
        auto promise = promiseCtor.callAsConstructor(rt, executor);

        // Dispatch the encode operation.
        const DIdentifier patchIdentifier = self->currentPatchIdentifier_;
        const ID requestId = self->provider_->encode(
            data,
            [self, patchIdentifier](
                const ID reqId,
                std::optional<std::string> resultString,
                std::optional<std::vector<uint8_t>> resultData,
                std::shared_ptr<diamond::engine::Resource> resultResource,
                std::optional<std::string> error) {
              std::lock_guard<std::mutex> lock(self->completedMutex_);
              self->completedResults_.push_back(
                  CompletedBase64Result{
                      .requestId = reqId,
                      .patchIdentifier = patchIdentifier,
                      .resultString = std::move(resultString),
                      .resultData = std::move(resultData),
                      .resultResource = std::move(resultResource),
                      .error = std::move(error),
                  });
            });

        self->pendingRequests_.emplace_back(
            requestId,
            self->currentPatchIdentifier_,
            self->currentLoopIndex_,
            std::move(*resolve),
            std::move(*reject));

        return promise;
      });

  // Base64.decode(base64String, targetType?) -> Promise
  auto decodeFn = Function::createFromHostFunction(
      rt,
      PropNameID::forAscii(rt, "decode"),
      2,
      [self](
          Runtime& rt, const Value&, const Value* args, size_t count) -> Value {
        if (count < 1 || !args[0].isString()) {
          std::optional<Function> resolve;
          std::optional<Function> reject;
          auto executor = Function::createFromHostFunction(
              rt,
              PropNameID::forAscii(rt, ""),
              2,
              [&resolve, &reject](
                  Runtime& rt, const Value&, const Value* args, size_t)
                  -> Value {
                resolve = args[0].getObject(rt).getFunction(rt);
                reject = args[1].getObject(rt).getFunction(rt);
                return Value::undefined();
              });
          auto promiseCtor = rt.global().getPropertyAsFunction(rt, "Promise");
          auto promise = promiseCtor.callAsConstructor(rt, executor);
          reject->call(
              rt,
              String::createFromUtf8(
                  rt,
                  "Base64.decode requires a base64 string as first argument"));
          return promise;
        }

        if (!self->provider_) {
          std::optional<Function> resolve;
          std::optional<Function> reject;
          auto executor = Function::createFromHostFunction(
              rt,
              PropNameID::forAscii(rt, ""),
              2,
              [&resolve, &reject](
                  Runtime& rt, const Value&, const Value* args, size_t)
                  -> Value {
                resolve = args[0].getObject(rt).getFunction(rt);
                reject = args[1].getObject(rt).getFunction(rt);
                return Value::undefined();
              });
          auto promiseCtor = rt.global().getPropertyAsFunction(rt, "Promise");
          auto promise = promiseCtor.callAsConstructor(rt, executor);
          reject->call(
              rt, String::createFromUtf8(rt, "Base64 provider not available"));
          return promise;
        }

        const std::string base64String = args[0].getString(rt).utf8(rt);
        std::string targetType = "text";
        if (count >= 2 && args[1].isString()) {
          targetType = args[1].getString(rt).utf8(rt);
        }

        // Create the JS Promise.
        std::optional<Function> resolve;
        std::optional<Function> reject;
        auto executor = Function::createFromHostFunction(
            rt,
            PropNameID::forAscii(rt, ""),
            2,
            [&resolve, &reject](
                Runtime& rt, const Value&, const Value* args, size_t) -> Value {
              resolve = args[0].getObject(rt).getFunction(rt);
              reject = args[1].getObject(rt).getFunction(rt);
              return Value::undefined();
            });
        auto promiseCtor = rt.global().getPropertyAsFunction(rt, "Promise");
        auto promise = promiseCtor.callAsConstructor(rt, executor);

        // Dispatch the decode operation.
        const DIdentifier patchIdentifier = self->currentPatchIdentifier_;
        const ID requestId = self->provider_->decode(
            base64String,
            targetType,
            [self, patchIdentifier](
                const ID reqId,
                std::optional<std::string> resultString,
                std::optional<std::vector<uint8_t>> resultData,
                std::shared_ptr<diamond::engine::Resource> resultResource,
                std::optional<std::string> error) {
              std::lock_guard<std::mutex> lock(self->completedMutex_);
              self->completedResults_.push_back(
                  CompletedBase64Result{
                      .requestId = reqId,
                      .patchIdentifier = patchIdentifier,
                      .resultString = std::move(resultString),
                      .resultData = std::move(resultData),
                      .resultResource = std::move(resultResource),
                      .error = std::move(error),
                  });
            });

        self->pendingRequests_.emplace_back(
            requestId,
            self->currentPatchIdentifier_,
            self->currentLoopIndex_,
            std::move(*resolve),
            std::move(*reject));

        return promise;
      });

  // Create the Base64 global object.
  auto base64Object = Object(rt);
  base64Object.setProperty(rt, "encode", encodeFn);
  base64Object.setProperty(rt, "decode", decodeFn);
  rt.global().setProperty(rt, "Base64", base64Object);
}

void JSBase64Manager::drain(
    Runtime& rt,
    const DIdentifier patchIdentifier,
    const std::function<void(diamond::engine::LoopIndex)>& setLoopIndex) {
  // Move completed results out of the mutex-protected vector.
  std::vector<CompletedBase64Result> results;
  {
    std::lock_guard<std::mutex> lock(completedMutex_);
    results.swap(completedResults_);
  }

  if (results.empty()) {
    return;
  }

  std::vector<CompletedBase64Result> deferredResults;
  for (auto& result : results) {
    auto it = std::find_if(
        pendingRequests_.begin(),
        pendingRequests_.end(),
        [&result](const PendingBase64Request& req) {
          return req.requestId == result.requestId &&
              req.patchIdentifier == result.patchIdentifier;
        });

    if (it == pendingRequests_.end()) {
      continue;
    }

    if (it->patchIdentifier != patchIdentifier) {
      deferredResults.push_back(std::move(result));
      continue;
    }

    setCurrentExecutionContext(it->patchIdentifier, it->loopIndex);
    setLoopIndex(it->loopIndex);

    if (result.error.has_value()) {
      it->reject.call(rt, String::createFromUtf8(rt, result.error.value()));
    } else if (result.resultResource) {
      // Decode to resource: wrap in JSIResource host object.
      std::string typeStr;
      switch (result.resultResource->type()) {
        case diamond::engine::Type::IMAGE:
          typeStr = "image";
          break;
        case diamond::engine::Type::SOUND:
          typeStr = "sound";
          break;
        case diamond::engine::Type::VIDEO:
          typeStr = "video";
          break;
        default:
          typeStr = "unknown";
          break;
      }

      const DIdentifier resourceId = DIdentifierCreate();
      auto jsiRes = std::make_shared<JSIResource>(
          resourceId, typeStr, result.resultResource);
      it->resolve.call(rt, Object::createFromHostObject(rt, std::move(jsiRes)));
    } else if (result.resultData.has_value()) {
      // Decode to arraybuffer.
      const auto& bytes = result.resultData.value();
      auto buffer = rt.global()
                        .getPropertyAsFunction(rt, "ArrayBuffer")
                        .callAsConstructor(rt, static_cast<int>(bytes.size()));
      auto arrayBuffer = buffer.getObject(rt).getArrayBuffer(rt);
      if (!bytes.empty() && arrayBuffer.size(rt) >= bytes.size()) {
        std::memcpy(arrayBuffer.data(rt), bytes.data(), bytes.size());
      }
      it->resolve.call(rt, std::move(buffer));
    } else if (result.resultString.has_value()) {
      // Encode result or decode-to-text.
      it->resolve.call(
          rt, String::createFromUtf8(rt, result.resultString.value()));
    } else {
      it->reject.call(
          rt,
          String::createFromUtf8(rt, "Base64 operation returned no result"));
    }

    pendingRequests_.erase(it);
    rt.drainMicrotasks();
  }

  if (!deferredResults.empty()) {
    std::lock_guard<std::mutex> lock(completedMutex_);
    deferredResults.insert(
        deferredResults.end(),
        std::make_move_iterator(completedResults_.begin()),
        std::make_move_iterator(completedResults_.end()));
    completedResults_.swap(deferredResults);
  }
}

bool JSBase64Manager::hasPendingRequests() const {
  return !pendingRequests_.empty();
}

bool JSBase64Manager::hasPendingRequests(
    const DIdentifier patchIdentifier) const {
  return std::any_of(
      pendingRequests_.begin(),
      pendingRequests_.end(),
      [patchIdentifier](const PendingBase64Request& request) {
        return request.patchIdentifier == patchIdentifier;
      });
}

void JSBase64Manager::setCurrentExecutionContext(
    const DIdentifier patchIdentifier,
    const diamond::engine::LoopIndex loopIndex) {
  currentPatchIdentifier_ = patchIdentifier;
  currentLoopIndex_ = loopIndex;
}

void JSBase64Manager::cancelAll() {
  if (provider_) {
    for (const auto& pending : pendingRequests_) {
      provider_->cancelRequest(pending.requestId);
    }
  }
  pendingRequests_.clear();

  std::lock_guard<std::mutex> lock(completedMutex_);
  completedResults_.clear();
}

void JSBase64Manager::setBase64Provider(
    std::shared_ptr<diamond::engine::IBase64Provider> provider) {
  provider_ = std::move(provider);
}

} // namespace diamond::js
