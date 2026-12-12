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

#include <memory>

namespace diamond {

class FBAHChannelReceiver {
 public:
  virtual ~FBAHChannelReceiver() = default;

  virtual void channelReceivedMessage(
      uint32_t type,
      uint32_t tag,
      unsigned char* payload,
      size_t length) = 0;
};

class FBAHChannel {
 public:
  virtual ~FBAHChannel() = default;
  virtual void sendData(
      uint32_t frameType,
      uint32_t tag,
      unsigned char* data,
      size_t length) = 0;
  virtual void addReceiver(
      std::shared_ptr<FBAHChannelReceiver> receiver,
      uint32_t frameType) = 0;
  virtual void removeReceiver(
      std::shared_ptr<FBAHChannelReceiver> receiver,
      uint32_t frameType) = 0;
  virtual std::set<std::shared_ptr<FBAHChannelReceiver>> receiversForFrameType(
      uint32_t frameType) = 0;
  virtual void disconnect() = 0;
  virtual uint32_t newTag() = 0;
};
} // namespace diamond
