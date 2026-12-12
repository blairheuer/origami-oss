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

#include "EngineConfig.h"

#include <diamond/DEReport/DEReport.h>

namespace diamond::engine {
EngineConfig::EngineConfig()
    : evalDeviceInfo_(std::make_shared<EvalDeviceInfo>()) {}

void EngineConfig::set(const std::string& key, const Unstructured& value) {
  if (key == ConfigKeys::PAUSED) {
    paused_ = value.asBool();
  } else if (key == ConfigKeys::PREVIEW) {
    preview_ = value.asBool();
  } else if (key == ConfigKeys::FRAME_RATE) {
    frameRate_ = value.asFloat();
  } else if (key == ConfigKeys::FB_GRAPH_ACCESS_TOKEN) {
    fbGraphAccessToken_ = value.asString();
  } else if (key == ConfigKeys::RESOURCE_CACHE_PATH) {
    resourceCachePath_ = value.asString();
  } else if (key == ConfigKeys::DEVICE_INFO) {
    evalDeviceInfo_ = std::make_shared<const EvalDeviceInfo>(value.asMap());
  } else {
    DEReportMustFix("Attempted to set unknown config key: %s", key.c_str());
    return;
  }
  notify(ConfigEvent::CONFIG_UPDATED);
}

bool EngineConfig::paused(void) const {
  return paused_;
}

bool EngineConfig::preview(void) const {
  return preview_;
}

Float EngineConfig::frameRate(void) const {
  return frameRate_;
}

const std::string& EngineConfig::fbGraphAccessToken(void) const {
  return fbGraphAccessToken_;
}

const std::string& EngineConfig::resourceCachePath(void) const {
  return resourceCachePath_;
}

const std::shared_ptr<const EvalDeviceInfo>& EngineConfig::deviceInfo(
    void) const {
  return evalDeviceInfo_;
}
} // namespace diamond::engine
