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

#if __APPLE__

#pragma once

#include <os/signpost.h>
#include <string>

namespace diamond::performance {

class TraceScope {
 public:
  explicit TraceScope(const char* n);
  ~TraceScope();

 private:
  const std::string name_;
  const os_signpost_id_t identifier_;
};

class TraceEvent {
 public:
  explicit TraceEvent(const char* name, int64_t payload);
};

} // namespace diamond::performance

#endif
