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

namespace diamond::engine {
struct RendererBrowserInfo {
  bool showBrowserChrome = false;
  bool enableBackButton = false;
  bool enableForwardButton = false;
  String addressBarText = {};

  const bool operator==(const RendererBrowserInfo& other) const {
    return showBrowserChrome == other.showBrowserChrome &&
        enableBackButton == other.enableBackButton &&
        enableForwardButton == other.enableForwardButton &&
        addressBarText == other.addressBarText;
  }
};
} // namespace diamond::engine
