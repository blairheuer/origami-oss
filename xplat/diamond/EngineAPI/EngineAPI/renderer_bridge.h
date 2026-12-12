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

#include <iosfwd>

#include <diamond/foundation/defs.h>
#include <diamond/foundation/render_layer.h>
#include <diamond/foundation/wire_renderer_generated.h>
#include "message_channel.h"

namespace diamond::engine {
/*
 There is one of these per Evaluator. Many of these can share the same Engine.
 Several Renderers can share the same RendererBridge if they are just rendering
 different parts (such as artboards) of the same state.
 */
class IRendererBridge {
 public:
  virtual ~IRendererBridge() = default;
  IRendererBridge() = default;
  IRendererBridge(const IRendererBridge&) = delete;
  IRendererBridge& operator=(const IRendererBridge&) = delete;
  IRendererBridge(IRendererBridge&&) = delete;
  IRendererBridge& operator=(IRendererBridge&&) = delete;

  using ChannelPtr = IChannel<WireRendererResponse, WireRendererRequest>::Ptr;

  virtual void addChannel(const ChannelPtr& channel) = 0;
  virtual void removeChannel(const ChannelPtr& channel) = 0;

  virtual uint64_t identifier() = 0;
};
} // namespace diamond::engine
