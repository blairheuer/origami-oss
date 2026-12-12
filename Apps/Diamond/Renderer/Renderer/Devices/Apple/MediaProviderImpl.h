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

#include <RendererBase/DRMediaManager.h>

#pragma clang diagnostic push
#pragma clang diagnostic ignored "-Wswitch-default"
#include <DeviceClient/IMediaProvider.h>
#pragma clang diagnostic pop

namespace diamond::client::apple {
class MediaProviderImpl final : public IMediaProvider {
public:
  explicit MediaProviderImpl(id<DRMediaManager> delegate);
  void requestNeedsResource(diamond::engine::ID resourceID) override;
  std::optional<std::string> getUrlForResource(diamond::engine::ID resourceID) const override;

private:
  __weak id<DRMediaManager> delegate_;
};
} // namespace diamond::client::apple
