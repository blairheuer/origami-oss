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

#include "DeviceClientFactoryImpl.h"

#include <DeviceClient/DeviceClientBuilder.h>
#include <Renderer/BTManagerImpl.h>
#include <Renderer/HeadphoneMotionManagerImpl.h>
#include <Renderer/LocationManagerImpl.h>
#include <Renderer/MotionManagerImpl.h>
#include <Renderer/SoundManagerImpl.h>
#include <Renderer/TTSManagerImpl.h>
#include <Renderer/WorldTrackingManagerImpl.h>
#include <diamond/Bluetooth/BluetoothDataChannelFactory.h>
#include <diamond/DataChannelManager/DataChannelManager.h>
#include <diamond/WebSocket/WebSocketDataChannelFactory.h>

#if TARGET_OS_IPHONE
#include <Renderer/DVTouchEventManager.h>
#include <Renderer/KeyEventManagerImpl.h>
#elif TARGET_OS_OSX
#include <Renderer/MouseEventManager.h>
#endif

namespace diamond::client::apple {
using namespace diamond::client::audio::apple;
using namespace diamond::client::motion::apple;
using namespace diamond::dataChannel;

void DeviceClientFactoryImpl::registerFactory()
{
  auto factory = std::make_shared<DeviceClientFactoryImpl>();
  IDeviceClientFactory::setSharedInstance(std::dynamic_pointer_cast<IDeviceClientFactory>(factory));
}

std::shared_ptr<diamond::client::ILocationManager> DeviceClientFactoryImpl::sharedLocationManager_ = nullptr;

std::shared_ptr<diamond::client::DeviceClient>
DeviceClientFactoryImpl::_createDeviceClient(diamond::client::DeviceClientType type,
                                             std::shared_ptr<analytics::IAnalyticsManager> analyticsManager)
{
  auto deviceBuilder = DeviceClientBuilder();
  switch (type) {
    case DeviceClientType::Viewer: {
      if (sharedLocationManager_ == nullptr) {
        sharedLocationManager_ = std::make_shared<LocationManagerImpl>();
      }
      deviceBuilder.setEnableMediaPlaybackAndCapture(true);
      deviceBuilder.setLocationManager(sharedLocationManager_);
      deviceBuilder.setSoundManager(std::make_shared<SoundManagerImpl>());
      auto btManager = std::make_shared<BTManagerImpl>();

      if (auto dataChannelManager = DataChannelManager::create()) {
        dataChannelManager->registerFactory(std::make_unique<WebSocketDataChannelFactory>(analyticsManager));
        dataChannelManager->registerFactory(std::make_unique<BluetoothDataChannelFactory>(btManager));
        deviceBuilder.setDataChannelManager(std::move(dataChannelManager));
      }

      deviceBuilder.setBluetoothManager(std::move(btManager));

#if TARGET_OS_IPHONE
      deviceBuilder.setPointerEventManager(std::make_shared<DVTouchEventManager>());
      deviceBuilder.setMotionManager(std::make_shared<MotionManagerImpl>());
      deviceBuilder.setHeadphoneMotionManager(std::make_shared<HeadphoneMotionManagerImpl>());
      deviceBuilder.setWorldTrackingManager(std::make_shared<worldtracking::apple::WorldTrackingManagerImpl>());
      deviceBuilder.setKeyEventManager(std::make_shared<diamond::client::input::apple::KeyEventManagerImpl>());
#endif

#if TARGET_OS_OSX
      deviceBuilder.setPointerEventManager(std::make_shared<MouseEventManager>());
#endif

      deviceBuilder.setTTSManager(std::make_shared<tts::apple::TTSManagerImpl>());

      break;
    }
    case DeviceClientType::Canvas:
    case DeviceClientType::Preview:
    case DeviceClientType::Test:
      deviceBuilder.setEnableMediaPlaybackAndCapture(false);
      break;

    default:
      break;
  }

  return deviceBuilder.build();
};
} // namespace diamond::client::apple
