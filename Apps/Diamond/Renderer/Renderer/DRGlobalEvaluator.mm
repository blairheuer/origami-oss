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

#import "DRGlobalEvaluator.h"

#import <EngineBridge/DEEngineBridge.h>
#import <Log/DLog.h>
#import <Renderer/DREvaluator.h>
#import <Renderer/DRRendererEngineBridge.h>

#pragma clang diagnostic push
#pragma clang diagnostic ignored "-Wswitch-default"

#import <DeviceClient/IDeviceClientFactory.h>
#import <Engine/core/engine.h>
#import <diamond/dispatch/QueueApple.h>

#pragma clang diagnostic pop

#import "DRRenderer+EngineBridge.h"

using namespace diamond;
using namespace diamond::engine;
using namespace diamond::client;

@implementation DRGlobalEvaluator {
  std::shared_ptr<diamond::engine::IRendererBridge> _rb;
  RendererServerChannel::Ptr _localEngineChannel;
  RendererClientChannel::Ptr _localRendererClientChannel;
  DRRendererEngineBridge *_rendererEngineBridge;
}

+ (DRGlobalEvaluator *)globalEvaluatorForEngine:(DEEngineBridge *)engineBridge
                                    evaluatorID:(DEIdentifier)evaluatorID
                               analyticsManager:(std::shared_ptr<analytics::IAnalyticsManager>)analyticsManager
{
  @synchronized(engineBridge) {
    NSMapTable<NSNumber *, DRGlobalEvaluator *> *globalWeakEvaluatorMap;
    globalWeakEvaluatorMap =
      objc_getAssociatedObject(engineBridge, @selector(globalEvaluatorForEngine:evaluatorID:analyticsManager:));
    if (!globalWeakEvaluatorMap) {
      globalWeakEvaluatorMap = [NSMapTable strongToWeakObjectsMapTable];
      objc_setAssociatedObject(engineBridge,
                               @selector(globalEvaluatorForEngine:evaluatorID:analyticsManager:),
                               globalWeakEvaluatorMap,
                               OBJC_ASSOCIATION_RETAIN);
    }

    DRGlobalEvaluator *evaluator = [globalWeakEvaluatorMap objectForKey:@(evaluatorID)];
    if (!evaluator) {
      evaluator = [[DRGlobalEvaluator alloc] initWithEngine:engineBridge
                                                evaluatorID:evaluatorID
                                           analyticsManager:std::move(analyticsManager)];
      [globalWeakEvaluatorMap setObject:evaluator forKey:@(evaluatorID)];
    }
    return evaluator;
  }
}

+ (nullable DRGlobalEvaluator *)existingGlobalEvaluatorForEngine:(DEEngineBridge *)engineBridge
                                                     evaluatorID:(DEIdentifier)evaluatorID
{
  @synchronized(engineBridge) {
    NSMapTable<NSNumber *, DRGlobalEvaluator *> *const globalWeakEvaluatorMap =
      objc_getAssociatedObject(engineBridge, @selector(globalEvaluatorForEngine:evaluatorID:analyticsManager:));
    return [globalWeakEvaluatorMap objectForKey:@(evaluatorID)];
  }
}

+ (void)setFBGraphAccessToken:(NSString *)fbGraphAccessToken forEngine:(DEEngineBridge *)engineBridge
{
  @synchronized(engineBridge) {
    NSMapTable<NSNumber *, DRGlobalEvaluator *> *const globalWeakEvaluatorMap =
      objc_getAssociatedObject(engineBridge, @selector(globalEvaluatorForEngine:evaluatorID:analyticsManager:));
    for (DRGlobalEvaluator *const globalEvaluator in globalWeakEvaluatorMap.objectEnumerator) {
      [globalEvaluator->_evaluator setFBGraphAccessToken:fbGraphAccessToken];
    }
  }
}

- (instancetype)initWithEngine:(DEEngineBridge *)engineBridge
                   evaluatorID:(DEIdentifier)evaluatorID
              analyticsManager:(std::shared_ptr<analytics::IAnalyticsManager>)analyticsManager
{
  self = [super init];
  if (self) {
    _rb = [engineBridge rendererBridgeForEvaluator:evaluatorID];

    _localEngineChannel = std::make_shared<RendererServerChannel>();
    auto engineCallbackQueue = diamond::dispatch::QueueApple::create("com.facebook.engine.callback",
                                                                     diamond::dispatch::IQueue::Type::Serial,
                                                                     {
                                                                       .marked = true,
                                                                     });
    _localRendererClientChannel = std::make_shared<RendererClientChannel>(engineCallbackQueue);

    _localEngineChannel->connect(_localRendererClientChannel);
    _localRendererClientChannel->connect(_localEngineChannel);

    _rb->addChannel(_localEngineChannel);

    _rendererEngineBridge = [[DRRendererEngineBridge alloc] initWithChannel:_localRendererClientChannel
                                                                engineQueue:engineBridge.engineQueue
                                                        engineCallbackQueue:std::move(engineCallbackQueue)];

    auto deviceClientType = (evaluatorID == IDViewerEvaluator) ? DeviceClientType::Viewer : DeviceClientType::Canvas;
    auto deviceClient = IDeviceClientFactory::createDeviceClient(deviceClientType, analyticsManager);
    _evaluator = [[DREvaluator alloc] initWithRendererBridge:_rendererEngineBridge deviceClient:deviceClient];
  }
  return self;
}

- (void)tearDown
{
  [_evaluator tearDown];

  _evaluator = nil;

  _rb->removeChannel(_localEngineChannel);
  [_rendererEngineBridge disconnect];
  _localRendererClientChannel->disconnect();
  _localEngineChannel->disconnect();
}

- (void)dealloc
{
  [self tearDown];
}

@end
