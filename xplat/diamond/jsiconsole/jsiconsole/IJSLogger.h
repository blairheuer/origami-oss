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

#include <string>

#pragma mark - Fwd declaration

namespace facebook::jsi {
class Runtime;
}

#pragma mark - Class Definition
namespace diamond::js {
/// Interface to get console (log, err, warn) messages from JS Runtime to C++
/// Derived classes must reimplement virtual methods to receive the messages
/// from JS and do something with them the most basic implementation could be
/// something like:
///
/// std::cout << message << std::endl;
///
/// NOTE: console messages are not part of Hermes JS Runtime, so this class is
/// needed even if left empty Otherwise the script would throw errors about
/// console being an undefined symbol.
class IJSLogger {
 public:
  /// Needs to call this method before starting to execute scripts to hook
  /// console methods to this object
  void installOnRuntime(facebook::jsi::Runtime& rt);

  /// Receives messages from console.log(...)
  virtual void log(const std::string& message);
  /// Receives messages from console.error(...)
  virtual void error(const std::string& message);
  /// Receives messsages from console.warn(...);
  virtual void warn(const std::string& message);
  /// Similarly to Diagnostics.watch in SparkAR allows to have a specific key
  /// that just gets updated with a message, this is helpful to not get the
  /// console filled with messages.
  virtual void watch(const std::string& key, const std::string& message);

  virtual ~IJSLogger() = default;
};
} // end namespace diamond::js
