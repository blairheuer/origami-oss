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

#pragma once

#include <EngineConfig/EvalDeviceInfo.h>
#include <EngineConfig/INetworkRequestManagerEngineConfig.h>
#include <EngineConfig/IPatchEvaluationContextEngineConfig.h>
#include <EngineConfig/observable.h>

#include <string>

namespace diamond::engine {
struct Unstructured;

namespace ConfigKeys {
// Settings
const char* const DEVICE_INFO = "deviceInfo";
const char* const PAUSED = "paused";
const char* const RESOURCE_CACHE_PATH = "resourceCachePath";
const char* const PREVIEW = "preview";
const char* const FB_GRAPH_ACCESS_TOKEN = "fbGraphAccessToken";
const char* const FRAME_RATE = "frameRate";
} // namespace ConfigKeys

enum class ConfigEvent {
  CONFIG_UPDATED,
};

/**
 * Configuration parameters for the engine, mostly related to debugging.
 */
class EngineConfig final : public IPatchEvaluationContextEngineConfig,
                           public INetworkRequestManagerEngineConfig,
                           public Observable<EngineConfig, ConfigEvent> {
 public:
  EngineConfig();

  /// Sets value for key.
  void set(const std::string& key, const Unstructured& value);

  /// Returns whether the engine is paused.
  [[nodiscard]] bool paused(void) const;

  /// Returns whether this is a preview engine.
  [[nodiscard]] bool preview(void) const;

  /// Returns the desired frame rate. Defaults to 60.
  [[nodiscard]] Float frameRate(void) const;

  /// Returns the Facebook Graph acess token.
  const std::string& fbGraphAccessToken(void) const override;

  /// Returns the resource cache path.
  const std::string& resourceCachePath(void) const override;

  /// Returns the device info.
  const std::shared_ptr<const EvalDeviceInfo>& deviceInfo(void) const override;

 private:
  /// Whether the engine is paused.
  bool paused_ = false;

  /// Whether this is a preview engine.
  bool preview_ = false;

  /// The desired frame rate.
  Float frameRate_ = 60.0;

  /// The Facebook Graph acess token.
  std::string fbGraphAccessToken_;

  /// The resource cache path.
  std::string resourceCachePath_;

  /// The device info.
  std::shared_ptr<const EvalDeviceInfo> evalDeviceInfo_ = nullptr;
};
} // namespace diamond::engine
