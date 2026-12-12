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

#import <EngineAPI/renderer_bridge.h>
#import <EngineAPI/wire_renderer.h>
#import <Renderer/DRRenderer.h>
#import <diamond/foundation/device_orientation.h>
#import <diamond/foundation/renderer_text_input.h>
#import <folly/container/F14Map-fwd.h>

@interface DRRenderer (EngineBridge)
- (void)updateWithEngineFrameNumber:(int64_t)frameNumber;
- (void)updateTextField:(const diamond::engine::RendererTextInputStatus &)rl;
- (void)updateDeviceOrientationState:(const diamond::engine::DeviceOrientationState &)deviceOrientationState;
- (void)requestsHaveFinishedForFrame:(int64_t)frameNumber;

- (void)updateInfo:(diamond::engine::RendererBrowserInfo)info;
@end
